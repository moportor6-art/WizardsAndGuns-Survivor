extends RefCounted
## 0.12 (de MagicCraft 2.1.7 y 2.1.12): automatización opcional.
## - Mejoras automáticas (subida de nivel y cofres) según el estilo elegido: Equilibrado, Elementos, Potencia,
##   Invocaciones o Defensa. Prioriza subir lo que ya llevas, llenar recámaras vacías y lo de tu estilo; te cura si vas mal.
## - Pociones automáticas: Inteligente (curación bajo el umbral, velocidad con el jefe encima o rodeado, agua con
##   muchos enemigos, antídoto envenenado), Solo emergencias (solo curarse) o No. Siempre puedes beber tú.
## Opciones: "auto_mejoras", "auto_estilo", "auto_pociones", "auto_umbral" y "boton_auto" (Opciones > Mod Plus o botón AUTO).

const ELEMENTOS := ["fire", "cold", "freeze", "poison", "poison-finisher-delirium", "poison-finisher-sepsis", "poison-finisher-toxicbreath",
	"spark", "lightning", "oil", "water"]
const POTENCIA := ["damage", "force", "woodBullet"]
const INVOCACION := ["summon-boulder", "summon-icewall", "summon-metal-sphere", "summon-thornbush"]
const ESTILOS := ["equilibrado", "elementos", "potencia", "invocaciones", "defensa"]
const NOMBRE_ESTILO := {"equilibrado": "Equilibrado", "elementos": "Elementos (fuego, hielo, veneno, rayo...)", "potencia": "Potencia (daño y fuerza)",
	"invocaciones": "Invocaciones (rocas, hielo, espinas, esfera)", "defensa": "Defensa (vida, regeneración, resistencias)"}

static func mejoras_activas() -> bool:
	return bool(Opciones.v.get("auto_mejoras", false))

static func estilo() -> String:
	return str(Opciones.v.get("auto_estilo", "equilibrado"))

static func _fam(op: Dictionary) -> String:
	if op.has("familia"):
		return str(op.familia)
	return Datos.familia_de(str(op.get("id", "")))

## Puntuación de una opción de mejora o de cofre (más alta = mejor)
static func puntuar(op: Dictionary, p: Node2D) -> float:
	var j = p.jugador
	var est := estilo()
	var vida_frac: float = j.vida / maxf(j.vida_max, 1.0)
	var s := 0.0
	match str(op.tipo):
		"subir": s = 50.0
		"arma": s = 42.0
		"recamara": s = 46.0 if not j.hay_recamara_vacia() else 12.0
		"bala": s = 38.0 if j.hay_recamara_vacia() else 5.0
		"arma_nueva": s = 40.0 + (8.0 if j.armas.size() < 2 else 0.0)
		"subir_polvora": s = 30.0
		"polvora":
			var afin := 0
			for bid in j.tambor:
				afin = maxi(afin, Datos.afinidad_polvora(str(op.id), Datos.familia_de(bid)))
			s = 24.0 + afin * 10.0
		"investigar": s = 28.0
		"pasiva": s = 20.0 + (12.0 if str(op.id) == "vida" and vida_frac < 0.5 else 0.0)
		"encantamiento": s = 20.0 + Datos.valor_encantamiento(str(op.id)) * 0.2
		"pocion": s = 15.0
		"curar": s = 80.0 if vida_frac < 0.5 else 1.0
	var f := _fam(op)
	match est:
		"elementos":
			if f in ELEMENTOS: s += 22.0
			if str(op.tipo) in ["polvora", "subir_polvora"]: s += 12.0
			if str(op.tipo) == "pasiva" and str(op.id) in ["fuego", "frio", "veneno", "electrico"]: s += 18.0
		"potencia":
			if f in POTENCIA: s += 22.0
			if str(op.tipo) in ["arma", "recamara", "arma_nueva"]: s += 10.0
			if str(op.tipo) == "pasiva" and str(op.id) in ["cadencia", "recarga", "fuerza"]: s += 18.0
		"invocaciones":
			if f in INVOCACION: s += 30.0
			if str(op.tipo) == "recamara": s += 6.0
		"defensa":
			if str(op.tipo) == "pasiva" and str(op.id) in ["vida", "regen", "movimiento"]: s += 26.0
			if str(op.tipo) == "encantamiento":
				var ef: Dictionary = Datos.objetos.encantamientos.get(str(op.id), {}).get("efecto", {})
				if str(ef.get("tipo", "")) in ["vida_max", "regen", "resistencia", "inmunidad", "velocidad"]: s += 25.0
			if str(op.tipo) == "curar": s += 20.0
	return s

