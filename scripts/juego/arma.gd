extends RefCounted
const Armeria := preload("res://scripts/core/armeria.gd")   # 1.0.5
## 0.3: un arma del original (pistola, trabuco, carabina, varitralladora, varita cañón o especial) con su tambor.
## Cada recámara lleva una bala y hasta 2 pólvoras. Dispara sola al enemigo más cercano dentro de SU alcance:
## en cada pulso suelta las balas de todas las recámaras listas (las balas lentas del original se saltan pulsos).

var familia := "pistol"
var nivel := 1
var datos: Dictionary = {}
var recamaras: Array = []        # [{"bala": "fire-1", "polvoras": ["aoe-1"]}, ...]
var max_recamaras := 6
var tiros := 0                   # tiros que quedan antes de recargar
var recargando := 0.0
var espera := 0.0
var esperas: Array = []
var siguiente := 0
var especial := false
var mira := Vector2.RIGHT        # hacia dónde apunta (para dibujarla)

const MAX_POLVORAS := 2

func iniciar(fam: String, n: int) -> void:
	familia = fam
	var f: Dictionary = Datos.familias_armas.get(fam, {})
	especial = bool(f.get("especial", false))
	max_recamaras = 3 if fam == "mortar" else 6
	poner_nivel(n)
	if recamaras.is_empty():
		recamaras.append({"bala": "", "polvoras": []})

func poner_nivel(n: int) -> void:
	var niveles: Array = Datos.familias_armas.get(familia, {}).get("niveles", [])
	nivel = clampi(n, 1, maxi(1, niveles.size()))
	datos = Datos.armas.get(str(niveles[nivel - 1]) if niveles.size() > 0 else "pistol-1-crafted", {})
	tiros = tam_tambor()

func id() -> String:
	var niveles: Array = Datos.familias_armas.get(familia, {}).get("niveles", [])
	return str(niveles[nivel - 1]) if niveles.size() >= nivel else familia

func nombre() -> String:
	return str(datos.get("nombre", familia))

func icono() -> Texture2D:
	return Datos.textura("res://assets/iconos/armas/%s.png" % id())

func max_nivel() -> int:
	return Datos.familias_armas.get(familia, {}).get("niveles", []).size()

func tam_tambor() -> int:
	var t := maxi(1, int(datos.get("tambor", 12)))
	return t + Armeria.tambor_extra(familia, t)   # 1.0.5: entrenamiento de la Armería

func es_mortero() -> bool:
	return bool(datos.get("mortero", false))

func alcance() -> float:
	return float(datos.get("alcance", 11.0)) * float(Datos.b("mundo", "px_por_unidad", 32)) * 1.35 * (1.0 + Armeria.bono(familia, "alcance"))

func balas() -> Array:
	var r: Array = []
	for c in recamaras:
		if str(c.bala) != "":
			r.append(c.bala)
	return r

func cargadas() -> int:
	return balas().size()

func progreso_recarga(j) -> float:
	var total: float = float(datos.get("recarga", 1.2)) * maxf(0.2, 1.0 - j.pasiva("recarga")) * (1.0 - Armeria.bono(familia, "recarga"))
	return 1.0 - recargando / maxf(total, 0.01) if recargando > 0 else 1.0

## 0.11: corriendo no dispara, pero la recarga sigue
func solo_recargar(dt: float) -> void:
	if recargando > 0:
		recargando -= dt
		if recargando <= 0:
			tiros = tam_tambor()
			siguiente = 0

