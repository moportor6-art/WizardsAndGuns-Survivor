extends Node2D
## Enemigo con su vida y daño del original, estados de las balas (fuego, frío, veneno...) y su IA de survivor.
## 0.8: enemigos de las 4 regiones, del Caos y de los cultos; ataques con elemento; élites con los modificadores del original.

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
var evento = null           # 0.9: evento del mapa al que pertenece (recompensa, campamento, falla, emboscada)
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
var barro := 0.0          # 0.23: suelo invocado (losa de tierra): frena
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
var _ataque := ""             # 0.18: ataque en curso de un jefe original
var invulnerable_t := 0.0     # 0.18: cambio de fase de un jefe
const Jefes := preload("res://scripts/juego/jefes.gd")
# 0.8
var mods: Array = []           # modificadores de élite del original (fuerte, ígneo, mortero de fuego...)
var _mod_t := {}
var inmunidades: Array = []
var resiste := ""
var elemento := ""
var oculto := false
var robado := 0
var _huir_t := 0.0

func _init() -> void:
	spr = Animado.new()
	add_child(spr)

## 0.2: los enemigos se reciclan (pool): aquí se deja todo como recién creado
func _reiniciar() -> void:
	vivo = true
	muriendo = 0.0
	quema = 0.0; quema_dps = 0.0; veneno = 0; veneno_t = 0.0; frio = 0.0
	congelado = 0.0; estasis = 0.0; miedo = 0.0; aturdido = 0.0; calma = 0.0; encantado = 0.0; barro = 0.0
	aceite = 0.0; mojado = 0.0; empuje = Vector2.ZERO; golpe_flash = 0.0
	dano_hielo = 0.0; frio_t = 0.0; marcas = {}; encanto_dano = 1.0; _propaga_t = 0.0
	_toque = 0.0; _estado = ""; _estado_t = 0.0; _dir_carga = Vector2.ZERO; _rafaga = 0; _fase = 1; _alt = 0
	_ataque = ""; invulnerable_t = 0.0
	mods = []; _mod_t = {}; inmunidades = []; resiste = ""; elemento = ""; oculto = false; robado = 0; _huir_t = 0.0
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
	var reg: Dictionary = Datos.region_datos()
	vida_max = float(d.get("vida", 100)) * mult * float(d.get("mult_vida", 1.0)) * float(reg.get("mult_vida", 1.0))
	var dif: Dictionary = Datos.dificultad_datos()   # 0.9: dificultad ★ a ★★★★★
	# 1.0: la dificultad entra poco a poco (los primeros minutos) y a los jefes solo les llega una parte de la vida extra
	var bd: Dictionary = Datos.balance.get("dificultad", {})
	var f_dif := lerpf(float(bd.get("rampa_inicio", 1.0)), 1.0, clampf(minuto / maxf(float(bd.get("rampa_min", 1.0)), 0.01), 0.0, 1.0))
	var f_vida := f_dif * (float(bd.get("jefes_parte", 1.0)) if (jefe or elite) else 1.0)
	vida_max *= 1.0 + (float(dif.get("vida", 1.0)) - 1.0) * f_vida
	if bool(d.get("evento_caos", false)):   # 1.0: jefes de evento del Caos, peleas de menos de 90 s
		vida_max *= float(Datos.b("survivor", "vida_jefes_evento", 1.0))
		vida_max *= lerpf(float(Datos.b("survivor", "vida_evento_temprano", 1.0)), 1.0, clampf(minuto / 20.0, 0.0, 1.0))   # los primeros salen cuando aún pegas poco
	evento = null
	vida = vida_max
	_iniciar_aguante()
	radio = float(d.get("radio", 18))
	velocidad = float(d.get("velocidad", 80))
	dano = float(d.get("dano_ataque", 50)) * float(Datos.b("survivor", "dano_enemigos", 0.55)) * float(reg.get("mult_dano", 1.0)) * (1.0 + (float(dif.get("dano", 1.0)) - 1.0) * f_dif)
	if not (jefe or elite):   # 1.0: los primeros minutos los enemigos pegan menos (las regiones de después empiezan con enemigos fuertes)
		dano *= lerpf(float(Datos.b("survivor", "dano_rampa_inicio", 1.0)), 1.0, clampf(minuto / maxf(float(Datos.b("survivor", "dano_rampa_min", 1.0)), 0.01), 0.0, 1.0))
	elemento = str(d.get("elemento", ""))
	oculto = ia == "oculto"
	spr.scale = Vector2.ONE * float(d.get("escala", 1.0))
	if d.has("tinte"):
		spr.modulate = Color(str(d.tinte)).lightened(0.35)
	spr.poner(str(d.sprite), "mover" if velocidad > 0 else "idle", true)
	if not spr.tiene("mover"):
		spr.poner(str(d.sprite), "idle", true)
	_cd = randf_range(0.5, float(d.get("cada", 3.0)))
	_invoca = float(d.get("cada", 12.0)) if ia == "invocador" else 12.0
	if oculto and spr.tiene("oculto"):
		spr.poner(str(d.sprite), "oculto", true)

