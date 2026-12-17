extends Node
## Efectos y música originales (assets/audio). Limita las voces para no saturar el móvil.

var _voces: Array[AudioStreamPlayer] = []
var _musica: AudioStreamPlayer
var _ambiente: AudioStreamPlayer
var _cache: Dictionary = {}
var _ultimo: Dictionary = {}
var volumen_efectos := 0.0
var volumen_musica := 0.0
var tabla: Dictionary = {}          # 0.10: data/sonidos.json (música por región y jefe, armas, voces de enemigos, eventos)
var _lista: Array = []              # 0.10: lista de temas de la región que se van alternando
var _idx := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var maxv := int(Datos.b("audio", "max_voces", 14))
	volumen_efectos = float(Datos.b("audio", "efectos_db", -6))
	volumen_musica = float(Datos.b("audio", "musica_db", -8))
	for i in maxv:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voces.append(p)
	_musica = AudioStreamPlayer.new()
	add_child(_musica)
	_ambiente = AudioStreamPlayer.new()
	add_child(_ambiente)
	tabla = Datos._json("res://data/sonidos.json")
	_musica.finished.connect(_siguiente)

func _stream(nombre: String) -> AudioStream:
	if _cache.has(nombre):
		return _cache[nombre]
	var ruta := "res://assets/audio/%s.ogg" % nombre
	var s: AudioStream = load(ruta) if ResourceLoader.exists(ruta) else null
	_cache[nombre] = s
	return s

func efecto(nombre: String, db: float = 0.0, intervalo_min: float = 0.045) -> void:
	if nombre == "":
		return
	var ahora := Time.get_ticks_msec() / 1000.0
	if ahora - float(_ultimo.get(nombre, -10.0)) < intervalo_min:
		return
	var s := _stream(nombre)
	if s == null:
		return
	_ultimo[nombre] = ahora
	for p in _voces:
		if not p.playing:
			p.stream = s
			p.volume_db = volumen_efectos + db
			p.pitch_scale = randf_range(0.94, 1.06)
			p.play()
			return

func musica(nombre: String) -> void:
	_lista = []
	var s := _stream(nombre)
	if s == null or _musica.stream == s and _musica.playing:
		return
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	_musica.stream = s
	_musica.volume_db = volumen_musica
	_musica.play()

## Sonido ambiente en bucle bajo la música. Vacío = sin ambiente.
func ambiente(nombre: String) -> void:
	if _ambiente == null:
		return
	var s := _stream(nombre) if nombre != "" else null
	if s == null:
		_ambiente.stop()
		return
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	if _ambiente.stream == s and _ambiente.playing:
		return
	_ambiente.stream = s
	_ambiente.volume_db = volumen_musica - 6.0
	_ambiente.play()

# ---------------------------------------------------------------- 0.10: audio original por región, arma y enemigo
## Música de la región: sus temas del original, uno tras otro (empieza por uno al azar)
func musica_region(region: String) -> void:
	var l: Array = tabla.get("musica_regiones", {}).get(region, [])
	l = l.filter(func(k): return _stream(str(k)) != null)
	if l.is_empty():
		musica("imperium")
		return
	if _lista == l and _musica.playing:
		return
	_lista = l
	_idx = randi() % l.size()
	_tocar_lista()

func _tocar_lista() -> void:
	var s := _stream(str(_lista[_idx]))
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = _lista.size() == 1
	_musica.stream = s
	_musica.volume_db = volumen_musica
	_musica.play()

func _siguiente() -> void:
	if _lista.is_empty():
		return
	_idx = (_idx + 1) % _lista.size()
	_tocar_lista()

func musica_jefe(region: String) -> void:
	musica(str(tabla.get("musica_jefe", {}).get(region, "jefe")))

func musica_titulo() -> void:
	var k := str(tabla.get("musica_titulo", "menu"))
	musica(k if _stream(k) != null else "menu")

func ambiente_region(region: String) -> void:
	ambiente(str(tabla.get("ambiente_regiones", {}).get(region, "")))

## Disparo del original según el tipo de arma (pistola, trabuco, carabina, varitralladora, mortero, ametralladora) y el elemento de la bala
func disparo(tipo_arma: String, sonido_familia: String, db: float = -10.0) -> void:
	var t := tipo_arma.split("-")[0]
	t = {"smg2h": "smg", "projectile": "pistol"}.get(t, t)
	var el := str(tabla.get("elemento_de_sonido", {}).get(sonido_familia, "base"))
	var k := str(tabla.get("armas", {}).get(t, {}).get(el, sonido_familia))
	efecto(k, db, 0.06)

func recarga(tipo_arma: String) -> void:
	var t := tipo_arma.split("-")[0]
	t = {"smg2h": "smg", "projectile": "pistol"}.get(t, t)
	efecto(str(tabla.get("recargas", {}).get(t, "recarga")), -10, 0.3)

## Voz de un enemigo del original: "alerta", "ataque" o "muerte" (vacío si no tiene)
func voz_de(id: String, tipo: String) -> String:
	return str(tabla.get("enemigos", {}).get(id, {}).get(tipo, ""))

func voz(id: String, tipo: String, db: float = -8.0, intervalo := 0.25) -> void:
	var k := voz_de(id, tipo)
	if k != "":
		efecto(k, db, intervalo)

func evento(k: String, db: float = -4.0) -> void:
	efecto(str(tabla.get("eventos", {}).get(k, "")), db, 0.2)

func ajustar_musica() -> void:
	if _musica:
		_musica.volume_db = volumen_musica
	if _ambiente:
		_ambiente.volume_db = volumen_musica - 6.0

func parar_musica() -> void:
	_musica.stop()
	if _ambiente:
		_ambiente.stop()
