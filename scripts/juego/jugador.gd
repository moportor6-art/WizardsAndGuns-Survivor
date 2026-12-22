extends Node2D
## El Gunmancer: se mueve con el joystick y su pistola dispara sola las balas del tambor, en orden, al enemigo más cercano.

const Animado := preload("res://scripts/juego/animado.gd")

var partida: Node2D
var spr: Animado
var vida := 1000.0
var vida_max := 1000.0
var radio := 18.0
var velocidad := 230.0
var invulnerable := 0.0
var vivo := true
var mirando := Vector2.DOWN

# 0.3: varias armas a la vez (cada una con su tambor) y la mochila con balas y pólvoras sueltas
const Arma := preload("res://scripts/juego/arma.gd")
var armas: Array = []
var mochila: Array = []          # [{"tipo": "bala"|"polvora", "id": "..."}]
const MAX_ARMAS := 3
const MAX_MOCHILA := 12          # base; 0.6: los encantamientos de mochila suman huecos (mochila_max())
const MAX_POCIONES := 4          # 0.6: huecos del cinturón de pociones

# encantamientos (niveles)
var pasivas: Dictionary = {}
# 0.5: investigación dentro de la partida: «+» extra por familia de bala, sobre lo investigado entre partidas
var mas_partida: Dictionary = {}
# 0.6: equipo (ranura -> encantamiento del original), cinturón de pociones y efectos temporales de las pociones
const RANURAS := ["sombrero", "tunica", "guantes", "botas", "amuleto", "mochila"]
var equipo: Dictionary = {}
var pociones: Array = []          # [{"id": "healing-01", "n": 2}]
var estados: Array = []           # [{"clave": "movimiento", "valor": 0.15, "t": 125.0, "id": "coffee-1"}]
var espera_pocion := 0.0
var _bono: Dictionary = {}        # suma de los efectos del equipo y de las pociones, por clave de pasiva
# 0.8: estados elementales que causan los ataques enemigos
var quema_t := 0.0
var quema_dps := 0.0
var frio_t := 0.0
var congelado_t := 0.0
var veneno_pilas := 0
var veneno_t := 0.0
var _empuje := Vector2.ZERO
var _anim_especial := ""
var _anim_t := 0.0

## 0.11.2: el Gunmancer sostiene el arma de la mano con la pose del original (sistema de apuntado del Spine);
## las animaciones sin variante por arma (esquiva, beber, daño, morir...) son las de siempre.
const SPRITE_ARMA := {"smg": "gunmancer_smg", "shotgun": "gunmancer_shotgun", "rifle": "gunmancer_rifle", "mortar": "gunmancer_mortar",
	"minigun": "gunmancer_minigun", "tommygun": "gunmancer_tommy"}
# 1.0.12: personaje (el Gunmancer o un crossover de MagicCraft, scripts/core/cruce.gd)
const Cruce := preload("res://scripts/core/cruce.gd")
var personaje := "gunmancer"
var base_sprite := "gunmancer"

func _poner_base(nombre: String, reiniciar := false) -> void:
	spr.poner(base_sprite, Cruce.anim(personaje, nombre) if personaje != "gunmancer" else nombre, reiniciar)

func sprite_actual() -> String:
	if personaje != "gunmancer":   # 1.0.12: los crossover no tienen poses por arma
		return base_sprite
	if armas.is_empty():
		return "gunmancer"
	var f := str(armas[0].familia)
	return str(SPRITE_ARMA.get(f, SPRITE_ARMA.get(str(Datos.familias_armas.get(f, {}).get("pose", "")), "gunmancer")))   # 0.23: armas raras y de jefe: la pose de su tipo

func _poner_anim(nombre: String, reiniciar := false) -> void:
	var sp := sprite_actual()
	if personaje != "gunmancer":
		_poner_base(nombre, reiniciar)
	elif sp != "gunmancer" and spr.tiene_en(sp, nombre):
		spr.poner(sp, nombre, reiniciar)
	else:
		spr.poner("gunmancer", nombre, reiniciar)

func _especial(nombre: String, seg: float, quieto: bool) -> void:
	if quieto and _ultimo_mv.length() > 0.1:
		return
	_anim_especial = nombre
	_anim_t = seg
	_poner_anim(nombre, true)
var _ultimo_mv := Vector2.ZERO

# ---------------------------------------------------------------- 0.11: esquiva, carrera, apuntado y cambio de arma
## Esquiva del original: cargas ("pips") que se recargan una a una; durante el salto no recibe daño.
## Mantener el botón de esquiva corre (más rápido, sin disparar). Parámetros: balance.json "jugador.esquiva_*".
var esq_cargas := 2.0
var _esq_t := 0.0
var _esq_dir := Vector2.RIGHT
var _fantasmas: Array = []       # [Sprite2D, t] estela del salto
var corriendo := false
var apuntado := Vector2.ZERO      # segundo joystick o stick derecho del mando (cero: las armas apuntan solas)
var torre_bono: Dictionary = {}   # 0.14/0.15: bonos de las salas de la Torre y la decoración (vida_pct, experiencia, oro)