## 0.8: convierte en élite con un modificador del original (vida, daño, velocidad, inmunidades, rastros, morteros...)
func hacer_elite(mod: String) -> void:
	var m: Dictionary = Datos.enemigos_mods().get(mod, {})
	if m.is_empty():
		return
	mods.append(mod)
	elite = true
	vida_max *= float(m.get("vida", 1.0))
	vida = vida_max
	_iniciar_aguante()
	dano *= float(m.get("dano", 1.0))
	velocidad *= float(m.get("velocidad", 1.0))
	for k in m.get("inmune", []):
		if not k in inmunidades:
			inmunidades.append(k)
	if m.has("resiste"):
		resiste = str(m.resiste)
	modulate = Color(str(m.get("color", "ffffff"))).lerp(Color.WHITE, 0.55)

func color_mod() -> Color:
	if mods.is_empty():
		return Color(0, 0, 0, 0)
	return Color(str(Datos.enemigos_mods().get(mods[0], {}).get("color", "ffffff")))

## Efectos de los modificadores en cada cuadro (rastros, regeneración, morteros, ondas, anillos)
func _modificadores(dt: float) -> void:
	var el: Dictionary = Datos.balance.get("elites", {})
	for mod in mods:
		var m: Dictionary = Datos.enemigos_mods().get(mod, {})
		_mod_t[mod] = float(_mod_t.get(mod, randf() * 2.0)) - dt
		if m.has("regen"):
			if _mod_t[mod] <= 0:
				_mod_t[mod] = float(m.get("regen_cada", 0.55))
				vida = minf(vida_max, vida + vida_max * float(m.regen))
			continue
		if _mod_t[mod] > 0:
			continue
		if m.has("rastro"):
			_mod_t[mod] = float(el.get("rastro_cada", 1.2))
			partida.peligro(position, 55.0, 4.0, str(m.rastro), dano * 0.2)
		elif m.has("mortero"):
			_mod_t[mod] = float(el.get("mortero_cada", 4.5))
			partida.bomba_enemiga(position + Vector2(0, -40), partida.jugador.position, dano * 1.2, 70.0, str(m.mortero))
		elif m.has("onda"):
			_mod_t[mod] = float(el.get("onda_cada", 5.5))
			var jd: Vector2 = partida.jugador.position - position
			if jd.length() < 320.0:
				partida.aviso_area(position, 320.0, 0.2)
				partida.jugador.empujar(jd.normalized() * (700.0 if m.onda == "fuerza" else -520.0))
		elif m.has("anillo"):
			_mod_t[mod] = float(el.get("anillo_cada", 5.0))
			var n := int(m.anillo)
			for i in n:
				partida.disparo_enemigo(position + Vector2(0, -24), Vector2.RIGHT.rotated(TAU * i / n), 200.0, dano * 0.8, color_mod())
		else:
			_mod_t[mod] = 999.0

