extends RefCounted
## 0.18: jefes originales I (data/jefes.json, tools/jefes_18.py).
## - Isa Gladwell (la Mecantadora), Orión y Kolanna son los jefes finales del Imperium, el Páramo y los Yermos,
##   con su esqueleto Spine, 3 fases (al 66 % y al 33 % de vida) y sus ataques; el jefe final de antes sigue
##   saliendo en el minuto 27 como élite.
## - Su sala: al aparecer, un círculo encierra al jugador hasta que el jefe cae.
## - Su recompensa: su propia prueba de caza (Isa, Orión, Kolanna), que en la Mecana da su arma.
## - Minijefes del original: dos por región (minutos 5 y 17), élites con nombre y prueba de caza de la región.

static func D() -> Dictionary:
	if not Engine.has_meta("jefes_datos"):
		var f := FileAccess.open("res://data/jefes.json", FileAccess.READ)
		Engine.set_meta("jefes_datos", JSON.parse_string(f.get_as_text()) if f else {})
	return Engine.get_meta("jefes_datos")

## Al empezar la partida: los jefes de la región con el jefe original y los minijefes (copia, no toca los datos)
static func preparar() -> void:
	var lista: Array = Datos.jefes.duplicate(true)
	for k in D().get("jefes", {}):
		var j: Dictionary = D().jefes[k]
		if str(j.region) != Datos.region:
			continue
		for i in lista.size():
			if bool(lista[i].get("final", false)):
				var viejo: Dictionary = lista[i]
				var mismo: bool = str(viejo.get("sprite", "")) == str(j.sprite)   # la Mecantadora de antes era ya Isa: no se repite
				viejo.erase("final")
				viejo["minuto"] = 27
				viejo["elite"] = true
				var nuevo := {"base": str(viejo.base), "minuto": float(Datos.b("mundo", "duracion_min", 30)), "final": true, "ia": "jefe_original", "jefe_id": k,
					"termino": "", "oro": 2, "exp": 3, "mult_vida": 1.0}
				for c in ["nombre", "sprite", "vida", "radio", "escala", "velocidad", "dano_ataque", "elemento"]:
					nuevo[c] = j[c]
				lista[i] = nuevo
				if not mismo:
					lista.append(viejo)
				break
	var mins: Array = D().get("minutos_minijefe", [5, 17])
	var mj: Array = D().get("minijefes", {}).get(Datos.region, [])
	for i in mini(mins.size(), mj.size()):
		lista.append({"base": str(mj[i].base), "nombre": "Minijefe: " + str(mj[i].nombre), "minuto": float(mins[i]), "elite": true, "minijefe": true,
			"mult_vida": float(D().get("minijefe_vida", 8.0))})
	lista.sort_custom(func(a, b): return float(a.minuto) < float(b.minuto))
	Datos.jefes = lista

static func datos_jefe(e) -> Dictionary:
	return D().get("jefes", {}).get(str(e.d.get("jefe_id", "")), {})

# ---------------------------------------------------------------- IA por fases
static func paso(e, dt: float, dir: Vector2, dist: float, lento: float) -> void:
	var jd := datos_jefe(e)
	if jd.is_empty():
		e._ia_cuerpo(dt, dir, dist, lento)
		return
	var p: Node2D = e.partida
	var fases: Array = jd.fases
	var frac: float = e.vida / maxf(e.vida_max, 1.0)
	var f := 0
	while f < fases.size() - 1 and frac <= float(fases[f].hasta):
		f += 1
	if f + 1 > e._fase:   # cambio de fase: se para, se protege y avisa
		e._fase = f + 1
		e._estado = "fase"
		e._estado_t = float(D().get("transicion", 1.6))
		e.invulnerable_t = e._estado_t
		_anim(e, "fase")
		p.hud.aviso("%s: fase %d" % [str(jd.nombre).split(",")[0], e._fase])
		p.onda(e.position, 220.0, 0.0, Color(1, 0.5, 0.3))
		Sonido.efecto("nivel", -4)
		return
	match e._estado:
		"fase":
			e._estado_t -= dt
			if e._estado_t <= 0:
				e._estado = ""
				_anim(e, "mover")
			return
		"aviso", "carga", "rafaga", "salto":
			_seguir(e, jd, dt, dir)
			return
	# moverse: se acerca y rodea
	if dist > 240:
		e._mover(dir, e.velocidad * lento * (1.0 + 0.12 * (e._fase - 1)), dt)
	else:
		e._mover(dir.orthogonal() * (1 if int(e._alt) % 2 == 0 else -1), e.velocidad * 0.55 * lento, dt)
	e._cd -= dt
	if e._cd <= 0 and e.calma <= 0:
		var fase: Dictionary = fases[f]
		e._cd = float(fase.cada)
		var atq: Array = fase.ataques
		var a := str(atq[int(e._alt) % atq.size()])
		e._alt += 1
		_empezar(e, jd, a, dir)