## 0.15: el Altar de resurrección de la Torre te devuelve a la vida una vez por partida
func _resucitar() -> void:
	if int(partida.get("resurrecciones") if partida.get("resurrecciones") != null else 0) <= 0:
		# 1.0.10: Segundo aliento (pasiva del Caos): una vez por partida, al 30 %
		if not partida.aliento_usado and load("res://scripts/core/armeria.gd").tiene_pasiva("aliento"):
			partida.aliento_usado = true
			vida = vida_max * 0.3
			invulnerable = 2.5
			_especial("tele_in", 0.5, false)
			partida.hud.aviso("¡Segundo aliento!")
			vibrar(300, 1.0)
		return
	partida.resurrecciones -= 1
	vida = vida_max * 0.5
	invulnerable = 2.5
	_especial("tele_in", 0.5, false)
	partida.hud.aviso("¡El Altar de resurrección te devuelve a la vida!")
	vibrar(300, 1.0)

func esq_max() -> int:
	return int(Datos.b("jugador", "esquiva_cargas", 2))

func esquivando() -> bool:
	return _esq_t > 0.0

func esquivar(dir: Vector2 = Vector2.ZERO) -> bool:
	if not vivo or _esq_t > 0.0 or esq_cargas < 1.0 or partida.en_pausa:
		return false
	esq_cargas -= 1.0
	_esq_t = float(Datos.b("jugador", "esquiva_dur", 0.22))
	_esq_dir = dir.normalized() if dir.length() > 0.1 else (_ultimo_mv.normalized() if _ultimo_mv.length() > 0.1 else mirando)
	invulnerable = maxf(invulnerable, _esq_t + 0.08)
	_poner_base("esquivar_atras" if _esq_dir.y < -0.35 else "esquivar", true)
	Sonido.efecto("esquiva_%d" % randi_range(1, 4), -4, 0.1)
	vibrar(15, 0.25)
	return true

func _paso_esquiva(dt: float) -> void:
	var rec := float(Datos.b("jugador", "esquiva_recarga", 1.6)) * maxf(0.2, 1.0 - pasiva("esquiva_recarga"))
	esq_cargas = minf(float(esq_max()), esq_cargas + dt / maxf(rec, 0.1))
	if _esq_t > 0.0:
		var dur := float(Datos.b("jugador", "esquiva_dur", 0.22))
		var dist := float(Datos.b("jugador", "esquiva_dist", 170.0)) * (1.0 + pasiva("esquiva_distancia"))
		position += _esq_dir * dist / dur * minf(dt, _esq_t)
		_esq_t -= dt
		if int(_esq_t / 0.05) != int((_esq_t + dt) / 0.05):
			_fantasma()
	for f in _fantasmas.duplicate():
		f[1] -= dt
		f[0].modulate.a = clampf(f[1] / 0.25, 0.0, 1.0) * 0.5
		if f[1] <= 0:
			f[0].queue_free()
			_fantasmas.erase(f)

func _fantasma() -> void:
	if spr.texture == null or not partida.get("entidades"):
		return
	var g := Sprite2D.new()
	g.texture = spr.texture
	g.region_enabled = true
	g.region_rect = spr.region_rect
	g.offset = spr.offset
	g.flip_h = spr.flip_h
	g.scale = spr.scale
	g.position = position + spr.position
	g.modulate = Color(1.0, 0.75, 0.45, 0.5)
	g.z_index = -1
	partida.entidades.add_child(g)
	_fantasmas.append([g, 0.25])

## Cambio rápido: el arma de la mano pasa al final y la siguiente va a la mano (el tambor del HUD es el de la mano)
func cambiar_arma() -> void:
	if armas.size() < 2:
		return
	armas.push_back(armas.pop_front())
	_especial("cambiar", 0.25, false)   # 0.11.1: cambio de arma del original
	Sonido.recarga(str(armas[0].datos.get("id", "pistol")))

