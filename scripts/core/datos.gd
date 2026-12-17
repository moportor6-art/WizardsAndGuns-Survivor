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
var arboles: Array = []                # 0.5: árboles de habilidad del original
var objetos: Dictionary = {}           # 0.6: pociones, encantamientos, cofres y Armero
var _bloqueables: Dictionary = {}      # "tipo:id" -> [[arbol, nodo, receta], ...] rangos que lo desbloquean
var _nodo: Dictionary = {}             # receta -> {arbol, nodo, rango}
var _mult_arbol: Dictionary = {}       # familia de bala -> multiplicador (caché)
var _fam_con_arbol: Dictionary = {}

const ARCHIVO := "user://progreso.json"
const VERSION_GUARDADO := 1   # 0.5: sube si cambia el formato del progreso
var sin_guardar := false   # las pruebas no tocan el progreso del jugador
var progreso := {"partidas": 0, "victorias": 0, "mejor_tiempo": 0.0, "mas_bajas": 0, "oro_total": 0, "arcana": 0, "arcana_total": 0, "arbol": {}}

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
	arboles = _json("res://data/arboles.json").get("arboles", [])
	objetos = _json("res://data/objetos.json")
	_indexar_arboles()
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
	# 0.5: si el guardado está dañado (p. ej. se cortó la batería al guardar) se usa el respaldo .bak
	for ruta in [ARCHIVO, ARCHIVO + ".bak"]:
		if not FileAccess.file_exists(ruta):
			continue
		var d = JSON.parse_string(FileAccess.get_file_as_string(ruta))
		if d is Dictionary:
			for k in d:
				progreso[k] = d[k]
			progreso["version_guardado"] = int(progreso.get("version_guardado", 1))   # JSON da floats
			return

func guardar_progreso() -> void:
	if sin_guardar:
		return
	progreso["version_guardado"] = VERSION_GUARDADO
	# 0.5: escritura segura: se escribe a un temporal y se cambia de nombre; el anterior queda como .bak
	var tmp := ARCHIVO + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(progreso, " "))
	f.close()
	if FileAccess.file_exists(ARCHIVO):
		DirAccess.copy_absolute(ARCHIVO, ARCHIVO + ".bak")
	DirAccess.rename_absolute(tmp, ARCHIVO)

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
	_mult_arbol.clear()
	guardar_progreso()
	return true

func borrar_progreso() -> void:
	progreso = {"partidas": 0, "victorias": 0, "mejor_tiempo": 0.0, "mas_bajas": 0, "oro_total": 0, "arcana": 0, "arcana_total": 0, "arbol": {}}
	_mult_arbol.clear()
	guardar_progreso()

func registrar_partida(tiempo: float, bajas: int, oro: int, victoria: bool, arcana: int = 0) -> void:
	progreso.partidas = int(progreso.partidas) + 1
	progreso.arcana = int(progreso.get("arcana", 0)) + arcana
	progreso.arcana_total = int(progreso.get("arcana_total", 0)) + arcana
	if victoria:
		progreso.victorias = int(progreso.victorias) + 1
	progreso.mejor_tiempo = maxf(float(progreso.mejor_tiempo), tiempo)
	progreso.mas_bajas = maxi(int(progreso.mas_bajas), bajas)
	progreso.oro_total = int(progreso.oro_total) + oro
	guardar_progreso()

# ---------------------------------------------------------------- 0.5: árboles de habilidad
const MEJORA_POR_RANGO := 0.06     # cada rango de "Mejora el hechizo..." da +6 % de daño a esa bala
const TOPE_ARBOL := 1.9            # tope de seguridad del bono del árbol (x1,9 como mucho)

func _indexar_arboles() -> void:
	_bloqueables.clear()
	_nodo.clear()
	for ai in arboles.size():
		var a: Dictionary = arboles[ai]
		for n in a.nodos:
			for ri in n.rangos.size():
				var r: Dictionary = n.rangos[ri]
				_nodo[r.receta] = {"arbol": ai, "nodo": n, "rango": ri}
				var o: Dictionary = r.objeto
				if str(o.id) != "" and str(o.tipo) in ["bala", "polvora", "pocion"]:
					var k := "%s:%s" % [o.tipo, o.id]
					if not _bloqueables.has(k):
						_bloqueables[k] = []
					_bloqueables[k].append(r.receta)

## ¿Está comprado (o viene de inicio) este rango?
func rango_hecho(receta: String) -> bool:
	if progreso.get("arbol", {}).has(receta):
		return true
	var i: Dictionary = _nodo.get(receta, {})
	if i.is_empty():
		return false
	# de inicio: el rango 0 de las raíces de cada árbol y lo que el original marca como completado
	return int(i.rango) == 0 and (int(i.nodo.depende) < 0 or bool(i.nodo.inicial))