static func _anim(e, n: String) -> void:
	if e.spr.tiene_en(e.spr.sprite_id, n):
		e.spr.poner(e.spr.sprite_id, n, true)
	elif n == "mover" and e.spr.tiene_en(e.spr.sprite_id, "idle"):
		e.spr.poner(e.spr.sprite_id, "idle", true)

static func _par(jd: Dictionary, a: String) -> Dictionary:
	return jd.get("params", {}).get(a, {})

static func _empezar(e, jd: Dictionary, a: String, dir: Vector2) -> void:
	var p: Node2D = e.partida
	var pr := _par(jd, a)
	e._ataque = a
	e.spr.mirar(dir.x > 0)
	match a:
		"escopeta", "disparo":
			e._estado = "rafaga"
			e._estado_t = 0.45
			e._rafaga = int(pr.get("rafagas", 2))
			_anim(e, str(pr.get("anim", "atacar")))
		"ametralla":
			e._estado = "rafaga"
			e._estado_t = 0.5
			e._rafaga = int(pr.get("n", 14))
			_anim(e, str(pr.get("anim", "atacar")))
		"embestida":
			e._estado = "aviso"
			e._estado_t = 0.6
			e._dir_carga = dir
			p.aviso_linea(e.position, dir, 600.0, 0.6)
			_anim(e, str(pr.get("aviso", "atacar")))
		"salto":
			e._estado = "salto"
			e._estado_t = float(pr.get("t", 0.8))
			e._dir_carga = p.jugador.position
			p.aviso_area(p.jugador.position, float(pr.get("area", 170)), e._estado_t)
			_anim(e, str(pr.get("aviso", "atacar")))
		"granadas", "mortero":
			_anim(e, str(pr.get("anim", "atacar")))
			for i in int(pr.get("n", 4)):
				var dest: Vector2 = p.jugador.position + Vector2(randf_range(0, 150), 0).rotated(randf() * TAU)
				p.bomba_enemiga(e.position + Vector2(0, -60), dest, e.dano * 0.9, float(pr.get("radio", 75)), str(jd.get("elemento", "")))
		"hielo":
			_anim(e, str(pr.get("anim", "atacar")))
			for i in int(pr.get("n", 6)):
				var pos: Vector2 = p.jugador.position + Vector2(randf_range(60, 260), 0).rotated(TAU * i / float(pr.get("n", 6)) + randf() * 0.5)
				p.aviso_area(pos, float(pr.get("radio", 70)), 0.7)
				p.peligro(pos, float(pr.get("radio", 70)), float(pr.get("dur", 5.0)), "frio", e.dano * 0.35)
		"giro":
			_anim(e, str(pr.get("anim", "atacar")))
			var n := int(pr.get("n", 18))
			for v in int(pr.get("vueltas", 1)):
				for i in n:
					p.disparo_enemigo(e.position + Vector2(0, -40), Vector2.RIGHT.rotated(TAU * i / n + v * 0.17), float(pr.get("vel", 240)) * (1.0 - 0.15 * v), e.dano * 0.7, Color(1.0, 0.6, 0.3), str(jd.get("elemento", "")))
		"invocar", "torretas":
			_anim(e, str(pr.get("anim", "atacar")))
			var n2: int = int(pr.get("n", 3)) + int(e._fase) - 1
			for i in n2:
				var pos2: Vector2 = (e.position if a == "invocar" else p.jugador.position) + Vector2(130 if a == "invocar" else 240, 0).rotated(TAU * i / n2)
				p.aparecer(str(pr.get("tipo", "mecana")), p.mapa.resolver(pos2, 20.0))

