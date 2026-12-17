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
var investigacion: Dictionary = {}     # 0.5: los 11 árboles de investigación del original
var objetos: Dictionary = {}           # 0.6: las 18 pociones y los 43 encantamientos del original
var regiones: Dictionary = {}          # 0.8: las 4 regiones (oleadas, jefes, suelo, dificultad)
var orden_regiones: Array = []
var region := "imperium"
var mapas: Dictionary = {}             # 0.9: mapas originales (biomas, suelo, objetos, estructuras y eventos)
var dificultad := 1                    # 0.9: dificultad de la partida, de 1 a 5 estrellas
var _mods: Dictionary = {}

const ARCHIVO := "user://progreso.json"
var sin_guardar := false   # las pruebas no tocan el progreso del jugador
const PROGRESO_NUEVO := {"partidas": 0, "victorias": 0, "mejor_tiempo": 0.0, "mas_bajas": 0, "oro_total": 0, "arcana": 0, "arcana_total": 0, "investigado": {}}
var progreso := PROGRESO_NUEVO.duplicate(true)

var _tex: Dictionary = {}
var _hojas: Dictionary = {}

var capas: Node = null   # 0.10.1: actualizaciones por capas (scripts/core/capas.gd)

## 0.10.1: antes de cargar nada del juego, se cargan las capas de actualización instaladas
var _capas_inicio: Dictionary = {}
func _init() -> void:
	_capas_inicio = load("res://scripts/core/capas.gd").cargar_al_arrancar()

func _enter_tree() -> void:
	load("res://scripts/core/capas.gd").informar(get_node_or_null("/root/Actualizador"), _capas_inicio)

## Vuelve a leer todos los datos (lo usa la actualización en caliente)
func recargar_datos() -> void:
	_tex.clear()
	_hojas.clear()
	_ready()

func _ready() -> void:
	if capas == null:
		capas = load("res://scripts/core/capas.gd").new()
		capas.name = "Capas"
		add_child(capas)
	balas = _json("res://data/balas.json")
	armas = _json("res://data/armas.json")
	var e := _json("res://data/enemigos.json")
	enemigos = e.get("enemigos", {})
	jefes = e.get("jefes", [])
	oleadas = e.get("oleadas", [])
	regiones = e.get("regiones", {})
	orden_regiones = e.get("orden_regiones", ["imperium"])
	_mods = e.get("modificadores", {})
	vida_jugador = float(e.get("jugador_vida", 1000))
	mejoras = _json("res://data/mejoras.json")
	balance = _json("res://data/balance.json")
	textos = _json("res://data/textos_originales.json")
	polvoras = _json("res://data/polvoras.json")
	familias_armas = _json("res://data/familias_armas.json")
	investigacion = _json("res://data/investigacion.json")
	objetos = _json("res://data/objetos.json")
	mapas = _json("res://data/mapas.json")
	_cargar_progreso()

func _json(ruta: String) -> Dictionary:
	var f := FileAccess.open(ruta, FileAccess.READ)
	if f == null:
		push_error("Falta " + ruta)
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}

## 0.8: región de la partida (oleadas y jefes); sin región en los datos se queda el Imperium de la 0.1
func usar_region(id: String) -> void:
	if not regiones.has(id):
		id = "imperium"
	region = id
	if regiones.has(id):
		oleadas = regiones[id].get("oleadas", oleadas)
		jefes = regiones[id].get("jefes", jefes)

## 0.9: multiplicadores de la dificultad elegida (balance.json "dificultad": vida y daño enemigos, premio)
func dificultad_datos() -> Dictionary:
	var l: Array = balance.get("dificultad", {}).get("niveles", [])
	if l.is_empty():
		return {"vida": 1.0, "dano": 1.0, "premio": 1.0}
	return l[clampi(dificultad, 1, l.size()) - 1]

func dificultad_premio() -> float:
	return float(dificultad_datos().get("premio", 1.0))

func region_datos() -> Dictionary:
	return regiones.get(region, {})

func enemigos_mods() -> Dictionary:
	return _mods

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
	progreso = PROGRESO_NUEVO.duplicate(true)
	guardar_progreso()

func registrar_partida(tiempo: float, bajas: int, oro: int, victoria: bool) -> void:
	progreso.partidas = int(progreso.partidas) + 1
	if victoria:
		progreso.victorias = int(progreso.victorias) + 1
	progreso.mejor_tiempo = maxf(float(progreso.mejor_tiempo), tiempo)
	progreso.mas_bajas = maxi(int(progreso.mas_bajas), bajas)
	progreso.oro_total = int(progreso.oro_total) + oro
	guardar_progreso()

# ---------------------------------------------------------------- 0.6: objetos
func icono_objeto(tipo: String, id: String) -> Texture2D:
	return textura("res://assets/iconos/objetos/%s-%s.png" % [tipo, id])

## Pociones y encantamientos cuyo efecto ya existe en el survivor (los demás llegan con su versión)
func pociones_usables() -> Array:
	return objetos.get("pociones", {}).keys().filter(func(k): return not objetos.pociones[k].has("llega"))

