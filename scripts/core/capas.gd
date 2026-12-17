extends Node
## 0.10.1 (traído de MagicCraft Survivors 2.1.13): actualizaciones por capas (solo lo que cambió).
##
## Antes cada versión era un parche acumulado desde la APK 0.1 (66 MB en la 0.10, con todas las texturas, músicas y datos
## añadidos desde entonces). Ahora cada versión publica una CAPA con solo los archivos que cambiaron respecto a la
## versión anterior (normalmente de unos KB a pocos MB). El juego guarda las capas y las carga en orden al arrancar,
## encima del último parche acumulado.
##
## - Al arrancar (Datos._init → cargar_al_arrancar): carga las capas instaladas en orden. Si una capa recién
##   instalada no llega a arrancar bien dos veces, se quita sola (igual que el actualizador de siempre).
## - Al actualizar: descarga solo las capas que te faltan. Si te falta el parche acumulado de base (porque se
##   publicó uno nuevo), lo descarga primero con el actualizador de la APK y luego las capas de encima.
## - Aplicar: si las capas nuevas solo traen datos, texturas o sonidos, se aplican al momento, sin reiniciar.
##   Si traen código, el juego tiene que reiniciarse: en PC se cierra y se vuelve a abrir solo; en Android se cierra
##   y lo vuelves a abrir tú (Android no deja que un juego se reabra a sí mismo sin una APK nueva).
##
## Este script (y datos.gd, que lo arranca) se cargan ANTES de las capas: sus cambios viajan siempre en un parche
## acumulado nuevo (tools/hacer_capa.py lo decide solo). Sin class_name.

signal estado(texto: String)
signal resultado(tipo: String)  # al_dia | disponible | apk | error | listo_caliente | listo_reinicio
signal progreso(recibido: int, total: int)

const DIR := "user://actualizador/capas/"
const ARCHIVO := "user://actualizador/capas.json"

var manifiesto := {}
var plan: Array = []            # [{tipo: "acumulado"|"capa", ...}]
var tam_plan := 0
var _http: HTTPRequest
var _modo := ""
var _i := 0
var _descargando := false
var _nuevas: Array = []         # capas instaladas en esta sesión (aún sin cargar)

# ---------------------------------------------------------------- arranque
static func _leer_estado() -> Dictionary:
	if not FileAccess.file_exists(ARCHIVO):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(ARCHIVO))
	return d if d is Dictionary else {}