func es_inmune(estado: String) -> bool:
	return estado in inmunidades

## 0.23.1: empujado al abismo, cae al vacío (los jefes y las élites se agarran al borde)
func _caer_abismo() -> void:
	if not vivo or partida.mapa == null or partida.mapa.abismos.is_empty() or not partida.mapa.cae(position):
		return
	if jefe or elite:
		position = partida.mapa._fuera_abismo(position, radio)
		return
	partida.numeros.append([position + Vector2(0, -60), "¡Al vacío!", 1.0, Color(0.75, 0.7, 1.0)])
	_aguante = 1e12
	herir(vida * 10.0 + 1.0, Vector2.ZERO, "vacio", false)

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
	if _aguante_ritmo > 0.0:
		_aguante = minf(_aguante_max, _aguante + _aguante_ritmo * dt)
	invulnerable_t = maxf(0.0, invulnerable_t - dt)
	_estados(dt)
	if not vivo:
		return
	if not mods.is_empty():
		_modificadores(dt)
	golpe_flash = maxf(0.0, golpe_flash - dt)
	spr.self_modulate = Color(1, 0.55, 0.55) if golpe_flash > 0 else (Color(0.7, 0.9, 1.3) if congelado > 0 else (Color(1.2, 0.75, 1.15) if encantado > 0 else (Color(0.75, 0.68, 0.55) if aceite > 0 else Color.WHITE)))
	if frenado():
		position += empuje * dt
		empuje = empuje.move_toward(Vector2.ZERO, 900 * dt)
		_caer_abismo()
		return
	var lento := 1.0 - frio
	if miedo > 0 and marcas.get("miedo_lento", false):
		lento *= 0.6
	if aceite > 0 and marcas.get("aceite_lento", false):
		lento *= 0.7
	if barro > 0.0:   # 0.23
		barro -= dt
		lento *= 0.5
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
		"salto": _ia_salto(dt, dir, dist, lento)
		"aliento": _ia_aliento(dt, dir, dist, lento)
		"francotirador": _ia_francotirador(dt, dir, dist, lento)
		"oculto": _ia_oculto(dt, dir, dist, lento)
		"ladron": _ia_ladron(dt, dir, dist, lento)
		"explota": _ia_explota(dt, dir, dist, lento)
		"rayo": _ia_rayo(dt, dir, dist, lento)
		"invocador": _ia_invocador(dt, dir, dist, lento)
		"jefe_original": Jefes.paso(self, dt, dir, dist, lento)   # 0.18
		"mano_caos": Jefes.paso_mano(self, dt)   # 0.19: manos del Dios exiliado
	position += empuje * dt
	if empuje.length() > 120.0:
		_caer_abismo()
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
		elif dist < radio + partida.jugador.radio and miedo <= 0 and not oculto and ia != "ladron":
			partida.herir_jugador(dano * (1.0 if ia in ["cuerpo", "embestida", "salto", "jefe_aojato", "jefe_bill"] else 0.5), position, "toque_" + id, elemento if ia in ["cuerpo", "salto", "golpe"] else "")
			_toque = 0.8

func _mover(dir: Vector2, vel: float, dt: float) -> void:
	position += dir * vel * dt * (partida.mapa.velocidad_en(position) if partida.mapa else 1.0)   # 0.9: agua profunda, caminos
	if partida.mapa and not partida.mapa.abismos.is_empty():   # 0.23.1: rodean los abismos (o cruzan por el puente)
		position = partida.mapa._fuera_abismo(position, radio)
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
			_anim_ataque("atacar")

## 0.10: animación de ataque con la voz de ataque del original de este enemigo
func _anim_ataque(anim: String) -> void:
	spr.poner(spr.sprite_id, anim, true)
	Sonido.voz(id, "ataque", -9.0 if not (jefe or elite) else -5.0, 0.3)