func encantamientos_usables() -> Array:
	return objetos.get("encantamientos", {}).keys().filter(func(k): return not objetos.encantamientos[k].has("llega"))

## Cuánto vale un encantamiento (para la tienda y para elegir cuál reemplazar)
func valor_encantamiento(eid: String) -> float:
	var ef: Dictionary = objetos.get("encantamientos", {}).get(eid, {}).get("efecto", {})
	match str(ef.get("tipo", "")):
		"vida_max": return float(ef.cantidad) / 4.0
		"regen": return float(ef.cantidad) / maxf(0.01, float(ef.cada)) * 25.0
		"dano_elemento": return (float(ef.mult) - 1.0) * 500.0
		"cadencia", "recarga": return float(ef.cantidad) * 400.0
		"velocidad": return float(ef.cantidad) * 1000.0
		"mochila": return float(ef.cantidad) * 12.0
		"retroceso": return float(ef.cantidad) * 120.0
	return 10.0

## Texto corto del efecto de un encantamiento con sus números del original
func texto_encantamiento(eid: String) -> String:
	var e: Dictionary = objetos.get("encantamientos", {}).get(eid, {})
	var ef: Dictionary = e.get("efecto", {})
	var t := str(e.get("desc", ""))
	match str(ef.get("tipo", "")):
		"vida_max": t += "\n+%d de salud máxima." % int(ef.cantidad)
		"regen": t += "\n+%d de salud cada %d s." % [int(ef.cantidad), int(ef.cada)]
		"dano_elemento": t += "\n+%d %%." % int(round((float(ef.mult) - 1.0) * 100))
		"cadencia": t += "\nTiempo entre tiros -%d %%." % int(float(ef.cantidad) * 100)
		"recarga": t += "\nRecarga -%d %%." % int(float(ef.cantidad) * 100)
		"velocidad": t += "\nVelocidad +%d %%." % int(float(ef.cantidad) * 100)
		"mochila": t += "\n+%d huecos de mochila." % int(ef.cantidad)
		"retroceso": t += "\nDispersión -%d %%." % int(float(ef.cantidad) * 100)
	return t

func texto_pocion(pid: String) -> String:
	var p: Dictionary = objetos.get("pociones", {}).get(pid, {})
	var t := str(p.get("desc", ""))
	for ef in p.get("efectos", []):
		match str(ef.tipo):
			"curar": t += "\nCura %d." % int(ef.cantidad)
			"regen": t += "\n+%d de salud cada %.1f s durante %d s." % [int(ef.cantidad), float(ef.cada), int(ef.seg)]
			"velocidad": t += "\nVelocidad +%d %% durante %d s." % [int(float(ef.cantidad) * 100), int(ef.seg)]
			"agua": t += "\nMoja a los enemigos de alrededor."
	return t

# ---------------------------------------------------------------- 0.5: investigación (árboles del original)
## Arcana de una partida: la moneda de investigación del original, por bajas, minutos, jefes y victoria (balance.json)
func arcana_partida(tiempo: float, bajas: int, jefes_vencidos: int, victoria: bool) -> int:
	var c: Dictionary = balance.get("investigacion", {})
	var a := bajas * float(c.get("arcana_baja", 0.12)) + tiempo / 60.0 * float(c.get("arcana_minuto", 8.0))
	a += jefes_vencidos * float(c.get("arcana_jefe", 60.0)) + (float(c.get("arcana_victoria", 250.0)) if victoria else 0.0)
	return int(round(a * float(c.get("arcana_mult", 1.0))))

func ganar_arcana(a: int) -> void:
	progreso["arcana"] = int(progreso.get("arcana", 0)) + a
	progreso["arcana_total"] = int(progreso.get("arcana_total", 0)) + a
	guardar_progreso()

func receta(rid: String) -> Dictionary:
	return investigacion.get("recetas", {}).get(rid, {})

func investigada(rid: String) -> bool:
	return progreso.get("investigado", {}).has(rid) or _de_inicio(rid)

func _de_inicio(rid: String) -> bool:
	for a in investigacion.get("arboles", []):
		for n in a.nodos:
			if bool(n.inicio) and not n.recetas.is_empty() and n.recetas[0] == rid:
				return true
	return false

## Coste en arcana: el del original (las que en el original cuestan solo recursos tienen un mínimo, balance.json)
func coste_receta(rid: String) -> int:
	return maxi(int(receta(rid).get("arcana", 0)), int(b("investigacion", "coste_minimo", 25)))

## Nodo de un árbol por su id
func nodo(arbol: Dictionary, id: int) -> Dictionary:
	for n in arbol.nodos:
		if int(n.id) == id:
			return n
	return {}