static func elegir(ops: Array, p: Node2D) -> Dictionary:
	var mejor: Dictionary = {}
	var ms := -1e9
	for o in ops:
		var s := puntuar(o, p)
		if s > ms:
			ms = s
			mejor = o
	return mejor

# ---------------------------------------------------------------- pociones
static func modo_pociones() -> String:
	return str(Opciones.v.get("auto_pociones", "inteligente"))

static func _cura(id: String) -> float:
	var t := 0.0
	for ef in Datos.objetos.pociones.get(id, {}).get("efectos", []):
		if str(ef.tipo) == "curar":
			t += float(ef.cantidad)
		elif str(ef.tipo) == "regen":
			t += float(ef.cantidad) * float(ef.get("seg", 10.0)) / maxf(float(ef.get("cada", 1.0)), 0.01) * 0.5
	return t

static func _tiene(id: String, tipo: String) -> bool:
	for ef in Datos.objetos.pociones.get(id, {}).get("efectos", []):
		if str(ef.tipo) == tipo:
			return true
	return false

## Devuelve el hueco de la poción a beber ahora (-1: ninguna)
static func pocion_a_beber(p: Node2D) -> int:
	var modo := modo_pociones()
	var j = p.jugador
	if modo == "no" or not j.vivo or j.espera_pocion > 0 or j.pociones.is_empty():
		return -1
	var umbral := float(Opciones.v.get("auto_umbral", 0.4))
	if modo == "emergencias":
		umbral = minf(umbral, 0.25)
	var falta: float = j.vida_max - j.vida
	# curación: la que mejor cubre lo que falta (la más pequeña que llega; si ninguna llega, la más grande)
	if j.vida < j.vida_max * umbral:
		var elegido := -1
		var mejor := 1e9
		var mayor := -1
		var mayor_c := 0.0
		for i in j.pociones.size():
			var c := _cura(str(j.pociones[i].id))
			if c <= 0.0:
				continue
			if c >= falta * 0.6 and c < mejor:
				mejor = c
				elegido = i
			if c > mayor_c:
				mayor_c = c
				mayor = i
		if elegido >= 0 or mayor >= 0:
			return elegido if elegido >= 0 else mayor
	if modo != "inteligente":
		return -1
	var cerca: int = p.vecinos(j.position, 220.0).size()
	var jefe_cerca: bool = p.get("jefe_actual") != null and is_instance_valid(p.jefe_actual) and p.jefe_actual.position.distance_to(j.position) < 420.0
	for i in j.pociones.size():
		var id := str(j.pociones[i].id)
		if _tiene(id, "velocidad") and (jefe_cerca or cerca >= 14) and not _activa(j, id):
			return i
		if _tiene(id, "agua") and cerca >= 12:
			return i
		if _tiene(id, "resistencia") and j.veneno_pilas >= 3:
			return i
		if _tiene(id, "caos") and p.get("caos") and p.caos.activo and (p.caos.t < 90.0 and not p.caos.liberado):   # 0.17: sifón antes de que despierte
			return i
	return -1

static func _activa(j, id: String) -> bool:
	for e in j.estados:
		if str(e.id) == id:
			return true
	return false
