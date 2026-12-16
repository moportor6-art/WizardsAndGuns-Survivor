extends Node
## Efectos y música originales (assets/audio). Limita las voces para no saturar el móvil.

var _voces: Array[AudioStreamPlayer] = []
var _musica: AudioStreamPlayer
var _ambiente: AudioStreamPlayer
var _cache: Dictionary = {}
var _ultimo: Dictionary = {}
var volumen_efectos := 0.0
var volumen_musica := 0.0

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

func ajustar_musica() -> void:
	if _musica:
		_musica.volume_db = volumen_musica
	if _ambiente:
		_ambiente.volume_db = volumen_musica - 6.0

func parar_musica() -> void:
	_musica.stop()
	if _ambiente:
		_ambiente.stop()