func _disparar(dir: Vector2) -> void:
	if not spr.tiene("atacar"):
		Sonido.voz(id, "ataque", -10.0, 0.3)
	var n := int(d.get("rafaga", 1))
	var vel := float(d.get("bala_vel", 260))
	var dano_b := dano
	if ia == "lanzador" or d.get("base_ia", "") == "lanzador":
		partida.bomba_enemiga(position + Vector2(0, -30), partida.jugador.position, dano_b * 1.2, 60.0 if elemento == "" else 75.0, elemento)
		Sonido.efecto("grito_saqueador", -6)
		return
	var abanico := float(d.get("abanico", 0.16))
	for i in n:
		var ang := (i - (n - 1) / 2.0) * abanico
		partida.disparo_enemigo(position + Vector2(0, -24), dir.rotated(ang), vel, dano_b, Color(1.0, 0.55, 0.3) if not elite else Color(0.7, 0.5, 1.0), elemento)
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
		_anim_ataque("atacar")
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
					_anim_ataque("atacar")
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
			_anim_ataque("atacar")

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
					_anim_ataque("atacar")
	_invoca -= dt
	if _invoca <= 0:
		_invoca = 16.0 - 3.0 * _fase
		for i in 2 + _fase:
			partida.aparecer("mecana", position + Vector2(110, 0).rotated(TAU * i / (2.0 + _fase)))
		if _fase >= 2:
			partida.aparecer("torreta", partida.jugador.position + Vector2(260, 0).rotated(randf() * TAU))

# ---------------------------------------------------------------- 0.8: IA de los enemigos de las regiones
## Salto o mordisco a la carrera (vulfs, rapes): como la embestida, más corto y rápido
func _ia_salto(dt: float, dir: Vector2, dist: float, lento: float) -> void:
	match _estado:
		"aviso":
			_estado_t -= dt
			if _estado_t <= 0:
				_estado = "carga"
				_estado_t = 0.4
		"carga":
			_estado_t -= dt
			position += _dir_carga * velocidad * 5.0 * lento * dt
			if _estado_t <= 0:
				_estado = ""
				spr.poner(spr.sprite_id, "mover")
		_:
			_mover(dir, velocidad * lento, dt)
			_cd -= dt
			if _cd <= 0 and dist < 300 and calma <= 0 and miedo <= 0:
				_cd = float(d.get("cada", 3.0)) * randf_range(0.8, 1.2)
				_estado = "aviso"
				_estado_t = 0.4
				_dir_carga = dir
				spr.mirar(dir.x > 0)
				_anim_ataque("salto" if spr.tiene("salto") else "atacar")

## Aliento en cono (cangrejos violinistas, vulf real, Colmillolargo): se acerca, avisa y sopla balas cortas del elemento
func _ia_aliento(dt: float, dir: Vector2, dist: float, lento: float) -> void:
	var quiere := float(d.get("distancia", 150))
	match _estado:
		"aviso":
			_estado_t -= dt
			if _estado_t <= 0:
				_estado = "soplo"
				_estado_t = 0.9
				_rafaga = 0
		"soplo":
			_estado_t -= dt
			_rafaga += 1
			if _rafaga % 3 == 0:
				for k in 3:
					partida.disparo_enemigo(position + _dir_carga * radio + Vector2(0, -20), _dir_carga.rotated(randf_range(-0.45, 0.45)), 260.0 * randf_range(0.8, 1.15), dano * 0.45, Color.WHITE, elemento, 0.85)
			if _estado_t <= 0:
				_estado = ""
				spr.poner(spr.sprite_id, "mover")
		"carga":
			_estado_t -= dt
			position += _dir_carga * velocidad * 5.0 * lento * dt
			if _estado_t <= 0:
				_estado = ""
				spr.poner(spr.sprite_id, "mover")
		_:
			if dist > quiere:
				_mover(dir, velocidad * lento, dt)
			else:
				_mover(dir.orthogonal() * (1 if _alt % 2 == 0 else -1), velocidad * 0.3 * lento, dt)
			_cd -= dt
			# Colmillolargo salta sobre ti cuando estás lejos
			if bool(d.get("salta", false)) and dist > 380 and dist < 700 and _cd > 0.6 and randf() < dt * 0.5:
				_estado = "carga"
				_estado_t = 0.45
				_dir_carga = dir
				partida.aviso_linea(position, dir, 400.0, 0.3)
				return
			if _cd <= 0 and dist < quiere + 90 and calma <= 0 and miedo <= 0:
				_cd = float(d.get("cada", 3.5)) * randf_range(0.85, 1.15)
				_estado = "aviso"
				_estado_t = 0.6
				_alt += 1
				_dir_carga = dir
				spr.mirar(dir.x > 0)
				partida.aviso_linea(position, dir, 260.0, 0.6)
				_anim_ataque("especial" if spr.tiene("especial") else "atacar")

