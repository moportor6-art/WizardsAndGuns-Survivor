extends Node2D
## Enemigo del Imperium con su vida y daño del original, estados de las balas (fuego, frío, veneno...) y su IA de survivor.

const Animado := preload("res://scripts/juego/animado.gd")

var partida: Node2D
var id := ""
var d: Dictionary = {}
var spr: Animado
var vida := 100.0
var vida_max := 100.0
var radio := 18.0
var velocidad := 80.0
var dano := 50.0
var jefe := false
var elite := false
var vivo := true
var muriendo := 0.0

# estados (segundos restantes)
var quema := 0.0
var quema_dps := 0.0
var veneno := 0          # pilas
var veneno_t := 0.0
var frio := 0.0          # 0..frio_max (ralentiza)
var congelado := 0.0
var estasis := 0.0
var miedo := 0.0
var aturdido := 0.0
var calma := 0.0
var encantado := 0.0
var aceite := 0.0
var mojado := 0.0
var empuje := Vector2.ZERO
var golpe_flash := 0.0
# 0.4: reacciones y marcas de las pólvoras
var dano_hielo := 0.0          # daño recibido estando congelado (a 100 se rompe el bloque)
var frio_t := 0.0              # segundos hasta que el frío empieza a irse
var marcas: Dictionary = {}    # miedo_amp, aceite_lento, fuego_propaga...
var encanto_dano := 1.0
var _propaga_t := 0.0

# IA
var ia := "cuerpo"
var _cd := 0.0
var _toque := 0.0
var _estado := ""        # "" | aviso | carga | rafaga
var _estado_t := 0.0
var _dir_carga := Vector2.ZERO
var _rafaga := 0
var _fase := 1
var _invoca := 0.0
var _alt := 0

func _init() -> void:
	spr = Animado.new()
	add_child(spr)

## 0.2: los enemigos se reciclan (pool): aquí se deja todo como recién creado
func _reiniciar() -> void:
	vivo = true
	muriendo = 0.0
	quema = 0.0; quema_dps = 0.0; veneno = 0; veneno_t = 0.0; frio = 0.0
	congelado = 0.0; estasis = 0.0; miedo = 0.0; aturdido = 0.0; calma = 0.0; encantado = 0.0
	aceite = 0.0; mojado = 0.0; empuje = Vector2.ZERO; golpe_flash = 0.0
	dano_hielo = 0.0; frio_t = 0.0; marcas = {}; encanto_dano = 1.0; _propaga_t = 0.0
	_toque = 0.0; _estado = ""; _estado_t = 0.0; _dir_carga = Vector2.ZERO; _rafaga = 0; _fase = 1; _alt = 0
	quitado = false
	modulate = Color.WHITE
	z_index = 0
	visible = true
	spr.modulate = Color.WHITE
	spr.self_modulate = Color.WHITE
	spr.sprite_id = ""
	spr.anim = ""

var quitado := false

func iniciar(p: Node2D, tipo: String, datos: Dictionary, minuto: float) -> void:
	_reiniciar()
	partida = p
	id = tipo
	d = datos
	ia = str(d.get("ia", "cuerpo"))
	jefe = d.has("minuto") and not bool(d.get("elite", false))
	elite = bool(d.get("elite", false))
	var mult := float(Datos.b("survivor", "vida_jefes", 1.0)) if (jefe or elite) else float(Datos.b("survivor", "vida_enemigos", 0.42))
	mult *= 1.0 + float(Datos.b("survivor", "vida_por_minuto", 0.045)) * minuto * (0.4 if jefe else 1.0)
	vida_max = float(d.get("vida", 100)) * mult * float(d.get("mult_vida", 1.0))
	vida = vida_max
	radio = float(d.get("radio", 18))
	velocidad = float(d.get("velocidad", 80))
	dano = float(d.get("dano_ataque", 50)) * float(Datos.b("survivor", "dano_enemigos", 0.55))
	spr.scale = Vector2.ONE * float(d.get("escala", 1.0))
	if d.has("tinte"):
		spr.modulate = Color(str(d.tinte)).lightened(0.35)
	spr.poner(str(d.sprite), "mover" if velocidad > 0 else "idle", true)
	if not spr.tiene("mover"):
		spr.poner(str(d.sprite), "idle", true)
	_cd = randf_range(0.5, float(d.get("cada", 3.0)))
	_invoca = 12.0

func frenado() -> bool:
	return congelado > 0 or estasis > 0 or aturdido > 0

