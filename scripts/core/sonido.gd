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
# 0.23.2: capas de la música del original (como los parámetros de FMOD): versión de noche, tambores de combate y
# lamentos del Caos, sincronizadas con el tema que suena y fundidas según la partida (data/sonidos.json "capas")
var _capa_c: AudioStreamPlayer
var _capa_x: AudioStreamPlayer
var _base := ""
var es_noche := false
var _obj := Vector2.ZERO    # x combate, y caos (0..1)
var _vol := Vector2.ZERO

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
	_capa_c = AudioStreamPlayer.new()
	add_child(_capa_c)
	_capa_x = AudioStreamPlayer.new()
	add_child(_capa_x)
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
	if s == null or _base == nombre and _musica.playing:
		return
	_base = nombre
	var sn := _version(nombre)
	if sn is AudioStreamOggVorbis:
		(sn as AudioStreamOggVorbis).loop = true
	_musica.stream = sn
	_musica.volume_db = volumen_musica
	_musica.play()
	_arrancar_capas()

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
	var mm := str(tabla.get("musica_modo", {}).get(load("res://scripts/juego/jefes.gd").modo_activo(), ""))   # 1.0: el Oculus
	if mm != "" and _stream(mm) != null:
		musica(mm)
		return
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
	_base = str(_lista[_idx])
	var s := _version(_base)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = _lista.size() == 1
	_musica.stream = s
	_musica.volume_db = volumen_musica
	_musica.play()
	_arrancar_capas()

# ---------------------------------------------------------------- 0.23.2: capas y noche
func capa_de(base: String, k: String) -> String:
	return str(tabla.get("capas", {}).get(base, {}).get(k, ""))

## El tema o su versión de noche
func _version(base: String) -> AudioStream:
	if es_noche:
		var n := capa_de(base, "noche")
		if n != "" and _stream(n) != null:
			return _stream(n)
	return _stream(base)

func _arrancar_capas() -> void:
	for par in [[_capa_c, "combate"], [_capa_x, "caos"]]:
		var pl: AudioStreamPlayer = par[0]
		var k := capa_de(_base, str(par[1]))
		var s: AudioStream = _stream(k) if k != "" and bool(Opciones.v.get("capas_musica", true)) else null
		if s == null:
			pl.stop()
			pl.stream = null
			continue
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		pl.stream = s
		pl.volume_db = -80.0
		pl.play(fmod(_musica.get_playback_position(), maxf(s.get_length(), 1.0)))
	_vol = Vector2.ZERO

## Intensidad de las capas (0..1): combate (tambores) y caos (lamentos). La partida las pone cada poco.
func capas(combate: float, caos: float) -> void:
	_obj = Vector2(clampf(combate, 0, 1), clampf(caos, 0, 1))

## Noche: cambia el tema a su versión nocturna en el mismo punto
func noche(si: bool) -> void:
	if si == es_noche:
		return
	es_noche = si
	if _base == "" or not _musica.playing:
		return
	var s := _version(_base)
	if s == null or s == _musica.stream:
		return
	var pos := _musica.get_playback_position()
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = (_musica.stream as AudioStreamOggVorbis).loop if _musica.stream is AudioStreamOggVorbis else true
	_musica.stream = s
	_musica.play(fmod(pos, maxf(s.get_length(), 1.0)))

func _process(dt: float) -> void:
	if _capa_c == null or (_capa_c.stream == null and _capa_x.stream == null):
		return
	var v := float(Datos.b("audio", "fundido_seg", 1.5))
	_vol = _vol.move_toward(_obj, dt / maxf(v, 0.05))
	_capa_c.volume_db = linear_to_db(maxf(_vol.x, 0.0001)) + volumen_musica + float(Datos.b("audio", "capa_combate_db", -2))
	_capa_x.volume_db = linear_to_db(maxf(_vol.y, 0.0001)) + volumen_musica + float(Datos.b("audio", "capa_caos_db", -3))

func _siguiente() -> void:
	if _lista.is_empty():
		return
	_idx = (_idx + 1) % _lista.size()
	_tocar_lista()

func musica_jefe(region: String, jefe_id: String = "") -> void:
	var mf := str(tabla.get("musica_jefe_final", {}).get(jefe_id, ""))   # 1.0: el Dios exiliado
	if mf != "" and _stream(mf) != null:
		musica(mf)
		return
	musica(str(tabla.get("musica_jefe", {}).get(region, "jefe")))

func musica_titulo() -> void:
	es_noche = false   # 0.23.2
	_obj = Vector2.ZERO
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

## 1.0: fanfarria del original al vencer a un jefe (la del Man-o-War para el Heraldo)
func fanfarria(jefe_id: String) -> void:
	efecto(str(tabla.get("fanfarria_heraldo" if jefe_id in ["manowar", "heraldo"] else "fanfarria_jefe", "nivel")), 0.0, 1.0)

func musica_final(cual: String) -> void:
	musica(str(tabla.get("musica_final", {}).get(cual, "victoria")))

func musica_torre() -> void:
	var k := str(tabla.get("musica_torre", ""))
	if _stream(k) != null:
		musica(k)

func evento(k: String, db: float = -4.0) -> void:
	efecto(str(tabla.get("eventos", {}).get(k, "")), db, 0.2)

func ajustar_musica() -> void:
	if _musica:
		_musica.volume_db = volumen_musica
	if _ambiente:
		_ambiente.volume_db = volumen_musica - 6.0

func parar_musica() -> void:
	_musica.stop()
	_capa_c.stop()
	_capa_x.stop()
	_base = ""
	if _ambiente:
		_ambiente.stop()