## Francotirador (rifles de los cultos, cazamagos): guarda mucha distancia, apunta con una línea y dispara rápido
func _ia_francotirador(dt: float, dir: Vector2, dist: float, lento: float) -> void:
	var quiere := float(d.get("distancia", 400))
	if _estado == "aviso":
		_estado_t -= dt
		if _estado_t <= 0:
			var o := position + Vector2(0, -26)
			partida.disparo_enemigo(o, (partida.jugador.position + Vector2(0, -30) - o).normalized(), 760.0, dano * 1.3, Color(1, 0.9, 0.5), elemento)
			Sonido.efecto("escopeta_isa", -10, 0.2)
			_estado = ""
			spr.poner(spr.sprite_id, "mover" if spr.tiene("mover") else "idle")
		return
	if dist > quiere + 60:
		_mover(dir, velocidad * lento, dt)
	elif dist < quiere - 80:
		_mover(-dir, velocidad * 0.8 * lento, dt)
	_cd -= dt * lento
	if _cd <= 0 and dist < quiere + 220 and calma <= 0 and miedo <= 0 and encantado <= 0:
		_cd = float(d.get("cada", 3.6)) * randf_range(0.9, 1.1)
		_estado = "aviso"
		_estado_t = 0.9
		partida.aviso_linea(position + Vector2(0, -26), dir, minf(dist + 120.0, 900.0), 0.9)
		spr.mirar(dir.x > 0)
		if spr.tiene("atacar"):
			_anim_ataque("atacar")

## Escondido (cangrejo ermitaño en su concha, cazamagos, el Primo enterrado): casi no recibe daño
## hasta que el jugador se acerca; entonces sale y ataca con su IA (ia_revelado)
func _ia_oculto(dt: float, dir: Vector2, dist: float, lento: float) -> void:
	var revela := float(d.get("revela", 220))
	if oculto:
		if dist < revela or vida < vida_max * 0.9:
			oculto = false
			_estado = ""
			spr.poner(spr.sprite_id, "mover" if spr.tiene("mover") else "idle", true)
		else:
			_mover(dir, velocidad * 0.25 * lento, dt)
			if spr.anim != "oculto" and spr.tiene("oculto"):
				spr.poner(spr.sprite_id, "oculto", true)
		return
	match str(d.get("ia_revelado", "cuerpo")):
		"embestida": _ia_embestida(dt, dir, dist, lento)
		"francotirador": _ia_francotirador(dt, dir, dist, lento)
		"golpe": _ia_golpe(dt, dir, dist, lento)
		_: _ia_cuerpo(dt, dir, dist, lento)
	if dist > revela * 2.2 and _estado == "":
		oculto = true