## 1.0.3: HUD dinámico (Mod Plus): a la mano va el arma que conviene. Con un jefe cerca, la más fuerte con balas;
## si no, si la de la mano recarga o se quedó sin balas, la siguiente que tenga balas. Sin cambios seguidos (1,5 s).
var _cambio_t := 0.0
func _cambio_auto(dt: float) -> void:
	_cambio_t -= dt
	if armas.size() < 2 or _cambio_t > 0.0 or not bool(Opciones.v.get("hud_dinamico", false)):
		return
	var lista := armas.filter(func(a): return a.recargando <= 0 and a.cargadas() > 0)
	if lista.is_empty():
		return
	var mejor = null
	var jefe = partida.get("jefe_actual") if partida else null
	if jefe != null and is_instance_valid(jefe) and jefe.position.distance_to(position) < 700.0:
		var md := -1.0
		for a in lista:
			if fuerza_arma(a) > md:
				md = fuerza_arma(a)
				mejor = a
	elif armas[0].recargando > 0 or armas[0].cargadas() == 0:
		mejor = lista[0]
	if mejor == null or mejor == armas[0]:
		return
	armas.erase(mejor)
	armas.push_front(mejor)
	_cambio_t = 1.5
	_especial("cambiar", 0.25, false)
	Sonido.recarga(str(armas[0].datos.get("id", "pistol")))

## Daño aproximado por segundo del arma (para elegir la más fuerte con el jefe)
static func fuerza_arma(a) -> float:
	var d: Dictionary = a.datos
	var t := float(a.tam_tambor())
	var ciclo := t * float(d.get("entre_tiros", 0.5)) + float(d.get("recarga", 1.2))
	return t * float(d.get("balas_por_tiro", 1)) * float(d.get("mult_efecto", 1.0)) / maxf(ciclo, 0.1)

## Vibración del teléfono y del mando (Opciones > Mod Plus > Vibración)
func vibrar(ms: int, fuerza: float = 0.5) -> void:
	if not bool(Opciones.v.get("vibracion", true)):
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms, clampf(fuerza, 0.05, 1.0))
	for d in Input.get_connected_joypads():
		Input.start_joy_vibration(d, fuerza * 0.6, fuerza, ms / 1000.0)

func iniciar(p: Node2D) -> void:
	partida = p
	vida_max = Datos.vida_jugador
	vida = vida_max
	radio = float(Datos.b("jugador", "radio", 18))
	velocidad = float(Datos.b("jugador", "velocidad", 230))
	personaje = Cruce.personaje()
	var cd: Dictionary = Cruce.datos(personaje)
	var a = Arma.new()
	if personaje != "gunmancer":   # 1.0.12: crossover: su arma, su tambor y su vida
		base_sprite = str(cd.get("sprite", "gunmancer"))
		a.iniciar(str(cd.get("arma", "pistol")), 1)
		a.recamaras = (cd.get("recamaras", []) as Array).duplicate(true)
		for i in int(Datos.b("jugador", "recamaras_inicio", 1)) - a.recamaras.size():
			a.recamaras.append({"bala": "", "polvoras": []})
		vida_max *= float(cd.get("vida_mult", 1.0))
		vida = vida_max
	else:
		a.iniciar("pistol", 1)
		a.recamaras = [{"bala": str(Datos.b("jugador", "bala_inicio", "damage-1")), "polvoras": []}]
		for i in int(Datos.b("jugador", "recamaras_inicio", 1)) - 1:
			a.recamaras.append({"bala": "", "polvoras": []})
	armas.append(a)
	# 1.0.8: capa detrás del Gunmancer para las armas que pasan por atrás de su giro y las sombras
	_armas_atras = Node2D.new()
	_armas_atras.z_index = -1
	_armas_atras.draw.connect(func(): dibujar_armas_flotantes(_armas_atras, false, -position))
	add_child(_armas_atras)
	_aura_caos = load("res://scripts/core/armeria.gd").aura()
	spr = Animado.new()
	add_child(spr)
	_poner_base("idle")

## Compatibilidad con la 0.1/0.2: el arma principal y su tambor
var arma: Dictionary:
	get: return armas[0].datos if not armas.is_empty() else {}
var arma_nivel: int:
	get: return armas[0].nivel if not armas.is_empty() else 1
var tambor: Array:
	get:
		var r: Array = []
		for a in armas:
			r.append_array(a.balas())
		return r
var recamaras: int:
	get: return armas[0].recamaras.size() if not armas.is_empty() else 0

func poner_arma(n: int) -> void:
	armas[0].poner_nivel(n)

func tam_tambor() -> int:
	return armas[0].tam_tambor()

func alcance() -> float:
	var m := 0.0
	for a in armas:
		m = maxf(m, a.alcance())
	return m

func tiene_arma(fam: String) -> bool:
	for a in armas:
		if a.familia == fam:
			return true
	return false

func anadir_arma(fam: String) -> void:
	if armas.size() >= MAX_ARMAS:
		return
	var a = Arma.new()
	a.iniciar(fam, 1)
	# llega cargada con una copia de la primera bala de la pistola (la mejora de esa bala sube las dos)
	var base: String = armas[0].balas()[0] if not armas.is_empty() and armas[0].cargadas() > 0 else "damage-1"
	a.recamaras = [{"bala": base, "polvoras": []}]
	armas.append(a)
	auto_cargar()