## Estaciones de la Investigación básica: como en el original, cada una abre el árbol de su escuela
## (la raíz de cada escuela ya viene de inicio; el resto de sus nodos necesita la estación).
const ESTACIONES := {"recipe-skilltree-building-poison": "poison", "recipe-skilltree-building-life": "life",
	"recipe-skilltree-building-fire": "fire", "recipe-skilltree-building-frost": "frost",
	"recipe-skilltree-building-lightning": "lightning", "recipe-skilltree-building-force": "physics",
	"recipe-skilltree-building-fear": "disease", "recipe-skilltree-building-order": "order"}

## El banco de construcción de suelos y las mejoras de la Primera edición no tienen sentido en un survivor
func arbol_visible(a: Dictionary) -> bool:
	return str(a.id) != "floors"

func nodo_visible(a: Dictionary, n: Dictionary) -> bool:
	return arbol_visible(a) and not str(n.rangos[0].receta).begins_with("first-edition")

func estacion_de(arbol_id: String) -> String:
	for r in ESTACIONES:
		if ESTACIONES[r] == arbol_id:
			return r
	return ""

func arbol_abierto(a: Dictionary) -> bool:
	var e := estacion_de(str(a.id))
	return e == "" or rango_hecho(e)

## Se puede investigar si el rango anterior y el nodo padre ya están hechos
func rango_disponible(receta: String) -> bool:
	var i: Dictionary = _nodo.get(receta, {})
	if i.is_empty() or rango_hecho(receta):
		return false
	var n: Dictionary = i.nodo
	if not nodo_visible(arboles[int(i.arbol)], n) or not arbol_abierto(arboles[int(i.arbol)]):
		return false
	if int(i.rango) > 0:
		return rango_hecho(str(n.rangos[int(i.rango) - 1].receta))
	if int(n.depende) < 0:
		return true
	for p in arboles[int(i.arbol)].nodos:
		if int(p.id) == int(n.depende):
			return rango_hecho(str(p.rangos[0].receta))
	return true

func investigar(receta: String) -> bool:
	var i: Dictionary = _nodo.get(receta, {})
	if i.is_empty() or not rango_disponible(receta):
		return false
	var c := int(i.nodo.rangos[int(i.rango)].coste)
	if int(progreso.get("arcana", 0)) < c:
		return false
	progreso.arcana = int(progreso.arcana) - c
	if not progreso.has("arbol") or not progreso.arbol is Dictionary:
		progreso.arbol = {}
	progreso.arbol[receta] = true
	_mult_arbol.clear()
	guardar_progreso()
	return true

## Las balas, pólvoras y pociones que salen en algún árbol están bloqueadas hasta investigarlas
func desbloqueado(tipo: String, id: String, extra: Dictionary = {}) -> bool:
	var k := "%s:%s" % [tipo, id]
	if not _bloqueables.has(k) or extra.has(k):
		return true
	for r in _bloqueables[k]:
		if rango_hecho(r):
			return true
	return false

func sale_en_arbol(tipo: String, id: String) -> bool:
	return _bloqueables.has("%s:%s" % [tipo, id])

## ¿Tiene árbol (nodos de mejora) esta familia de bala?
func tiene_arbol(familia: String) -> bool:
	if not _fam_con_arbol.has(familia):
		var si := false
		for a in arboles:
			for nodo in a.nodos:
				if str(nodo.bala) != "" and familia_de(str(nodo.bala)) == familia:
					si = true
		_fam_con_arbol[familia] = si
	return _fam_con_arbol[familia]

## Rangos de mejora comprados para una familia de bala (todos sus nodos)
func rangos_familia(familia: String) -> int:
	var n := 0
	for a in arboles:
		for nodo in a.nodos:
			if str(nodo.bala) == "" or familia_de(str(nodo.bala)) != familia:
				continue
			for r in nodo.rangos:
				if str(r.objeto.tipo) == "mejora" and rango_hecho(str(r.receta)):
					n += 1
	return n

func mult_arbol(familia: String, extra: int = 0) -> float:
	if extra == 0 and _mult_arbol.has(familia):
		return _mult_arbol[familia]
	var m := minf(TOPE_ARBOL, 1.0 + MEJORA_POR_RANGO * float(rangos_familia(familia) + extra))
	if extra == 0:
		_mult_arbol[familia] = m
	return m

## Arcana de una partida: tiempo, bajas, jefes y victoria
func arcana_de(tiempo: float, bajas: int, jefes: int, victoria: bool) -> int:
	return int(tiempo / 60.0 * 8.0 + bajas / 20.0 + jefes * 50 + (100 if victoria else 0))

func contar_rangos() -> Vector2i:
	var hechos := 0
	var total := 0
	for a in arboles:
		if not arbol_visible(a):
			continue
		for n in a.nodos:
			if not nodo_visible(a, n):
				continue
			for r in n.rangos:
				total += 1
				if rango_hecho(str(r.receta)):
					hechos += 1
	return Vector2i(hechos, total)