## Ladrón (phibb): va a por ti, te roba oro al tocarte y huye; si lo matas suelta lo robado y algo más
func _ia_ladron(dt: float, dir: Vector2, dist: float, lento: float) -> void:
	if robado > 0 or _huir_t > 0:
		_huir_t -= dt
		position -= dir * velocidad * 1.15 * lento * dt
		if spr.anim != "huir" and spr.tiene("huir"):
			spr.poner(spr.sprite_id, "huir")
		if dist > 1100.0 and robado > 0:
			partida.hud.aviso("Un phibb se escapó con %d de oro" % robado)
			robado = 0
			partida.quitar_enemigo(self)   # se escapa con el oro
		return
	_mover(dir, velocidad * lento, dt)
	if dist < radio + partida.jugador.radio + 6:
		robado = mini(int(partida.oro), int(Datos.b("objetos", "robo_base", 8)) + int(partida.minuto() * 2.0))
		partida.oro -= robado
		_huir_t = 6.0
		Sonido.efecto("objeto", -2, 0.3)

## Se acerca, avisa y explota (ácaro del Caos)
func _ia_explota(dt: float, dir: Vector2, dist: float, lento: float) -> void:
	var area := float(d.get("area", 90))
	if _estado == "aviso":
		_estado_t -= dt
		if _estado_t <= 0:
			partida.onda(position, area, dano * 2.2, partida.COLOR_ELEMENTO.get(elemento, Color.RED), elemento)
			herir(vida + 1.0, Vector2.ZERO, "explota", false)
		return
	_mover(dir, velocidad * lento, dt)
	if dist < area * 0.7 and calma <= 0:
		_estado = "aviso"
		_estado_t = 0.6
		partida.aviso_area(position, area, 0.6)
		_anim_ataque("atacar")

## Rayo: guarda distancia, apunta con una línea y lanza un rayo del elemento (Ojo y Testigo del Caos, autómatas, Reina rape)
func _ia_rayo(dt: float, dir: Vector2, dist: float, lento: float) -> void:
	var quiere := float(d.get("distancia", 300))
	if _estado == "aviso":
		_estado_t -= dt
		if _estado_t <= 0:
			partida.rayo_enemigo(position + Vector2(0, -radio), _dir_carga, minf(quiere + 260.0, 900.0), 22.0, dano * 1.4, elemento)
			Sonido.efecto("rayo", -6, 0.2)
			_rafaga -= 1
			if _rafaga > 0:
				_estado_t = 0.35
				_dir_carga = _dir_carga.rotated(randf_range(-0.35, 0.35))
			else:
				_estado = ""
				spr.poner(spr.sprite_id, "mover" if spr.tiene("mover") else "idle")
		return
	if dist > quiere + 50:
		_mover(dir, velocidad * lento, dt)
	elif dist < quiere - 70:
		_mover(-dir, velocidad * 0.6 * lento, dt)
	else:
		_mover(dir.orthogonal() * (1 if _alt % 2 == 0 else -1), velocidad * 0.3 * lento, dt)
	_cd -= dt * lento
	if _cd <= 0 and dist < quiere + 220 and calma <= 0 and miedo <= 0 and encantado <= 0:
		_cd = float(d.get("cada", 3.6)) * randf_range(0.9, 1.1)
		_estado = "aviso"
		_estado_t = 0.8
		_rafaga = int(d.get("rafaga", 1))
		_alt += 1
		_dir_carga = (partida.jugador.position - position).normalized()
		partida.aviso_linea(position + Vector2(0, -radio), _dir_carga, minf(quiere + 260.0, 900.0), 0.8)
		spr.mirar(dir.x > 0)
		if spr.tiene("atacar"):
			_anim_ataque("atacar")

## Invocador (Mamá phibb, Reina rape, Devorador del Caos): su IA base y cada cierto tiempo llama a sus crías
func _ia_invocador(dt: float, dir: Vector2, dist: float, lento: float) -> void:
	match str(d.get("base_ia", "cuerpo")):
		"rayo": _ia_rayo(dt, dir, dist, lento)
		"lanzador": _ia_tirador(dt, dir, dist, lento)
		_: _ia_cuerpo(dt, dir, dist, lento)
	_invoca -= dt
	if _invoca <= 0 and partida.enemigos.size() < int(Datos.b("mundo", "tope_enemigos", 220)):
		_invoca = float(d.get("cada", 10.0)) * randf_range(0.9, 1.2)
		var n := int(d.get("invoca_n", 3))
		for i in n:
			partida.aparecer(str(d.get("invoca", "aojato")), position + Vector2(radio + 40, 0).rotated(TAU * i / n))
		if spr.tiene("especial"):
			spr.poner(spr.sprite_id, "especial", true)