static func _guardar_estado(e: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(ARCHIVO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(e, " "))

## Lo llama Datos._init, antes de que se carguen los demás scripts y datos del juego.
## Se llama desde Datos._init(): en ese momento los autoloads aún no están en el árbol, así que el estado del
## Actualizador se lee de su archivo. Devuelve lo que hay que avisar al Actualizador (Datos lo pasa en _enter_tree).
static func cargar_al_arrancar() -> Dictionary:
	var e := _leer_estado()
	var est = JSON.parse_string(FileAccess.get_file_as_string("user://actualizador/estado.json")) if FileAccess.file_exists("user://actualizador/estado.json") else null
	var base_activa := str(est.get("activo_version", "")) if est is Dictionary else ""
	if base_activa != "":
		# la versión real del parche base es la de su data/version.json (el actualizador viejo lo guardaba con la del manifiesto)
		var real := version_del_juego()
		if real != "":
			base_activa = real
	var apk := str(load("res://scripts/core/actualizador.gd").VERSION_APK)
	if e.is_empty():
		return {"base": base_activa, "cargadas": 0, "ultima": "", "aviso": ""} if base_activa != "" else {}
	if base_activa == "" or str(e.get("base", "")) != base_activa or str(e.get("base_apk", "")) != apk:
		# se instaló otro parche acumulado (o volviste a la APK): las capas de antes ya no valen
		_borrar_capas()
		return {}
	var aviso := ""
	var lista: Array = e.get("lista", [])
	if bool(e.get("pendiente", false)) and int(e.get("intentos", 0)) >= 2 and not lista.is_empty():
		var mala: Dictionary = lista.pop_back()
		aviso = "La versión %s no arrancó bien: se volvió a la anterior." % str(mala.get("version", "?"))
		DirAccess.remove_absolute(DIR + str(mala.get("archivo", "")))
		e["lista"] = lista
		e["pendiente"] = false
		e["intentos"] = 0
	var cargadas := 0
	var ultima := ""
	for c in lista:
		var ruta: String = DIR + str(c.archivo)
		if not FileAccess.file_exists(ruta) or not ProjectSettings.load_resource_pack(ruta, true):
			break
		cargadas += 1
		ultima = str(c.version)
	if bool(e.get("pendiente", false)):
		e["intentos"] = int(e.get("intentos", 0)) + 1
	_guardar_estado(e)
	print("Capas: base %s, %d cargadas, versión %s" % [base_activa, cargadas, ultima if ultima != "" else base_activa])
	return {"base": base_activa, "cargadas": cargadas, "ultima": ultima, "aviso": aviso}

## Datos._enter_tree(): el Actualizador ya está en el árbol
static func informar(act: Node, r: Dictionary) -> void:
	if act == null or r.is_empty() or str(act.estado_guardado.get("activo", "")) == "":
		return
	if str(act.estado_guardado.get("activo_version", "")) != str(r.base):
		# corrige la etiqueta del parche base (p. ej. instalado por el actualizador viejo con la versión de la última capa)
		act.estado_guardado["activo_version"] = str(r.base)
		act._guardar()
		if int(r.cargadas) == 0:
			act.version_actual = str(r.base)
	if str(r.aviso) != "":
		act.aviso_arranque = str(r.aviso)
	if int(r.cargadas) > 0:
		act.version_actual = str(r.ultima)
		act.parche_cargado = (str(act.parche_cargado) if str(act.parche_cargado) != "" else "APK") + " + %d capa%s" % [int(r.cargadas), "" if int(r.cargadas) == 1 else "s"]

static func version_del_juego() -> String:
	var v = JSON.parse_string(FileAccess.get_file_as_string("res://data/version.json")) if FileAccess.file_exists("res://data/version.json") else null
	return str(v.get("version", "")) if v is Dictionary else ""

static func _borrar_capas() -> void:
	var d := DirAccess.open(DIR)
	if d:
		for f in d.get_files():
			d.remove(f)
	if FileAccess.file_exists(ARCHIVO):
		DirAccess.remove_absolute(ARCHIVO)

func confirmar_arranque() -> void:
	var e := _leer_estado()
	if bool(e.get("pendiente", false)):
		e["pendiente"] = false
		e["intentos"] = 0
		_guardar_estado(e)

# ---------------------------------------------------------------- búsqueda
func _ready() -> void:
	_http = HTTPRequest.new()
	_http.use_threads = true
	_http.timeout = 60.0
	add_child(_http)
	_http.request_completed.connect(_al_completar)
	DirAccess.make_dir_recursive_absolute(DIR)

func _process(_d: float) -> void:
	if _descargando:
		progreso.emit(_http.get_downloaded_bytes(), _http.get_body_size())

func ocupado() -> bool:
	return _descargando or _modo != ""

func buscar() -> void:
	if _descargando:
		return
	_http.cancel_request()
	_modo = "manifiesto"
	estado.emit("Buscando actualización...")
	var err := _http.request(Actualizador.URL_MANIFIESTO + "?t=%d" % Time.get_unix_time_from_system())
	if err != OK:
		_modo = ""
		_error("No se pudo conectar (%d)" % err)

## Decide qué descargar (público para pruebas)
func evaluar(m: Dictionary) -> String:
	manifiesto = m
	plan = []
	tam_plan = 0
	var act = Actualizador
	if str(m.get("nativo", "")) != act.huella_nativa() or str(m.get("base_apk", "")) != act.VERSION_APK:
		if Actualizador.comparar(str(m.get("version", "0")), act.VERSION_APK) > 0:
			return "apk"
	if Actualizador.comparar(str(m.get("version", "0")), str(act.version_actual)) <= 0:
		return "al_dia"
	var capas: Array = m.get("capas", [])
	var base := str(m.get("capas_base", m.get("version", "")))
	var mi_base := str(act.estado_guardado.get("activo_version", ""))
	if base != mi_base:
		# falta el parche acumulado de base: va primero y luego todas sus capas
		if m.get("parche", null) == null:
			return "apk"
		plan.append({"tipo": "acumulado"})
		tam_plan += int(m.parche.get("tam", 0))
		for c in capas:
			plan.append({"tipo": "capa", "c": c})
			tam_plan += int(c.get("tam", 0))
	else:
		for c in capas:
			if Actualizador.comparar(str(c.version), str(act.version_actual)) > 0:
				plan.append({"tipo": "capa", "c": c})
				tam_plan += int(c.get("tam", 0))
	if plan.is_empty():
		return "al_dia"
	return "disponible"

func descargar() -> void:
	if _descargando or plan.is_empty():
		return
	_i = 0
	_nuevas = []
	_siguiente()

func _siguiente() -> void:
	if _i >= plan.size():
		_terminar()
		return
	var paso: Dictionary = plan[_i]
	_descargando = true
	_http.download_file = DIR + "descarga.tmp"
	if paso.tipo == "acumulado":
		_modo = "acumulado"
		estado.emit("Descargando la base %s (%s)..." % [manifiesto.get("capas_base", "?"), Actualizador.tam_texto(int(manifiesto.parche.get("tam", 0)))])
		_http.request(str(manifiesto.parche.url))
	else:
		_modo = "capa"
		var c: Dictionary = paso.c
		estado.emit("Descargando %s (%s)... [%d/%d]" % [c.version, Actualizador.tam_texto(int(c.get("tam", 0))), _i + 1, plan.size()])
		_http.request(str(c.url))

func _al_completar(res: int, codigo: int, _h: PackedStringArray, cuerpo: PackedByteArray) -> void:
	if _modo == "manifiesto":
		_modo = ""
		if res != HTTPRequest.RESULT_SUCCESS or codigo != 200:
			_error("Sin conexión o sin manifiesto (código %d)" % codigo)
			return
		var m = JSON.parse_string(cuerpo.get_string_from_utf8())
		if not m is Dictionary:
			_error("Manifiesto inválido")
			return
		var tipo := evaluar(m)
		match tipo:
			"al_dia": estado.emit("Ya tienes la última versión (%s)." % Actualizador.version_actual)
			"apk": estado.emit("La versión %s necesita descargar el juego completo." % m.get("version", "?"))
			"disponible": estado.emit("Disponible la versión %s: %s para descargar." % [m.version, Actualizador.tam_texto(tam_plan)])
		resultado.emit(tipo)
		return
	_descargando = false
	_http.download_file = ""
	var tmp := DIR + "descarga.tmp"
	if res != HTTPRequest.RESULT_SUCCESS or codigo != 200:
		_modo = ""
		_error("La descarga falló (código %d)" % codigo)
		return
	if _modo == "acumulado":
		# lo instala el actualizador de la APK (verifica el SHA y lo deja como base); las capas viejas se borran
		var mb: Dictionary = manifiesto.duplicate()
		mb["version"] = str(manifiesto.get("capas_base", manifiesto.version))   # el parche base se guarda con SU versión
		if not Actualizador.instalar(tmp, mb):
			_modo = ""
			return
		_borrar_capas()
		_guardar_estado({"base": str(manifiesto.get("capas_base", manifiesto.version)), "base_apk": Actualizador.VERSION_APK, "lista": [], "acumulado_nuevo": true})
	else:
		var c: Dictionary = plan[_i].c
		if FileAccess.get_sha256(tmp) != str(c.get("sha256", "")):
			DirAccess.remove_absolute(tmp)
			_modo = ""
			_error("La capa %s llegó dañada (SHA distinto). No se instaló nada." % c.version)
			return
		var nombre := "capa-%s.pck" % c.version
		DirAccess.rename_absolute(tmp, DIR + nombre)
		var e := _leer_estado()
		if e.is_empty():
			e = {"base": str(Actualizador.estado_guardado.get("activo_version", "")), "base_apk": Actualizador.VERSION_APK, "lista": []}
		var lista: Array = e.get("lista", [])
		lista = lista.filter(func(x): return str(x.version) != str(c.version))
		lista.append({"version": str(c.version), "archivo": nombre, "solo_datos": bool(c.get("solo_datos", false))})
		e["lista"] = lista
		e["pendiente"] = true
		e["intentos"] = 0
		_guardar_estado(e)
		_nuevas.append(c)
	_i += 1
	_siguiente()

func _terminar() -> void:
	_modo = ""
	var hubo_base := plan.any(func(p): return p.tipo == "acumulado")
	var solo_datos := not hubo_base and _nuevas.all(func(c): return bool(c.get("solo_datos", false)))
	if solo_datos:
		estado.emit("Aplicando la versión %s..." % manifiesto.get("version", "?"))
		aplicar_en_caliente.call_deferred()
		resultado.emit("listo_caliente")
	else:
		estado.emit("Versión %s descargada (%s). Hay que reiniciar el juego para aplicarla." % [manifiesto.get("version", "?"), Actualizador.tam_texto(tam_plan)])
		resultado.emit("listo_reinicio")

## Capas que solo traen datos, texturas y sonidos: se cargan ahora mismo y se vuelve al menú, sin reiniciar.
func aplicar_en_caliente() -> void:
	Datos.guardar_progreso()
	var arbol := get_tree()
	var vacia := Node.new()
	arbol.root.add_child(vacia)
	if arbol.current_scene:
		arbol.current_scene.queue_free()
	arbol.current_scene = vacia
	await arbol.process_frame
	await arbol.process_frame
	for c in _nuevas:
		ProjectSettings.load_resource_pack(DIR + "capa-%s.pck" % c.version, true)
		for ruta in c.get("archivos", []):
			if not str(ruta).ends_with(".json") and ResourceLoader.has_cached(str(ruta)):
				ResourceLoader.load(str(ruta), "", ResourceLoader.CACHE_MODE_REPLACE)
	Datos.recargar_datos()
	Actualizador.version_actual = str(manifiesto.get("version", Actualizador.version_actual))
	confirmar_arranque()
	_nuevas = []
	# (la escena vacía es la actual: change_scene la libera; liberarla aquí también hacía que el juego se cerrara)
	arbol.change_scene_to_file("res://escenas/menu.tscn")

## Reiniciar: en PC se cierra y se vuelve a abrir solo; en Android se cierra (vuelves a abrirlo tú).
func reiniciar() -> void:
	Datos.guardar_progreso()
	if not Actualizador.es_android():
		OS.set_restart_on_exit(true, OS.get_cmdline_args())
	get_tree().quit()

func _error(t: String) -> void:
	estado.emit(t)
	resultado.emit("error")
