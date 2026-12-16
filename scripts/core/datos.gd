extends Node
## Datos del juego (data/*.json sacados del cliente original) y progreso guardado.

var balas: Dictionary = {}
var armas: Dictionary = {}
var enemigos: Dictionary = {}
var jefes: Array = []
var oleadas: Array = []
var vida_jugador := 1000.0
var mejoras: Dictionary = {}
var balance: Dictionary = {}
var textos: Dictionary = {}
var polvoras: Dictionary = {}          # 0.4: las pólvoras del original
var familias_armas: Dictionary = {}    # 0.3: niveles de cada familia de arma

const ARCHIVO := "user://progreso.json"
var sin_guardar := false   # las pruebas no tocan el progreso del jugador
var progreso := {"partidas": 0, "victorias": 0, "mejor_tiempo": 0.0, "mas_bajas": 0, "oro_total": 0}

var _tex: Dictionary = {}
var _hojas: Dictionary = {}

func _ready() -> void:
	balas = _json("res://data/balas.json")
	armas = _json("res://data/armas.json")
	var e := _json("res://data/enemigos.json")
	enemigos = e.get("enemigos", {})
	jefes = e.get("jefes", [])
	oleadas = e.get("oleadas", [])
	vida_jugador = float(e.get("jugador_vida", 1000))
	mejoras = _json("res://data/mejoras.json")
	balance = _json("res://data/balance.json")
	textos = _json("res://data/textos_originales.json")
	polvoras = _json("res://data/polvoras.json")
	familias_armas = _json("res://data/familias_armas.json")
	_cargar_progreso()

func _json(ruta: String) -> Dictionary:
	var f := FileAccess.open(ruta, FileAccess.READ)
	if f == null:
		push_error("Falta " + ruta)
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}

## Parámetro de data/balance.json
func b(seccion: String, clave: String, def: Variant = null) -> Variant:
	return balance.get(seccion, {}).get(clave, def)

## Texto original en español por su término de I2 (o el respaldo)
func t(termino: String, respaldo: String = "") -> String:
	return str(textos.get(termino, respaldo if respaldo != "" else termino))

func textura(ruta: String) -> Texture2D:
	if _tex.has(ruta):
		return _tex[ruta]
	var tx: Texture2D = load(ruta) if ResourceLoader.exists(ruta) else null
	_tex[ruta] = tx
	return tx

func icono_bala(id: String) -> Texture2D:
	return textura("res://assets/iconos/balas/%s.png" % id)

## Hoja de animación pre-renderizada desde Spine: {tex, frames, cols, w, h, pivot, fps, loop}
func hoja(sprite: String, anim: String) -> Dictionary:
	var k := sprite + "/" + anim
	if _hojas.has(k):
		return _hojas[k]
	var meta: Dictionary = _json("res://assets/sprites/%s/meta.json" % sprite) if not _hojas.has(sprite + "/_meta") else _hojas[sprite + "/_meta"]
	_hojas[sprite + "/_meta"] = meta
	var a: Dictionary = meta.get("anims", {}).get(anim, {})
	if a.is_empty():
		_hojas[k] = {}
		return {}
	var h := a.duplicate()
	h["tex"] = textura("res://assets/sprites/%s/%s.png" % [sprite, anim])
	if not h.has("fps"):
		h["fps"] = float(meta.get("fps", 12))
	_hojas[k] = h
	return h

## Familia y nivel de una bala ("fire-3" -> ["fire", 3]); las balas únicas tienen nivel 1
func familia_de(id: String) -> String:
	return str(balas.get(id, {}).get("familia", id))

func id_bala(familia: String, nivel: int) -> String:
	var id := "%s-%d" % [familia, nivel]
	if balas.has(id):
		return id
	return familia if balas.has(familia) else id

func nivel_max(familia: String) -> int:
	var n := 1
	for i in range(2, 6):
		if balas.has("%s-%d" % [familia, i]):
			n = i
	return n

## Pistola por nivel (el original no tiene "crafted" en el nivel 5)
func id_pistola(n: int) -> String:
	for id in ["pistol-%d-crafted" % n, "pistol-%d-offensive" % n]:
		if armas.has(id):
			return id
	return "pistol-1-crafted"

# ---------------------------------------------------------------- 0.4: pólvoras
func icono_polvora(id: String) -> Texture2D:
	var t := textura("res://assets/iconos/polvoras/%s.png" % id)
	# dos pólvoras del original no traen icono propio en el cliente: se usa el de la pólvora aleatoria
	return t if t else textura("res://assets/iconos/polvoras/random.png")

func familia_polvora(id: String) -> String:
	return str(polvoras.get(id, {}).get("familia", id))

func id_polvora(familia: String, nivel: int) -> String:
	for c in ["%s-%d" % [familia, nivel], "%s-0%d" % [familia, nivel], familia]:
		if polvoras.has(c) and int(polvoras[c].get("nivel", 1)) == nivel:
			return c
	return ""

func nivel_max_polvora(familia: String) -> int:
	var n := 1
	for i in range(2, 6):
		if id_polvora(familia, i) != "":
			n = i
	return n

func polvora_jugable(familia: String) -> bool:
	return familia in mejoras.get("polvoras", {}).get("jugables", [])

## 0..1: cuánto le conviene una pólvora a una bala (para cargarla sola en la mejor recámara)
func afinidad_polvora(pid: String, fam_bala: String) -> int:
	var f := familia_polvora(pid)
	for clave in mejoras.get("polvoras", {}).get("afinidad", {}):
		if f.begins_with(clave):
			return 1 if fam_bala in mejoras.polvoras.afinidad[clave] else 0
	return 0

func color_familia(familia: String) -> Color:
	var f: Dictionary = mejoras.get("familias", {}).get(familia, {})
	return Color(str(f.get("color", "ffffff")))

# ---------------------------------------------------------------- progreso
func _cargar_progreso() -> void:
	if not FileAccess.file_exists(ARCHIVO):
		return
	var d = JSON.parse_string(FileAccess.open(ARCHIVO, FileAccess.READ).get_as_text())
	if d is Dictionary:
		for k in d:
			progreso[k] = d[k]

func guardar_progreso() -> void:
	if sin_guardar:
		return
	var f := FileAccess.open(ARCHIVO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(progreso, " "))

## 0.2: exportar / importar / borrar el progreso (texto para pasarlo a otro teléfono)
func exportar_progreso() -> String:
	return "WAG1:" + Marshalls.utf8_to_base64(JSON.stringify(progreso))

func importar_progreso(t: String) -> bool:
	t = t.strip_edges()
	if not t.begins_with("WAG1:"):
		return false
	var d = JSON.parse_string(Marshalls.base64_to_utf8(t.substr(5)))
	if not d is Dictionary or not d.has("partidas"):
		return false
	for k in d:
		progreso[k] = d[k]
	guardar_progreso()
	return true

func borrar_progreso() -> void:
	progreso = {"partidas": 0, "victorias": 0, "mejor_tiempo": 0.0, "mas_bajas": 0, "oro_total": 0}
	guardar_progreso()

func registrar_partida(tiempo: float, bajas: int, oro: int, victoria: bool) -> void:
	progreso.partidas = int(progreso.partidas) + 1
	if victoria:
		progreso.victorias = int(progreso.victorias) + 1
	progreso.mejor_tiempo = maxf(float(progreso.mejor_tiempo), tiempo)
	progreso.mas_bajas = maxi(int(progreso.mas_bajas), bajas)
	progreso.oro_total = int(progreso.oro_total) + oro
	guardar_progreso()