## Lo llama la partida cada cuadro (sin _process por nodo para ahorrar en el móvil)
func paso(dt: float) -> void:
	if not vivo:
		muriendo -= dt
		spr.avanzar(dt)
		modulate.a = clampf(muriendo / 0.6, 0.0, 1.0) if muriendo < 0.6 else 1.0
		if muriendo <= 0:
			partida.quitar_enemigo(self)
		return
	_estados(dt)
	if not vivo:
		return
	golpe_flash = maxf(0.0, golpe_flash - dt)
	spr.self_modulate = Color(1, 0.55, 0.55) if golpe_flash > 0 else (Color(0.7, 0.9, 1.3) if congelado > 0 else (Color(1.2, 0.75, 1.15) if encantado > 0 else (Color(0.75, 0.68, 0.55) if aceite > 0 else Color.WHITE)))
	if frenado():
		position += empuje * dt
		empuje = empuje.move_toward(Vector2.ZERO, 900 * dt)
		return
	var lento := 1.0 - frio
	if miedo > 0 and marcas.get("miedo_lento", false):
		lento *= 0.6
	if aceite > 0 and marcas.get("aceite_lento", false):
		lento *= 0.7
	spr.avanzar(dt * lento)
	var objetivo: Vector2 = partida.jugador.position
	if encantado > 0:
		var otro = partida.enemigo_cercano(position, 500, self)
		objetivo = otro.position if otro else partida.jugador.position + Vector2(60, 0).rotated(_alt)
	var hacia := objetivo - position
	var dist := hacia.length()
	var dir := hacia / maxf(dist, 0.001)
	if miedo > 0:
		dir = -dir
	match ia:
		"cuerpo": _ia_cuerpo(dt, dir, dist, lento)
		"tirador", "lanzador": _ia_tirador(dt, dir, dist, lento)
		"torreta": _ia_torreta(dt, dir, dist)
		"embestida": _ia_embestida(dt, dir, dist, lento)
		"golpe": _ia_golpe(dt, dir, dist, lento)
		"jefe_aojato": _ia_jefe_aojato(dt, dir, dist, lento)
		"jefe_bill": _ia_jefe_bill(dt, dir, dist, lento)
		"jefe_mecantadora": _ia_mecantadora(dt, dir, dist, lento)
	position += empuje * dt
	empuje = empuje.move_toward(Vector2.ZERO, 900 * dt)
	if _estado == "" and absf(dir.x) > 0.15:
		spr.mirar(dir.x > 0)
	# daño por contacto (al jugador, o a otros enemigos si está encantado)
	_toque -= dt
	if _toque <= 0 and calma <= 0:
		if encantado > 0:
			var e = partida.enemigo_cercano(position, radio + 30, self)
			if e:
				e.herir(maxf(dano * 2.0, 40.0) * encanto_dano, Vector2.ZERO, "encanto")
				_toque = 0.7
		elif dist < radio + partida.jugador.radio and miedo <= 0:
			partida.herir_jugador(dano * (1.0 if ia in ["cuerpo", "embestida", "jefe_aojato", "jefe_bill"] else 0.5), position, "toque_" + id)
			_toque = 0.8

func _mover(dir: Vector2, vel: float, dt: float) -> void:
	position += dir * vel * dt
	if spr.anim != "mover" and spr.tiene("mover") and _estado == "":
		spr.poner(spr.sprite_id, "mover")

func _ia_cuerpo(dt: float, dir: Vector2, _dist: float, lento: float) -> void:
	_mover(dir, velocidad * lento, dt)

func _ia_tirador(dt: float, dir: Vector2, dist: float, lento: float) -> void:
	var quiere := float(d.get("distancia", 240))
	if _estado == "aviso":
		_estado_t -= dt
		if _estado_t <= 0:
			_disparar(dir)
			_estado = ""
			spr.poner(spr.sprite_id, "mover" if spr.tiene("mover") else "idle")
		return
	if miedo > 0 or dist > quiere + 40:
		_mover(dir, velocidad * lento, dt)
	elif dist < quiere - 60:
		_mover(-dir, velocidad * 0.7 * lento, dt)
	else:
		_mover(dir.orthogonal() * (1 if _alt % 2 == 0 else -1), velocidad * 0.35 * lento, dt)
	_cd -= dt * lento
	if _cd <= 0 and dist < quiere + 200 and calma <= 0 and miedo <= 0 and encantado <= 0:
		_cd = float(d.get("cada", 3.0)) * randf_range(0.85, 1.15)
		_estado = "aviso"
		_estado_t = 0.45
		_alt += 1
		if spr.tiene("atacar"):
			spr.poner(spr.sprite_id, "atacar", true)