## Regla del original: un nodo se abre cuando su padre tiene investigada su primera receta;
## en los nodos «Upgradable» (balas con sus «+») las recetas van en orden.
func nodo_abierto(arbol: Dictionary, n: Dictionary) -> bool:
	if int(n.depende) < 0:
		return true
	var padre := nodo(arbol, int(n.depende))
	return padre.is_empty() or padre.recetas.is_empty() or investigada(str(padre.recetas[0]))

## Siguiente receta por investigar de un nodo ("" si ya está completo)
func siguiente_receta(n: Dictionary) -> String:
	for rid in n.recetas:
		if not investigada(str(rid)):
			return str(rid)
	return ""

func puede_investigar(arbol: Dictionary, n: Dictionary) -> bool:
	var rid := siguiente_receta(n)
	return rid != "" and nodo_abierto(arbol, n) and int(progreso.get("arcana", 0)) >= coste_receta(rid)

func investigar(arbol: Dictionary, n: Dictionary) -> bool:
	if not puede_investigar(arbol, n):
		return false
	var rid := siguiente_receta(n)
	progreso["arcana"] = int(progreso.get("arcana", 0)) - coste_receta(rid)
	if not progreso.has("investigado") or not progreso.investigado is Dictionary:
		progreso["investigado"] = {}
	progreso.investigado[rid] = true
	_mas_cache.clear()
	guardar_progreso()
	return true

func recetas_total() -> int:
	return investigacion.get("recetas", {}).size()

func recetas_hechas() -> int:
	var n := 0
	for rid in investigacion.get("recetas", {}):
		if investigada(rid):
			n += 1
	return n

func icono_receta(rid: String) -> Texture2D:
	var t := textura("res://assets/iconos/investigacion/%s.png" % rid)
	if t:
		return t
	var r := receta(rid)
	match str(r.get("tipo", "")):
		"polvora": return icono_polvora(str(r.objetivo))
		"bala": return icono_bala(str(r.objetivo))
		"mas": return icono_bala(str(r.bala))
	return null

# ---- niveles «+» de las balas
var _mas_cache: Dictionary = {}

## Nivel «+» investigado entre partidas de una bala (0..4)
func mas_investigado(bid: String) -> int:
	if _mas_cache.has(bid):
		return _mas_cache[bid]
	var n := 0
	for rid in investigacion.get("recetas", {}):
		var r: Dictionary = investigacion.recetas[rid]
		if str(r.tipo) == "mas" and str(r.bala) == bid and investigada(rid):
			n = maxi(n, int(r.nivel))
	n = mini(n, mas_max(bid))
	_mas_cache[bid] = n
	return n

func mas_max(bid: String) -> int:
	return balas.get(bid, {}).get("mas", []).size()

var _bala_mas: Dictionary = {}

## Datos de una bala en su nivel «+»: el proyectil del original de ese nivel (más daño o potencia).
## Guarda el valor base como <clave>0 para las reglas que escalan por la potencia.
func bala_nivel(bid: String, mas: int) -> Dictionary:
	if mas <= 0:
		return balas.get(bid, {})
	var k := "%s+%d" % [bid, mas]
	if _bala_mas.has(k):
		return _bala_mas[k]
	var base: Dictionary = balas.get(bid, {})
	var lista: Array = base.get("mas", [])
	if lista.is_empty():
		return base
	var d := base.duplicate(true)
	var cambio: Dictionary = lista[mini(mas, lista.size()) - 1]
	for c in cambio:
		if c == "efectos":
			for e in cambio.efectos:
				if not d.efectos.has(e):
					continue
				for kk in cambio.efectos[e]:
					d.efectos[e][kk + "0"] = base.efectos[e].get(kk, cambio.efectos[e][kk])
					d.efectos[e][kk] = cambio.efectos[e][kk]
		else:
			d[c] = cambio[c]
	d["mas_nivel"] = mas
	d["nombre"] = "%s +%d" % [str(base.get("nombre", bid)), mas]
	_bala_mas[k] = d
	return d

## Modo «bloqueos del original» (Opciones): solo salen en la subida de nivel las balas y pólvoras investigadas.
## Lo que no cuelga de ningún árbol sigue disponible siempre.
var _desbloqueos: Dictionary = {}
func _indice_desbloqueos() -> void:
	if not _desbloqueos.is_empty():
		return
	_desbloqueos = {"bala": {}, "polvora": {}}
	for rid in investigacion.get("recetas", {}):
		var r: Dictionary = investigacion.recetas[rid]
		if str(r.tipo) in ["bala", "polvora"]:
			_desbloqueos[r.tipo][str(r.objetivo)] = _desbloqueos[r.tipo].get(str(r.objetivo), []) + [rid]

func bala_desbloqueada(bid: String) -> bool:
	_indice_desbloqueos()
	if not _desbloqueos.bala.has(bid):
		return true
	for rid in _desbloqueos.bala[bid]:
		if investigada(rid):
			return true
	return false

func polvora_desbloqueada(pid: String) -> bool:
	_indice_desbloqueos()
	if not _desbloqueos.polvora.has(pid):
		return true
	for rid in _desbloqueos.polvora[pid]:
		if investigada(rid):
			return true
	return false