# ---------------------------------------------------------------- estados y daño
func _estados(dt: float) -> void:
	if not inmunidades.is_empty():
		if "fuego" in inmunidades: quema = 0.0
		if "veneno" in inmunidades: veneno = 0
		if "frio" in inmunidades: frio = 0.0
		if "congelar" in inmunidades: congelado = 0.0
		if "miedo" in inmunidades: miedo = 0.0
		if "aturdir" in inmunidades: aturdido = 0.0
	for k in ["congelado", "estasis", "miedo", "aturdido", "calma", "encantado", "aceite", "mojado"]:
		var x: float = get(k)
		if x > 0:
			set(k, maxf(0.0, x - dt))
	frio_t -= dt
	if frio_t <= 0:
		frio = maxf(0.0, frio - dt * 0.12)
	if quema > 0:
		quema -= dt
		herir(quema_dps * partida.mult_dot * dt, Vector2.ZERO, "quemadura", false)   # 1.0.12: Segadora de la Reaper
	if veneno > 0:
		var amp := 1.25 if miedo > 0 and marcas.get("miedo_amp_veneno", false) else 1.0
		herir(veneno * float(Datos.b("efectos", "veneno_dps_pila", 4.0)) * partida.mult_elemento("veneno") * partida.mult_dot * amp * dt, Vector2.ZERO, "veneno", false)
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
	if invulnerable_t > 0.0:   # 0.18: un jefe cambiando de fase no recibe daño
		cant = 0.0
	if cant > 0 and (resiste != "" or oculto):
		cant *= _factor_dano(fuente)
	if cant > 0 and _aguante_ritmo > 0.0:
		cant = _aguantar(cant)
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

## 0.10.3 (MagicCraft 2.1.4): los jefes aguantan. Pierden como mucho su vida en balance "jefes.seg" segundos
## (+15 % por cada ★ extra), con una reserva de unos segundos para los golpes fuertes; lo que pasa del tope cuenta al 10 %.
var _aguante := 0.0
var _aguante_ritmo := 0.0
var _aguante_max := 0.0
func _iniciar_aguante() -> void:
	_aguante_ritmo = 0.0
	if not (jefe or (elite and bool(Datos.b("jefes", "elites", false)))):
		return
	var seg := float(Datos.b("jefes", "seg", 30.0)) * (1.0 + float(Datos.b("jefes", "seg_por_estrella", 0.15)) * (Datos.dificultad - 1))
	_aguante_ritmo = vida_max / maxf(seg, 1.0)
	_aguante_max = _aguante_ritmo * float(Datos.b("jefes", "reserva", 3.0))
	_aguante = _aguante_max

func _aguantar(cant: float) -> float:
	if cant <= _aguante:
		_aguante -= cant
		return cant
	var pasa := _aguante + (cant - _aguante) * float(Datos.b("jefes", "exceso", 0.1))
	_aguante = 0.0
	return pasa

## 0.8: los élites resisten su elemento (x1/3, «resistencia +200 %» del original); escondido apenas recibe daño
const FUENTE_ELEMENTO := {"fire": "fuego", "quemadura": "fuego", "cold": "frio", "freeze": "frio", "poison": "veneno", "veneno": "veneno",
	"spark": "electrico", "lightning": "electrico", "force": "fuerza"}
func _factor_dano(fuente: String) -> float:
	var f := 1.0
	if resiste != "" and FUENTE_ELEMENTO.get(fuente, "") == resiste:
		f /= 3.0
	if oculto:
		f *= float(Datos.b("elites", "oculto_dano", 0.25))
	return f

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