func _disparar(dir: Vector2) -> void:
	var n := int(d.get("rafaga", 1))
	var vel := float(d.get("bala_vel", 260))
	var dano_b := dano
	if ia == "lanzador":
		partida.bomba_enemiga(position + Vector2(0, -30), partida.jugador.position, dano_b * 1.2, 60.0)
		Sonido.efecto("grito_saqueador", -6)
		return
	for i in n:
		var ang := (i - (n - 1) / 2.0) * 0.16
		partida.disparo_enemigo(position + Vector2(0, -24), dir.rotated(ang), vel, dano_b, Color(1.0, 0.55, 0.3) if not elite else Color(0.7, 0.5, 1.0))
	if id.begins_with("mecaguardian"):
		Sonido.efecto("grito_mecaguardian", -8, 0.5)

func _ia_torreta(dt: float, dir: Vector2, dist: float) -> void:
	if _estado == "aviso":
		_estado_t -= dt
		if _estado_t <= 0:
			_disparar(dir)
			_estado = ""
			spr.poner(spr.sprite_id, "idle")
		return
	_cd -= dt
	if _cd <= 0 and dist < 560 and calma <= 0:
		_cd = float(d.get("cada", 2.6))
		_estado = "aviso"
		_estado_t = 0.5
		spr.poner(spr.sprite_id, "atacar", true)
		Sonido.efecto("torreta", -10, 0.4)

func _ia_embestida(dt: float, dir: Vector2, dist: float, lento: float) -> void:
	match _estado:
		"aviso":
			_estado_t -= dt
			if _estado_t <= 0:
				_estado = "carga"
				_estado_t = 0.75
				Sonido.efecto("embestida", -4, 0.3)
		"carga":
			_estado_t -= dt
			position += _dir_carga * velocidad * 4.2 * lento * dt
			if _estado_t <= 0:
				_estado = ""
				spr.poner(spr.sprite_id, "mover")
		_:
			_mover(dir, velocidad * lento, dt)
			_cd -= dt
			if _cd <= 0 and dist < 420 and calma <= 0 and miedo <= 0:
				_cd = float(d.get("cada", 4.0))
				_estado = "aviso"
				_estado_t = 0.6
				_dir_carga = dir
				spr.mirar(dir.x > 0)
				if spr.tiene("atacar"):
					spr.poner(spr.sprite_id, "atacar", true)
				Sonido.efecto("cabra", -6, 0.5)

func _ia_golpe(dt: float, dir: Vector2, dist: float, lento: float) -> void:
	var area := float(d.get("area", 110))
	if _estado == "aviso":
		_estado_t -= dt
		if _estado_t <= 0:
			_estado = ""
			partida.onda(position, area, dano * 2.5, Color(1.0, 0.6, 0.3))
			spr.poner(spr.sprite_id, "mover")
		return
	_mover(dir, velocidad * lento, dt)
	_cd -= dt
	if _cd <= 0 and dist < area * 0.9 and calma <= 0:
		_cd = float(d.get("cada", 4.5))
		_estado = "aviso"
		_estado_t = 0.8
		partida.aviso_area(position, area, 0.8)
		if spr.tiene("atacar"):
			spr.poner(spr.sprite_id, "atacar", true)

func _ia_jefe_aojato(dt: float, dir: Vector2, dist: float, lento: float) -> void:
	_ia_embestida(dt, dir, dist, lento)
	_invoca -= dt
	if _invoca <= 0:
		_invoca = 14.0
		for i in 4:
			partida.aparecer("aojato", position + Vector2(90, 0).rotated(TAU * i / 4.0))

func _ia_jefe_bill(dt: float, dir: Vector2, dist: float, lento: float) -> void:
	if _estado == "carga" and _estado_t <= dt and _rafaga > 0:
		_rafaga -= 1
		_estado = "aviso"
		_estado_t = 0.35
		_dir_carga = (partida.jugador.position - position).normalized()
		spr.mirar(_dir_carga.x > 0)
		return
	var antes := _estado
	_ia_embestida(dt, dir, dist, lento)
	if antes == "" and _estado == "aviso":
		_rafaga = 2 if vida > vida_max * 0.5 else 3
	_invoca -= dt
	if _invoca <= 0:
		_invoca = 10.0
		partida.bomba_enemiga(position + Vector2(0, -50), partida.jugador.position, dano * 0.8, 70.0)
		for i in 3:
			partida.aparecer("cria_cabricornio", position + Vector2(70, 0).rotated(randf() * TAU))

