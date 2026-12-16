extends Node
## Actualizador por parches (.pck acumulados desde la última APK).
## Es el PRIMER autoload: en _init carga el parche activo antes de que se carguen los demás scripts,
## así los parches pueden cambiar scripts, escenas, datos y recursos.
## Un parche nunca cambia este archivo ni el motor: eso requiere una APK nueva (ver "nativo").
## Mismo actualizador que MagicCraft Survivors (Animon → Ragnarok → MagicCraft), activo desde la primera versión.

signal estado(texto: String)
signal resultado(tipo: String)  # al_dia | disponible | apk | error | listo
signal progreso(recibido: int, total: int)

const PROTOCOLO := 1
const VERSION_APK := "0.1"
const REPO_RAW := "https://raw.githubusercontent.com/moportor6-art/WizardsAndGuns-Survivor/builds/"
const URL_MANIFIESTO := REPO_RAW + "actualizador/manifiesto.json"
const DIR := "user://actualizador/"
const ARCHIVO_ESTADO := DIR + "estado.json"

var estado_guardado := {}
var version_actual := VERSION_APK
var parche_cargado := ""
var aviso_arranque := ""
var manifiesto := {}
var _http: HTTPRequest
var _modo := ""
var _descargando := false

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	estado_guardado = _leer()
	var activo: String = estado_guardado.get("activo", "")
	# Vuelta atrás: el parche se activó pero el juego nunca confirmó un arranque correcto
	if activo != "" and estado_guardado.get("pendiente", false) and int(estado_guardado.get("intentos", 0)) >= 2:
		aviso_arranque = "La versión %s no arrancó bien: se volvió a la anterior." % estado_guardado.get("activo_version", "?")
		estado_guardado["saltar"] = estado_guardado.get("activo_version", "")
		estado_guardado["activo"] = estado_guardado.get("previo", "")
		estado_guardado["activo_version"] = estado_guardado.get("previo_version", "")
		estado_guardado["previo"] = ""
		estado_guardado["pendiente"] = false
		estado_guardado["intentos"] = 0
		activo = estado_guardado["activo"]
	# Un parche hecho para otra APK (o el jugador instaló una APK nueva) no se usa
	if activo != "" and (estado_guardado.get("base_apk", "") != VERSION_APK or estado_guardado.get("nativo", "") != huella_nativa()):
		estado_guardado["activo"] = ""
		activo = ""
	if activo != "" and FileAccess.file_exists(DIR + activo):
		if ProjectSettings.load_resource_pack(DIR + activo, true):
			parche_cargado = activo
			if estado_guardado.get("pendiente", false):
				estado_guardado["intentos"] = int(estado_guardado.get("intentos", 0)) + 1
	_guardar()
	version_actual = _leer_version()
	print("Actualizador: base %s, versión %s, parche %s" % [VERSION_APK, version_actual, parche_cargado if parche_cargado != "" else "ninguno"])

func _ready() -> void:
	_http = HTTPRequest.new()
	_http.use_threads = true
	_http.timeout = 60.0
	add_child(_http)
	_http.request_completed.connect(_al_completar)

func _process(_d: float) -> void:
	if _descargando:
		progreso.emit(_http.get_downloaded_bytes(), _http.get_body_size())

## Lo llama el menú principal cuando el juego arrancó bien
func confirmar_arranque() -> void:
	if estado_guardado.get("pendiente", false):
		estado_guardado["pendiente"] = false
		estado_guardado["intentos"] = 0
		_guardar()

func huella_nativa() -> String:
	return "%s|p%d" % [Engine.get_version_info()["string"], PROTOCOLO]

func es_android() -> bool:
	return OS.get_name() == "Android"

# ---------------------------------------------------------------- búsqueda
func buscar() -> void:
	if _descargando:
		return
	_modo = "manifiesto"
	estado.emit("Buscando actualización...")
	var err := _http.request(URL_MANIFIESTO + "?t=%d" % Time.get_unix_time_from_system())
	if err != OK:
		_error("No se pudo conectar (%d)" % err)

## Decide qué hacer con un manifiesto (público para pruebas)
func evaluar(m: Dictionary) -> String:
	manifiesto = m
	if str(m.get("nativo", "")) != huella_nativa() or str(m.get("base_apk", "")) != VERSION_APK:
		if comparar(str(m.get("version", "0")), VERSION_APK) > 0:
			return "apk"
	var v := str(m.get("version", "0"))
	if comparar(v, version_actual) <= 0:
		return "al_dia"
	if m.get("parche", null) == null:
		return "apk"
	return "disponible"

## -1, 0, 1 comparando "0.3.10" con "0.3.9"
static func comparar(a: String, b: String) -> int:
	var pa := a.split(".")
	var pb := b.split(".")
	for i in max(pa.size(), pb.size()):
		var x := int(pa[i]) if i < pa.size() else 0
		var y := int(pb[i]) if i < pb.size() else 0
		if x != y:
			return 1 if x > y else -1
	return 0