## Coloca una bala nueva en la primera recámara vacía (o en la mochila)
func cargar_bala(id: String) -> bool:
	for a in armas:
		for c in a.recamaras:
			if str(c.bala) == "":
				c.bala = id
				return true
	if mochila.size() < mochila_max():
		mochila.append({"tipo": "bala", "id": id})
	return false

func hay_recamara_vacia() -> bool:
	for a in armas:
		for c in a.recamaras:
			if str(c.bala) == "":
				return true
	return false

## Pólvora nueva: va a la recámara con hueco cuya bala le va mejor (o a la mochila)
func cargar_polvora(pid: String) -> bool:
	var mejor = null
	var puntos := -1
	for a in armas:
		for c in a.recamaras:
			if str(c.bala) == "" or c.polvoras.size() >= a.MAX_POLVORAS:
				continue
			var pt: int = Datos.afinidad_polvora(pid, Datos.familia_de(str(c.bala))) * 10 - c.polvoras.size()
			if pt > puntos:
				puntos = pt
				mejor = c
	if mejor != null:
		mejor.polvoras.append(pid)
		return true
	if mochila.size() < mochila_max():
		mochila.append({"tipo": "polvora", "id": pid})
	return false

func hay_hueco_polvora() -> bool:
	for a in armas:
		for c in a.recamaras:
			if str(c.bala) != "" and c.polvoras.size() < a.MAX_POLVORAS:
				return true
	return false

## Sube de nivel una familia de bala (o de pólvora) en todas las recámaras y en la mochila
func subir_bala(viejo: String, nuevo: String) -> void:
	for a in armas:
		for c in a.recamaras:
			if c.bala == viejo:
				c.bala = nuevo
	for m in mochila:
		if m.tipo == "bala" and m.id == viejo:
			m.id = nuevo

## 0.5: nivel «+» con el que dispara una bala: lo investigado entre partidas más lo investigado en esta, hasta el máximo del original
func nivel_mas(bid: String) -> int:
	return mini(Datos.mas_max(bid), Datos.mas_investigado(bid) + int(mas_partida.get(Datos.familia_de(bid), 0)))

func subir_polvora(viejo: String, nuevo: String) -> void:
	for a in armas:
		for c in a.recamaras:
			for i in c.polvoras.size():
				if c.polvoras[i] == viejo:
					c.polvoras[i] = nuevo
	for m in mochila:
		if m.tipo == "polvora" and m.id == viejo:
			m.id = nuevo

func polvoras_cargadas() -> Array:
	var r: Array = []
	for a in armas:
		for c in a.recamaras:
			r.append_array(c.polvoras)
	for m in mochila:
		if m.tipo == "polvora":
			r.append(m.id)
	return r

func balas_todas() -> Array:
	var r: Array = tambor
	for m in mochila:
		if m.tipo == "bala":
			r.append(m.id)
	return r

## Auto-cargar: llena las recámaras vacías con lo que haya en la mochila
func auto_cargar() -> void:
	var resto: Array = []
	for m in mochila:
		if m.tipo == "bala" and hay_recamara_vacia():
			cargar_bala(m.id)
		else:
			resto.append(m)
	mochila = resto
	resto = []
	for m in mochila:
		if m.tipo == "polvora" and hay_hueco_polvora():
			cargar_polvora(m.id)
		else:
			resto.append(m)
	mochila = resto

func nivel_pasiva(k: String) -> int:
	return int(pasivas.get(k, 0))

func pasiva(k: String) -> float:
	return nivel_pasiva(k) * float(Datos.mejoras.get("pasivas", {}).get(k, {}).get("por_nivel", 0.0)) + float(_bono.get(k, 0.0)) + float(torre_bono.get("p_" + k, 0.0))   # 1.0.9: Gunmancer de la Armería

# ---------------------------------------------------------------- 0.6: equipo, pociones y efectos temporales
func mochila_max() -> int:
	return MAX_MOCHILA + int(_bono.get("mochila", 0.0))