static func _seguir(e, jd: Dictionary, dt: float, dir: Vector2) -> void:
	var p: Node2D = e.partida
	var a := str(e._ataque)
	var pr := _par(jd, a)
	e._estado_t -= dt
	match e._estado:
		"rafaga":
			if e._estado_t > 0:
				return
			if a == "ametralla":
				p.disparo_enemigo(e.position + Vector2(0, -40), dir.rotated(randf_range(-1.0, 1.0) * float(pr.get("dispersion", 0.12))), float(pr.get("vel", 360)), e.dano * 0.5, Color(1.0, 0.75, 0.3), str(jd.get("elemento", "")))
				e._estado_t = float(pr.get("cada", 0.08))
			else:
				var n: int = int(pr.get("n", 7)) + int(e._fase) - 1
				for i in n:
					p.disparo_enemigo(e.position + Vector2(0, -50), dir.rotated((i - (n - 1) / 2.0) * float(pr.get("abanico", 0.13))), float(pr.get("vel", 340)), e.dano, Color(1.0, 0.8, 0.35), str(jd.get("elemento", "")))
				Sonido.efecto("escopeta_isa" if a == "escopeta" else "disparo", -4, 0.15)
				e._estado_t = 0.5
			e._rafaga -= 1
			if e._rafaga <= 0:
				e._estado = ""
				if a == "escopeta":
					_anim(e, "cargar")
				else:
					_anim(e, "mover")
		"aviso":
			if e._estado_t <= 0:
				e._estado = "carga"
				e._estado_t = float(pr.get("t", 0.7))
				_anim(e, str(pr.get("anim", "embestir")))
				Sonido.efecto("embestida", -4, 0.3)
		"carga":
			e.position += e._dir_carga * e.velocidad * float(pr.get("vel", 4.0)) * dt
			if e._estado_t <= 0:
				e._estado = ""
				_anim(e, "mover")
		"salto":
			e.position = e.position.lerp(e._dir_carga, minf(1.0, dt * 4.0))
			if e._estado_t <= 0:
				e.position = e._dir_carga
				p.onda(e.position, float(pr.get("area", 170)), e.dano * 2.2, Color(0.6, 0.85, 1.0))
				_anim(e, str(pr.get("anim", "golpe")))
				e._estado = ""

# ---------------------------------------------------------------- la sala
static func abrir_sala(p: Node2D, e) -> void:
	var s: Dictionary = D().get("sala", {})
	p.sala = {"centro": p.jugador.position, "r": float(s.get("radio", 640)), "color": Color(str(s.get("color", "ff6a3c"))), "jefe": e}
	e.position = p.jugador.position + (e.position - p.jugador.position).limit_length(float(s.get("radio", 640)) * 0.7)
	p.hud.aviso("¡%s! Su sala no tiene salida hasta que caiga" % str(e.d.get("nombre", "")).split(",")[0])

static func paso_sala(p: Node2D) -> void:
	if p.sala.is_empty():
		return
	var j = p.sala.jefe
	if j == null or not is_instance_valid(j) or not j.vivo:
		p.sala.clear()
		return
	var c: Vector2 = p.sala.centro
	var r: float = p.sala.r
	var d: Vector2 = p.jugador.position - c
	if d.length() > r - p.jugador.radio:
		p.jugador.position = c + d.normalized() * (r - p.jugador.radio)
	var dj: Vector2 = j.position - c
	if dj.length() > r - 20:
		j.position = c + dj.normalized() * (r - 20)

static func dibujar_sala(p: Node2D, c: Node2D) -> void:
	if p.sala.is_empty():
		return
	var col: Color = p.sala.color
	var pul := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 220.0)
	c.draw_arc(p.sala.centro, p.sala.r, 0, TAU, 128, Color(col, 0.35 * pul), 22.0, true)
	c.draw_arc(p.sala.centro, p.sala.r, 0, TAU, 128, Color(col, 0.9), 4.0, true)

## Prueba de caza propia al caer (Isa, Orión, Kolanna)
static func prueba_de(e) -> String:
	return str(datos_jefe(e).get("prueba", ""))