func descargar() -> void:
	if _descargando or manifiesto.get("parche", null) == null:
		return
	var p: Dictionary = manifiesto["parche"]
	_modo = "parche"
	_descargando = true
	_http.download_file = DIR + "descarga.tmp"
	estado.emit("Descargando %s (%s)..." % [manifiesto["version"], tam_texto(int(p.get("tam", 0)))])
	var err := _http.request(str(p["url"]))
	if err != OK:
		_descargando = false
		_error("No se pudo iniciar la descarga (%d)" % err)

func url_completa() -> String:
	var clave := "apk" if es_android() else "windows"
	var d = manifiesto.get(clave, {})
	return str(d.get("url", REPO_RAW)) if d is Dictionary else REPO_RAW

func abrir_descarga_completa() -> void:
	OS.shell_open(url_completa())

func _al_completar(res: int, codigo: int, _h: PackedStringArray, cuerpo: PackedByteArray) -> void:
	if _modo == "manifiesto":
		if res != HTTPRequest.RESULT_SUCCESS or codigo != 200:
			_error("Sin conexión o sin manifiesto (código %d)" % codigo)
			return
		var m = JSON.parse_string(cuerpo.get_string_from_utf8())
		if not m is Dictionary:
			_error("Manifiesto inválido")
			return
		var tipo := evaluar(m)
		match tipo:
			"al_dia": estado.emit("Ya tienes la última versión (%s)." % version_actual)
			"apk": estado.emit("La versión %s necesita descargar el juego completo." % m.get("version", "?"))
			"disponible": estado.emit("Disponible la versión %s (%s)." % [m["version"], tam_texto(int(m["parche"].get("tam", 0)))])
		resultado.emit(tipo)
	elif _modo == "parche":
		_descargando = false
		_http.download_file = ""
		if res != HTTPRequest.RESULT_SUCCESS or codigo != 200:
			_error("La descarga falló (código %d)" % codigo)
			return
		instalar(DIR + "descarga.tmp", manifiesto)

## Verifica e instala un parche descargado (público para pruebas)
func instalar(tmp: String, m: Dictionary) -> bool:
	var p: Dictionary = m["parche"]
	var sha := FileAccess.get_sha256(tmp)
	if sha != str(p.get("sha256", "")):
		DirAccess.remove_absolute(tmp)
		_error("El archivo descargado está dañado (SHA distinto). No se instaló nada.")
		return false
	var nombre := "parche-%s.pck" % m["version"]
	DirAccess.rename_absolute(tmp, DIR + nombre)
	var anterior: String = estado_guardado.get("activo", "")
	if anterior != "" and anterior != nombre:
		estado_guardado["previo"] = anterior
		estado_guardado["previo_version"] = estado_guardado.get("activo_version", "")
	estado_guardado["activo"] = nombre
	estado_guardado["activo_version"] = str(m["version"])
	estado_guardado["base_apk"] = VERSION_APK
	estado_guardado["nativo"] = huella_nativa()
	estado_guardado["pendiente"] = true
	estado_guardado["intentos"] = 0
	_guardar()
	_limpiar_viejos([nombre, estado_guardado.get("previo", "")])
	estado.emit("Versión %s instalada. Reinicia el juego para aplicarla." % m["version"])
	resultado.emit("listo")
	return true

func volver_a_apk() -> void:
	estado_guardado["activo"] = ""
	estado_guardado["activo_version"] = ""
	estado_guardado["pendiente"] = false
	_guardar()
	estado.emit("Se usará el contenido de la APK (%s) al reiniciar." % VERSION_APK)

func reiniciar() -> void:
	if not es_android():
		OS.set_restart_on_exit(true, OS.get_cmdline_args())
	get_tree().quit()

func _limpiar_viejos(conservar: Array) -> void:
	var d := DirAccess.open(DIR)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".pck") and not conservar.has(f):
			d.remove(f)

func _error(t: String) -> void:
	estado.emit(t)
	resultado.emit("error")

static func tam_texto(b: int) -> String:
	if b >= 1048576:
		return "%.1f MB" % (b / 1048576.0)
	return "%d KB" % max(1, b / 1024)

func _leer() -> Dictionary:
	if not FileAccess.file_exists(ARCHIVO_ESTADO):
		return {}
	var f := FileAccess.open(ARCHIVO_ESTADO, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}

func _guardar() -> void:
	var f := FileAccess.open(ARCHIVO_ESTADO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(estado_guardado, " "))

func _leer_version() -> String:
	var f := FileAccess.open("res://data/version.json", FileAccess.READ)
	if f == null:
		return VERSION_APK
	var d = JSON.parse_string(f.get_as_text())
	return str(d.get("version", VERSION_APK)) if d is Dictionary else VERSION_APK