## Efecto de un encantamiento o poción del original -> clave de pasiva del survivor y cuánto suma
static func bono_de(ef: Dictionary) -> Array:
	match str(ef.get("tipo", "")):
		"dano_elemento":
			var el := str(ef.elemento)
			return [{"vida": "curacion"}.get(el, el), float(ef.mult) - 1.0]
		"cadencia":   # menos tiempo entre tiros = más cadencia
			return ["cadencia", 1.0 / maxf(0.05, 1.0 - float(ef.cantidad)) - 1.0]
		"recarga": return ["recarga", float(ef.cantidad)]
		"velocidad": return ["movimiento", float(ef.cantidad)]
		"regen": return ["regen", float(ef.cantidad) / maxf(0.01, float(ef.cada))]
		"vida_max": return ["vida_plana", float(ef.cantidad)]
		"mochila": return ["mochila", float(ef.cantidad)]
		"retroceso": return ["retroceso", float(ef.cantidad)]
		"resistencia": return ["res_" + str(ef.elemento), float(ef.cantidad)]   # 0.8
		"inmunidad": return ["inm_" + str(ef.estado), 1.0]
		"esquiva_distancia": return ["esquiva_distancia", float(ef.cantidad)]   # 0.11
		"esquiva_recarga": return ["esquiva_recarga", float(ef.cantidad)]
	return []

func recalcular_bonos() -> void:
	_bono = {}
	for r in equipo:
		var b := bono_de(Datos.objetos.encantamientos.get(equipo[r], {}).get("efecto", {}))
		if not b.is_empty():
			_bono[b[0]] = float(_bono.get(b[0], 0.0)) + b[1]
	for e in estados:
		_bono[e.clave] = float(_bono.get(e.clave, 0.0)) + float(e.valor)
	recalcular_vida()

## Salud máxima: la del original, más el encantamiento de salud (por nivel) y la salud plana del equipo
func recalcular_vida() -> void:
	var antes := vida_max
	vida_max = Datos.vida_jugador * (1.0 + nivel_pasiva("vida") * float(Datos.mejoras.get("pasivas", {}).get("vida", {}).get("por_nivel", 0.0)) + float(torre_bono.get("vida_pct", 0.0))) + float(_bono.get("vida_plana", 0.0))
	if vida_max > antes:
		vida += vida_max - antes
	vida = minf(vida, vida_max)

## Ranura donde iría un encantamiento: la primera libre de las suyas o, si están todas ocupadas, la del más flojo
func ranura_para(eid: String) -> String:
	var validas: Array = Datos.objetos.encantamientos.get(eid, {}).get("ranuras", [])
	var mejor := ""
	for r in validas:
		if not equipo.has(r):
			return str(r)
		if mejor == "" or Datos.valor_encantamiento(str(equipo[r])) < Datos.valor_encantamiento(str(equipo[mejor])):
			mejor = str(r)
	return mejor

## Equipa un encantamiento; devuelve el que había en esa ranura ("" si estaba libre)
func equipar(eid: String, ranura: String = "") -> String:
	if ranura == "":
		ranura = ranura_para(eid)
	if ranura == "":
		return ""
	var viejo := str(equipo.get(ranura, ""))
	equipo[ranura] = eid
	recalcular_bonos()
	return viejo

func quitar_equipo(ranura: String) -> String:
	var viejo := str(equipo.get(ranura, ""))
	equipo.erase(ranura)
	recalcular_bonos()
	return viejo

func anadir_pocion(id: String, n: int = 1) -> bool:
	var pila := int(Datos.objetos.pociones.get(id, {}).get("pila", 5))
	for p in pociones:
		if p.id == id and int(p.n) < pila:
			p.n = mini(pila, int(p.n) + n)
			return true
	if pociones.size() < MAX_POCIONES:
		pociones.append({"id": id, "n": mini(pila, n)})
		return true
	return false

## Bebe la poción del hueco i del cinturón con los efectos del original
func usar_pocion(i: int) -> bool:
	if i < 0 or i >= pociones.size() or espera_pocion > 0 or not vivo:
		return false
	if partida.get("desafio_ef") is Dictionary and partida.desafio_ef.has("sin_pociones"):   # 0.16: desafío
		return false
	var p: Dictionary = pociones[i]
	var d: Dictionary = Datos.objetos.pociones.get(str(p.id), {})
	for ef in d.get("efectos", []):
		match str(ef.tipo):
			"curar":
				curar(float(ef.cantidad) * float(Datos.b("objetos", "mult_curar", 1.0)))
			"regen", "velocidad":
				var b := bono_de(ef)
				estados = estados.filter(func(x): return x.id != str(p.id))
				estados.append({"clave": b[0], "valor": b[1], "t": float(ef.get("seg", 10.0)), "id": str(p.id), "tipo": str(ef.tipo)})
			"caos":   # 0.17: sifón de caos
				if partida.get("caos"):
					partida.caos.sifon(float(ef.cantidad))
			"agua":
				partida.obj.salpicar(position, float(ef.radio) * float(Datos.b("mundo", "px_por_unidad", 32)) * 2.0)
			"veneno":   # 0.23: veneno arrojadizo (recetas especiales de la investigación)
				var r := float(ef.radio)
				for e in partida.vecinos(position, r):
					if e.vivo and e.encantado <= 0:
						partida.bal.envenenar(e, int(ef.pilas), 70, {})
						if ef.has("miedo") and not e.jefe:
							e.miedo = maxf(e.miedo, float(ef.miedo))
				partida.zonas.append({"pos": position, "r": r, "t": 0.0, "dur": 0.6, "tipo": "destello", "color": Color(0.45, 0.9, 0.3, 0.45)})
	espera_pocion = float(d.get("recarga", 1.5))
	p.n = int(p.n) - 1
	if int(p.n) <= 0:
		pociones.remove_at(i)
	recalcular_bonos()
	Sonido.efecto("curar", -4)
	_especial("beber", 0.42, false)   # 0.11.1: trago del original (actions/potion)
	return true