## Pulso de disparo (lo llama el jugador cada cuadro)
func paso(dt: float, j, partida: Node2D, origen: Vector2) -> bool:
	if recargando > 0:
		recargando -= dt
		if recargando <= 0:
			tiros = tam_tambor()
			siguiente = 0
		return false
	espera -= dt
	var objetivo = partida.enemigo_cercano(origen, alcance(), null, true)
	# 1.0: las armas flotantes apuntan al jefe si está a su alcance (la pistola sigue con el más cercano)
	if j.armas.size() > 1 and j.armas[0] != self and bool(Opciones.v.get("armas_al_jefe", true)):
		var jf = partida.jefe_cerca(origen, alcance()) if partida.has_method("jefe_cerca") else null
		if jf != null:
			objetivo = jf
	# 0.11: apuntado manual (segundo joystick o stick derecho): dispara hacia donde apuntas, haya o no enemigo
	var manual: bool = j.apuntado.length() > 0.25
	if manual:
		mira = j.apuntado.normalized()
	elif objetivo:
		mira = (objetivo.position + Vector2(0, -20) - origen).normalized()
	if espera > 0 or (objetivo == null and not manual) or cargadas() == 0:
		return false
	var destino: Vector2 = objetivo.position if objetivo and not manual else origen + mira * alcance() * 0.7
	var pulso: float = float(datos.get("entre_tiros", 0.5)) * float(Datos.b("survivor", "entre_tiros", 0.6)) / (1.0 + j.pasiva("cadencia")) * (1.0 - Armeria.bono(familia, "cadencia"))
	espera = pulso
	while esperas.size() < recamaras.size():
		esperas.append(0.0)
	var listas: Array = []
	for i in recamaras.size():
		if str(recamaras[i].bala) == "":
			continue
		esperas[i] -= pulso
		if esperas[i] <= 0.001:
			listas.append(i)
	if listas.is_empty():
		return false
	var n := listas.size()
	var por_tiro := maxi(1, int(datos.get("balas_por_tiro", 1))) + int(Armeria.bono(familia, "balas_extra"))   # 1.0.9
	var abanico := float(datos.get("dispersion", 0.0)) * (1.0 - Armeria.bono(familia, "precision"))
	var azar := (float(datos.get("azar", 0.0)) + (0.05 if familia in ["smg", "minigun", "tommygun"] else 0.0)) * maxf(0.0, 1.0 - j.pasiva("retroceso"))   # 0.6: reducción de retroceso
	# 1.0.10: Tambor sobrecargado: con el tambor lleno, la primera tanda hace +15 %
	partida.sobrecarga_tiro = tiros >= tam_tambor() and Armeria.tiene_pasiva("tambor")
	for k in n:
		var i: int = listas[k]
		var c: Dictionary = recamaras[i]
		var base_ang := (k - (n - 1) / 2.0) * 0.1
		for t in por_tiro:
			var ang := base_ang
			if por_tiro > 1:   # 1.0.9: con balas extra, un abanico mínimo para que no salgan encimadas
				ang += (t - (por_tiro - 1) / 2.0) * maxf(abanico, 0.1 * (por_tiro - 1)) / (por_tiro - 1)
			ang += randf_range(-azar, azar)
			partida.disparar_bala(origen, mira.rotated(ang), str(c.bala), datos, c.polvoras, destino if es_mortero() else Vector2.ZERO)
		var cad := float(Datos.balas.get(c.bala, {}).get("cadencia", 1.0))
		for pid in c.polvoras:
			cad += float(Datos.polvoras.get(pid, {}).get("cadencia", 0.0))
		cad = 1.0 + (cad - 1.0) * float(Datos.b("survivor", "cadencia_lenta", 0.15))
		esperas[i] = pulso * cad
	partida.sobrecarga_tiro = false
	siguiente = listas[0] + 1
	tiros -= 1
	if tiros <= 0:
		recargando = float(datos.get("recarga", 1.2)) * maxf(0.2, 1.0 - j.pasiva("recarga")) * (1.0 - Armeria.bono(familia, "recarga"))
		if partida.eco_listo:   # 1.0.10: Eco del Caos: recarga instantánea
			partida.eco_listo = false
			recargando = 0.05
		Sonido.recarga(str(datos.get("id", "pistol")))   # 0.10: recarga del original según el arma
	return true

## Para guardar/restaurar y el editor de tambor
func a_dict() -> Dictionary:
	return {"familia": familia, "nivel": nivel, "recamaras": recamaras.duplicate(true)}