func _ia_mecantadora(dt: float, dir: Vector2, dist: float, lento: float) -> void:
	_fase = 1 if vida > vida_max * 0.66 else (2 if vida > vida_max * 0.33 else 3)
	var rapidez := 1.0 + 0.2 * (_fase - 1)
	match _estado:
		"aviso":
			_estado_t -= dt
			if _estado_t <= 0:
				# escopeta Wallace: abanico de perdigones (2 disparos y recarga)
				var n := 5 + _fase
				for i in n:
					partida.disparo_enemigo(position + Vector2(0, -60), dir.rotated((i - (n - 1) / 2.0) * 0.13), 340.0, dano, Color(1.0, 0.8, 0.35))
				Sonido.efecto("escopeta_isa", -2, 0.1)
				_rafaga -= 1
				if _rafaga > 0:
					_estado_t = 0.55
				else:
					_estado = ""
					Sonido.efecto("isa_recarga", -6, 0.3)
					spr.poner(spr.sprite_id, "mover")
		"carga":
			_estado_t -= dt
			position += _dir_carga * velocidad * 4.0 * dt
			if _estado_t <= 0:
				_estado = ""
				spr.poner(spr.sprite_id, "mover")
		_:
			if dist > 200:
				_mover(dir, velocidad * lento * rapidez, dt)
			else:
				_mover(dir.orthogonal(), velocidad * 0.5 * lento, dt)
			_cd -= dt * rapidez
			if _cd <= 0 and calma <= 0:
				_alt += 1
				_cd = 2.6
				if _alt % 3 == 0 and dist < 500:
					_estado = "carga"
					_estado_t = 0.7
					_dir_carga = dir
					spr.mirar(dir.x > 0)
					Sonido.efecto("isa_pisada", -3, 0.2)
					partida.aviso_linea(position, dir, 560.0, 0.35)
				else:
					_estado = "aviso"
					_estado_t = 0.5
					_rafaga = 2
					spr.mirar(dir.x > 0)
					spr.poner(spr.sprite_id, "atacar", true)
	_invoca -= dt
	if _invoca <= 0:
		_invoca = 16.0 - 3.0 * _fase
		for i in 2 + _fase:
			partida.aparecer("mecana", position + Vector2(110, 0).rotated(TAU * i / (2.0 + _fase)))
		if _fase >= 2:
			partida.aparecer("torreta", partida.jugador.position + Vector2(260, 0).rotated(randf() * TAU))

# ---------------------------------------------------------------- estados y daño
func _estados(dt: float) -> void:
	for k in ["congelado", "estasis", "miedo", "aturdido", "calma", "encantado", "aceite", "mojado"]:
		var x: float = get(k)
		if x > 0:
			set(k, maxf(0.0, x - dt))
	frio_t -= dt
	if frio_t <= 0:
		frio = maxf(0.0, frio - dt * 0.12)
	if quema > 0:
		quema -= dt
		herir(quema_dps * dt, Vector2.ZERO, "quemadura", false)
	if veneno > 0:
		var amp := 1.25 if miedo > 0 and marcas.get("miedo_amp_veneno", false) else 1.0
		herir(veneno * float(Datos.b("efectos", "veneno_dps_pila", 4.0)) * partida.mult_elemento("veneno") * amp * dt, Vector2.ZERO, "veneno", false)
		if not (miedo > 0 and marcas.get("miedo_pausa_veneno", false)):
			veneno_t -= dt
		if veneno_t <= 0:
			veneno = maxi(0, veneno - 1)
			veneno_t = 1.0
	# 0.4: fuego que se propaga y aceite que gotea a los de alrededor (pólvoras)
	_propaga_t -= dt
	if _propaga_t <= 0 and ((quema > 0 and marcas.get("fuego_propaga", false)) or (aceite > 0 and marcas.get("aceite_gotea", false))):
		_propaga_t = 1.0
		for o in partida.vecinos(position, 80.0):
			if o == self or not o.vivo:
				continue
			if quema > 0 and marcas.get("fuego_propaga", false) and o.quema <= 0:
				partida.bal.prender(o, quema_dps * 0.6, 1, null)
			if aceite > 0 and marcas.get("aceite_gotea", false):
				o.aceite = maxf(o.aceite, 4.0)

func herir(cant: float, empujon: Vector2, fuente: String = "", mostrar: bool = true, critico: bool = false) -> void:
	if not vivo or cant <= 0 and empujon == Vector2.ZERO:
		return
	if cant > 0:
		vida -= cant
		golpe_flash = 0.08 if mostrar else golpe_flash
		partida.contar_dano(cant)
		if mostrar:
			partida.numero(position + Vector2(randf_range(-10, 10), -radio * 2.2), cant, fuente, critico)
	if empujon != Vector2.ZERO and not jefe:
		empuje += empujon
	if vida <= 0:
		morir()

func morir() -> void:
	if not vivo:
		return
	vivo = false
	muriendo = 0.9
	if spr.tiene("morir") and bool(Opciones.v.get("muertes", true)):
		spr.poner(spr.sprite_id, "morir")
		muriendo = minf(float(spr.hoja.frames) / float(spr.hoja.fps), 1.6) + 0.4
	z_index = -1
	partida.al_morir(self)