## 0.8: el ataque de un enemigo deja su estado (si el equipo no da inmunidad)
func inmune(estado: String) -> bool:
	return pasiva("inm_" + estado) > 0.0

func estado_elemental(elemento: String, dano: float) -> void:
	var e: Dictionary = Datos.b("efectos_jugador", elemento, {})
	match elemento:
		"fuego":
			if not inmune("fuego"):
				quema_t = float(e.get("seg", 3.0))
				quema_dps = maxf(quema_dps if quema_t > 0 else 0.0, dano * float(e.get("parte", 0.12)))
		"frio":
			if not inmune("frio"):
				frio_t = float(e.get("seg", 2.5))
		"congelar":
			if not inmune("frio"):
				frio_t = float(e.get("seg", 2.5))
			if not inmune("congelar") and frio_t > 0:
				congelado_t = float(Datos.b("efectos_jugador", "congelar_seg", 0.8))
		"veneno":
			if not inmune("veneno"):
				veneno_pilas = mini(int(e.get("max", 10)), veneno_pilas + 1)
				veneno_t = float(e.get("seg", 4.0))
		"electrico":
			if not inmune("arcos"):
				vida -= dano * float(e.get("arco", 0.25))   # el arco salta a quien lo recibe
		"fuerza":
			pass   # el empujón lo da la onda

func empujar(v: Vector2) -> void:
	_empuje += v * maxf(0.2, 1.0 - pasiva("res_fuerza"))

func _elementales(dt: float) -> void:
	if _cura_prog_t > 0:   # 0.23
		_cura_prog_t -= dt
		curar(_cura_prog_ps * dt)
	if quema_t > 0:
		quema_t -= dt
		vida -= quema_dps * dt
	if veneno_pilas > 0:
		vida -= veneno_pilas * float(Datos.b("efectos_jugador", "veneno_dps_pila", 3.0)) * maxf(0.2, 1.0 - pasiva("res_veneno")) * dt
		veneno_t -= dt
		if veneno_t <= 0:
			veneno_pilas -= 1
			veneno_t = 1.0
	frio_t = maxf(0.0, frio_t - dt)
	congelado_t = maxf(0.0, congelado_t - dt)
	if vida <= 0 and vivo:
		_resucitar()
	if vida <= 0 and vivo:
		vida = 0
		vivo = false   # muere por la quemadura o el veneno
		_poner_base("morir")

## Multiplicador de movimiento por los estados (frío ralentiza, congelado no se mueve)
func lentitud() -> float:
	if congelado_t > 0:
		return 0.0
	return 1.0 - float(Datos.b("efectos_jugador", "frio_lento", 0.4)) if frio_t > 0 else 1.0

func _estados(dt: float) -> void:
	_elementales(dt)
	espera_pocion = maxf(0.0, espera_pocion - dt)
	if estados.is_empty():
		return
	var antes := estados.size()
	for e in estados:
		e.t = float(e.t) - dt
	estados = estados.filter(func(x): return float(x.t) > 0.0)
	if estados.size() != antes:
		recalcular_bonos()

func paso(dt: float, entrada: Vector2) -> void:
	if not vivo:
		spr.avanzar(dt)
		return
	invulnerable = maxf(0.0, invulnerable - dt)
	_estados(dt)
	_paso_esquiva(dt)
	var mv := entrada.limit_length(1.0)
	_ultimo_mv = mv
	var terreno: float = partida.mapa.velocidad_en(position) if partida.get("mapa") else 1.0   # 0.9: agua profunda lenta, caminos rápidos
	var carrera := float(Datos.b("jugador", "carrera", 1.35)) if corriendo and mv.length() > 0.1 else 1.0
	if _esq_t > 0.0:
		carrera = 0.0   # durante el salto manda la esquiva
	position += mv * velocidad * (1.0 + pasiva("movimiento")) * lentitud() * terreno * carrera * dt + _empuje * dt
	_empuje = _empuje.move_toward(Vector2.ZERO, 1800.0 * dt)
	var regen := pasiva("regen")
	if regen > 0 and not (partida.get("desafio_ef") is Dictionary and partida.desafio_ef.has("sin_curacion")):
		vida = minf(vida_max, vida + regen * dt)
	# animación: de frente o de espaldas según hacia dónde apunta; 0.2: golpe y retroceso del disparo del original
	var atras := mirando.y < -0.35
	var nombre := ("mover" if mv.length() > 0.1 else "idle") + ("_atras" if atras else "")
	_anim_t = maxf(0.0, _anim_t - dt)
	if _anim_t > 0 and _anim_especial != "":
		nombre = _anim_especial
	elif _anim_especial != "":
		_anim_especial = ""
	if _esq_t > 0.0:   # 0.11.1: la voltereta del original (actions/dash), al ritmo del salto
		nombre = "esquivar_atras" if _esq_dir.y < -0.35 else "esquivar"
	_poner_anim(nombre)
	spr.velocidad = 1.0 + mv.length() * (0.6 if corriendo else 0.3)
	if _esq_t > 0.0 and not spr.hoja.is_empty():
		spr.velocidad = float(spr.hoja.frames) / float(spr.hoja.fps) / float(Datos.b("jugador", "esquiva_dur", 0.22))
		spr.mirar(_esq_dir.x > 0)
	elif absf(mirando.x) > 0.1:
		spr.mirar(mirando.x > 0)
	spr.avanzar(dt)
	modulate.a = 0.55 if invulnerable > 0 and int(invulnerable * 20) % 2 == 0 and _esq_t <= 0.0 else 1.0
	if corriendo and mv.length() > 0.1:   # corriendo no dispara, pero las armas siguen recargando
		for a in armas:
			a.solo_recargar(dt)
		mirando = mv.normalized()
		return
	_cambio_auto(dt)
	_disparar(dt, mv)

## Cada arma dispara sola (ver arma.gd). La primera es la pistola que el Gunmancer lleva en la mano;
## las demás flotan a su lado.
func _disparar(dt: float, mv: Vector2) -> void:
	var algo := false
	for i in armas.size():
		var a = armas[i]
		var origen := position + (Vector2(mirando.x * 30, -34) if i == 0 else _pos_arma_flotante(i))
		if a.paso(dt, self, partida, origen):
			algo = true
			a.set_meta("ult_disparo", partida.tiempo)
		# 1.0.8: el giro avanza más lento y se para mientras el arma dispara su ráfaga
		# (no se queda quieta justo delante del cuerpo)
		if i > 0 and (partida.tiempo - float(a.get_meta("ult_disparo", -9.0)) > 0.35 or (sin(_fase_arma(i)) > 0.0 and absf(cos(_fase_arma(i))) < 0.6)):
			a.set_meta("fase", float(a.get_meta("fase", i * PI)) + dt * 0.9)
	if _armas_atras:
		_armas_atras.queue_redraw()
	if not armas.is_empty():
		var a0 = armas[0]
		if apuntado.length() > 0.25:
			mirando = apuntado.normalized()
		elif partida.enemigo_cercano(position, a0.alcance(), null, true):
			mirando = a0.mira
		elif mv.length() > 0.1:
			mirando = mv.normalized()
	if algo and _anim_especial != "dano" and not (mirando.y < -0.35):
		_especial("disparar", 0.3, true)

## 1.0.7: distancia ajustable en Mod Plus (1 = la de antes; por defecto 1,7 para que no tapen al Gunmancer)
## 1.0.8: cada arma lleva su propia fase (más lenta, se para al disparar)
var _armas_atras: Node2D
var _aura_caos := false   # 1.0.10
func _fase_arma(i: int) -> float:
	return float(armas[i].get_meta("fase", i * PI)) if i < armas.size() else i * PI

func _pos_arma_flotante(i: int) -> Vector2:
	var t := _fase_arma(i)
	var d := clampf(float(Opciones.v.get("armas_distancia", 1.7)), 1.0, 2.5)
	var sn := sin(t)
	# 1.0.8: por delante baja hasta los pies para no tapar la cara ni el cuerpo
	return Vector2(cos(t) * 46.0 * d, -50.0 + sn * 12.0 * d + maxf(sn, 0.0) * 36.0)

## true si el arma va por la mitad de atrás del giro (más arriba en pantalla que el centro)
func arma_atras(i: int) -> bool:
	return sin(_fase_arma(i)) < 0.0

## 1.0.8: dibuja las armas flotantes. delante=false: sombras + las de atrás (capa detrás del Gunmancer);
## delante=true: las de delante (capa de efectos). desp: de coordenadas del mundo a las de la capa.
func dibujar_armas_flotantes(c: CanvasItem, delante: bool, desp := Vector2.ZERO) -> void:
	if not delante and _aura_caos:   # 1.0.10: aura del Caos (las tres pasivas del Caos)
		var t := Time.get_ticks_msec() / 1000.0
		var pul := 0.5 + 0.5 * sin(t * 3.0)
		var cc := Color(0.85, 0.2, 0.55)
		c.draw_set_transform(position + desp + Vector2(0, 4), 0.0, Vector2(1.0, 0.38))
		c.draw_circle(Vector2.ZERO, 40.0 + 5.0 * pul, Color(cc, 0.16 + 0.08 * pul))
		c.draw_arc(Vector2.ZERO, 40.0 + 5.0 * pul, 0, TAU, 32, Color(1.0, 0.45, 0.75, 0.8), 3.0)
		c.draw_arc(Vector2.ZERO, 28.0, t * 2.0, t * 2.0 + PI * 1.2, 20, Color(cc, 0.7), 2.5)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for k in 5:
			var f := fmod(t * 0.6 + k * 0.2, 1.0)
			c.draw_circle(position + desp + Vector2(sin(k * 2.3 + t) * 26.0, -f * 80.0), 3.0 * (1.0 - f), Color(1.0, 0.5, 0.8, 0.8 * (1.0 - f)))
	for i in range(1, armas.size()):
		var a = armas[i]
		var tx: Texture2D = a.icono()
		if tx == null:
			continue
		var pa: Vector2 = pos_arma(i)
		var atras := arma_atras(i)
		if not delante:   # sombra en el suelo, a los pies del arma
			var sp := Vector2(pa.x, position.y + 6.0 + sin(_fase_arma(i)) * 10.0) + desp
			c.draw_set_transform(sp, 0.0, Vector2(1.0, 0.35))
			c.draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.28))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if atras == delante:
			continue
		var ang: float = a.mira.angle()
		var flip := absf(ang) > PI / 2
		var esc := 0.42 if atras else 0.5   # atrás, un poco más chica (profundidad)
		var alfa := 1.0 if atras else lerpf(0.45, 1.0, clampf((absf(pa.x - position.x) - 30.0) / 45.0, 0.0, 1.0))
		c.draw_set_transform(pa + desp, ang + (PI if flip else 0.0), Vector2(-esc if flip else esc, esc))
		c.draw_texture(tx, -tx.get_size() / 2, Color(0.85, 0.85, 0.9, alfa) if atras else Color(1, 1, 1, alfa))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if a.recargando > 0:
			c.draw_arc(pa + desp, 26, -PI / 2, -PI / 2 + TAU * a.progreso_recarga(self), 20, Color(1, 0.85, 0.4, 0.8), 3.0)

func pos_arma(i: int) -> Vector2:
	return position + _pos_arma_flotante(i)

func progreso_recarga() -> float:
	return armas[0].progreso_recarga(self)

var recargando: float:
	get: return armas[0].recargando if not armas.is_empty() else 0.0
var _tiros: int:
	get: return armas[0].tiros if not armas.is_empty() else 0
var _siguiente: int:
	get: return armas[0].siguiente if not armas.is_empty() else 0

func herir(cant: float) -> bool:
	if not vivo or invulnerable > 0:
		return false
	# 1.0.9: Gunmancer de la Armería y pasivas del Armero: esquiva y armadura
	if randf() < float(torre_bono.get("esquiva", 0.0)):
		invulnerable = 0.25
		return false
	cant *= maxf(0.25, 1.0 - float(torre_bono.get("armadura", 0.0)))
	vida -= cant
	invulnerable = float(Datos.b("jugador", "invulnerable", 0.45))
	vibrar(40 if cant < vida_max * 0.08 else 90, 0.4 if cant < vida_max * 0.08 else 0.8)   # 0.11
	if cant >= vida_max * 0.04:
		_especial("dano", 0.35, false)
	if vida <= 0:
		_resucitar()
	if vida <= 0:
		vida = 0
		vivo = false
		vibrar(400, 1.0)
		_poner_base("morir")
	return true

## 0.23: curación progresiva (pólvora de la bala curativa): cura «total» repartido en «seg»
var _cura_prog_t := 0.0
var _cura_prog_ps := 0.0
func cura_progresiva(total: float, seg: float) -> void:
	_cura_prog_ps = maxf(_cura_prog_ps if _cura_prog_t > 0 else 0.0, total / maxf(seg, 0.1))
	_cura_prog_t = seg

func curar(cant: float) -> void:
	if partida.get("desafio_ef") is Dictionary and partida.desafio_ef.has("sin_curacion"):   # 0.16: desafío
		return
	vida = minf(vida_max, vida + cant)
