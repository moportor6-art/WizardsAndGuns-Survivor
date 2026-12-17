extends RefCounted
## 0.18: jefes originales I (data/jefes.json, tools/jefes_18.py).
## - Isa Gladwell (la Mecantadora), Orión y Kolanna son los jefes finales del Imperium, el Páramo y los Yermos,
##   con su esqueleto Spine, 3 fases (al 66 % y al 33 % de vida) y sus ataques; el jefe final de antes sigue
##   saliendo en el minuto 27 como élite.
## - Su sala: al aparecer, un círculo encierra al jugador hasta que el jefe cae.
## - Su recompensa: su propia prueba de caza (Isa, Orión, Kolanna), que en la Mecana da su arma.
## - Minijefes del original: dos por región (minutos 7 y 17 desde la 0.20.1), élites con nombre y prueba de caza de la región.
## 0.19: Talia (mar Árido); el Heraldo del caos (Man-o-War) que crece con el nivel de Caos y que se puede invocar
## cuando caen los cuatro Jinetes (suelta el alma fracturada); Caos, el Dios exiliado, con sus manos (Hacia el Oculus);
## jefes de evento del Caos (Lanudo, Consejo de liches, Reina rape, Mecaguardián). Ataques nuevos: tajo,
## francotiro, teletransporte, rayo, elementos y manos. Cada ataque puede usar otro como base («como»).

static func D() -> Dictionary:
	if not Engine.has_meta("jefes_datos"):
		var f := FileAccess.open("res://data/jefes.json", FileAccess.READ)
		Engine.set_meta("jefes_datos", JSON.parse_string(f.get_as_text()) if f else {})
	return Engine.get_meta("jefes_datos")

## Al empezar la partida: los jefes de la región con el jefe original y los minijefes (copia, no toca los datos)
static func preparar() -> void:
	for k in D().get("enemigos", {}):
		if not Datos.enemigos.has(k):
			Datos.enemigos[k] = D().enemigos[k]
	var lista: Array = Datos.jefes.duplicate(true)
	var modo := modo_activo()
	if modo == "sinfin":   # 0.24: en Sin Fin los jefes los saca sin_fin.gd (uno cada 5 oleadas)
		Datos.jefes = []
		return
	for k in D().get("jefes", {}):
		var j: Dictionary = D().jefes[k]
		if modo != "normal":
			if str(j.get("modo", "")) != modo:
				continue
		elif str(j.region) != Datos.region:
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
	var mins: Array = D().get("minutos_minijefe", [7, 17])
	var mj: Array = D().get("minijefes", {}).get(Datos.region, [])
	for i in mini(mins.size(), mj.size()):
		var m := {"base": str(mj[i].base), "nombre": "Minijefe: " + str(mj[i].nombre), "minuto": float(mins[i]), "elite": true, "minijefe": true,
			"mult_vida": float(D().get("minijefe_vida", 8.0))}
		if mj[i].has("jefe_id"):   # 0.20.1: minijefe con IA propia por fases
			m["ia"] = "jefe_original"
			m["jefe_id"] = str(mj[i].jefe_id)
		lista.append(m)
	# 0.20.1: Snarl, Bill y Jynx con IA propia por fases (sustituyen a su jefe de la región, mismo minuto y vida)
	var pr: Dictionary = D().get("propios", {}).get(Datos.region, {})
	for j in lista:
		var k := str(pr.get(str(int(float(j.minuto))), ""))
		if k != "" and not bool(j.get("final", false)) and not bool(j.get("minijefe", false)) and D().jefes.has(k):
			j["ia"] = "jefe_original"
			j["jefe_id"] = k
			j["nombre"] = str(D().jefes[k].nombre)
			j.erase("termino")
	lista.sort_custom(func(a, b): return float(a.minuto) < float(b.minuto))
	Datos.jefes = lista

## 0.19: modo elegido en la ventana de la región (si está abierto)
static func modo_activo() -> String:
	var m := str(Datos.progreso.get("modo_caos", "normal"))
	return m if modo_abierto(m) else "normal"

static func vencidos() -> Dictionary:
	if not Datos.progreso.has("jefes_vencidos"):
		Datos.progreso["jefes_vencidos"] = {}
	return Datos.progreso.jefes_vencidos

static func modo_abierto(m: String) -> bool:
	match m:
		"heraldo":
			for k in D().get("jinetes", []):
				if int(vencidos().get(k, 0)) <= 0:
					return false
			return true
		"oculus":
			return bool(Datos.progreso.get("alma", false))
		"sinfin":   # 0.24
			return int(Datos.progreso.get("victorias", 0)) > 0
	return true

## Nombre del jefe final de una región (para la ventana de regiones)
static func nombre_final(region: String) -> String:
	var modo := modo_activo()
	for k in D().get("jefes", {}):
		var j: Dictionary = D().jefes[k]
		if (modo != "normal" and str(j.get("modo", "")) == modo) or (modo == "normal" and str(j.region) == region):
			return str(j.nombre)
	return ""

## 0.19: un jefe original fuera de la lista (Heraldo del Caos despierto, jefes de evento) sobre la base del Heraldo
static func aparecer_jefe(p: Node2D, k: String, pos: Vector2, extra: Dictionary = {}) -> Node2D:
	var j: Dictionary = D().get("jefes", {}).get(k, {})
	if j.is_empty():
		return null
	var dd := {"minuto": p.minuto(), "ia": "jefe_original", "jefe_id": k, "tinte": "ffffff", "heraldo": false, "elite": false}
	for c in ["nombre", "sprite", "vida", "radio", "escala", "velocidad", "dano_ataque", "elemento"]:
		dd[c] = j[c]
	if bool(j.get("evento", false)):
		dd["evento_caos"] = true
	for c in extra:
		dd[c] = extra[c]
	return p.aparecer("heraldo_caos", p.mapa.resolver(pos, 30.0), dd)

## El Heraldo del Caos que llega cuando el Caos despierta: más grande con el nivel de Caos
static func aparecer_heraldo(p: Node2D, pos: Vector2, nivel: int) -> Node2D:
	var j: Dictionary = D().get("jefes", {}).get("manowar", {})
	if j.is_empty():
		return p.aparecer("heraldo_caos", pos, {"minuto": p.minuto()})
	var sn: Array = j.get("sprite_nivel", ["manowar"])
	var es: Array = j.get("escala_nivel", [1.0])
	return aparecer_jefe(p, "manowar", pos, {"sprite": str(sn[clampi(nivel, 0, sn.size() - 1)]), "escala": float(es[clampi(nivel, 0, es.size() - 1)]), "heraldo": true})

static func datos_jefe(e) -> Dictionary:
	return D().get("jefes", {}).get(str(e.d.get("jefe_id", "")), {})

# ---------------------------------------------------------------- IA por fases
static func paso(e, dt: float, dir: Vector2, dist: float, lento: float) -> void:
	var jd := datos_jefe(e)
	if jd.is_empty():
		e._ia_cuerpo(dt, dir, dist, lento)
		return
	var p: Node2D = e.partida
	if not e.has_meta("entrada"):   # 0.19: animación de llegada del original (teletransporte, nacimiento)
		e.set_meta("entrada", true)
		if e.spr.tiene_en(e.spr.sprite_id, "aparecer"):
			e._estado = "fase"
			e._estado_t = 1.0
			e.invulnerable_t = 1.0
			_anim(e, "aparecer")
			return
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
		if bool(jd.get("manos", false)):
			_manos(e)
		return
	match e._estado:
		"fase":
			e._estado_t -= dt
			if e._estado_t <= 0:
				e._estado = ""
				_anim(e, "mover")
			return
		"aviso", "carga", "rafaga", "salto", "apunta", "tajo", "tele", "erupcion":
			_seguir(e, jd, dt, dir)
			return
	if bool(jd.get("manos", false)) and not e.has_meta("manos"):
		_manos(e)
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

static func _como(pr: Dictionary, a: String) -> String:
	return str(pr.get("como", a))

static func _empezar(e, jd: Dictionary, a: String, dir: Vector2) -> void:
	var p: Node2D = e.partida
	var pr := _par(jd, a)
	e._ataque = a
	e.spr.mirar(dir.x > 0)
	match _como(pr, a):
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
			var cerca: bool = _como(pr, a) == "invocar"
			for i in n2:
				if p.enemigos.size() >= int(Datos.b("mundo", "tope_enemigos", 220)):
					break
				var pos2: Vector2 = (e.position if cerca else p.jugador.position) + Vector2(130 if cerca else 240, 0).rotated(TAU * i / n2)
				p.aparecer(str(pr.get("tipo", "mecana")), p.mapa.resolver(pos2, 20.0))
		"tajo":   # 0.19: golpe en área alrededor (bastón de Talia, zarpazo del Heraldo)
			e._estado = "tajo"
			e._estado_t = float(pr.get("t", 0.55))
			p.aviso_area(e.position, float(pr.get("area", 160)), e._estado_t)
			_anim(e, str(pr.get("aviso", pr.get("anim", "atacar"))))
		"francotiro", "rayo":   # 0.19: apunta (línea de aviso) y dispara una bala rapidísima o un rayo
			e._estado = "apunta"
			e._estado_t = float(pr.get("t", 0.9))
			e._rafaga = int(pr.get("n", 1)) + (1 if e._fase >= 3 and _como(pr, a) == "francotiro" else 0)
			e._dir_carga = dir
			p.aviso_linea(e.position + Vector2(0, -40), dir, float(pr.get("largo", 900)), e._estado_t)
			_anim(e, str(pr.get("aviso", pr.get("anim", "atacar"))))
		"erupcion":   # 0.19: tentáculos de Orión: brotan bajo el jugador tras el aviso
			e._estado = "erupcion"
			e._estado_t = float(pr.get("t", 0.9))
			var pts: Array = []
			var n4: int = int(pr.get("n", 5)) + int(e._fase) - 1
			for i in n4:
				var pos4: Vector2 = p.jugador.position + (Vector2.ZERO if i == 0 else Vector2(randf_range(80, 220), 0).rotated(TAU * i / n4))
				pts.append(pos4)
				p.aviso_area(pos4, float(pr.get("radio", 75)), e._estado_t)
			e.set_meta("erupcion", pts)
			_anim(e, str(pr.get("aviso", "atacar")))
		"teleporte":   # 0.19: desaparece y vuelve junto al jugador
			e._estado = "tele"
			e._estado_t = float(pr.get("t", 0.45))
			e.invulnerable_t = e._estado_t + 0.2
			_anim(e, str(pr.get("aviso", "atacar")))
			Sonido.efecto("teletransporte", -6, 0.2)
		"elementos":   # 0.19: zonas de fuego, hielo, rayo o veneno alrededor del jugador
			var els: Dictionary = pr.get("anims", {"fuego": "atacar"})
			var el: String = els.keys()[randi() % els.size()]
			_anim(e, str(els[el]))
			var n3: int = int(pr.get("n", 6)) + int(e._fase) - 1
			for i in n3:
				var pos3: Vector2 = p.jugador.position + Vector2(randf_range(0, 240), 0).rotated(TAU * i / n3 + randf() * 0.6)
				p.aviso_area(pos3, float(pr.get("radio", 80)), 0.8)
				p.peligro(pos3, float(pr.get("radio", 80)), float(pr.get("dur", 5.0)), el, e.dano * 0.35)
		"manos":   # 0.19: las manos del Dios exiliado golpean ya
			_anim(e, str(pr.get("anim", "atacar")))
			if not e.has_meta("manos"):
				_manos(e)
			for m in e.get_meta("manos", []):
				if is_instance_valid(m) and m.vivo:
					m._cd = 0.0

static func _seguir(e, jd: Dictionary, dt: float, dir: Vector2) -> void:
	var p: Node2D = e.partida
	var a := str(e._ataque)
	var pr := _par(jd, a)
	var como := _como(pr, a)
	e._estado_t -= dt
	match e._estado:
		"erupcion":
			if e._estado_t <= 0:
				for pt in e.get_meta("erupcion", []):
					p.onda(pt, float(pr.get("radio", 75)), e.dano * 1.4, Color(0.6, 1.0, 0.5), str(jd.get("elemento", "")))
				_anim(e, str(pr.get("anim", "atacar")))
				Sonido.efecto("golpe", -6, 0.2)
				e._estado = ""
		"tajo":
			if e._estado_t <= 0:
				p.onda(e.position, float(pr.get("area", 160)), e.dano * 1.8, Color(1.0, 0.55, 0.4), str(jd.get("elemento", "")))
				_anim(e, str(pr.get("anim", "atacar")))
				Sonido.efecto("golpe", -4, 0.2)
				e._estado = ""
		"apunta":
			if e._estado_t > 0:
				return
			var desde: Vector2 = e.position + Vector2(0, -40)
			if como == "rayo":
				p.rayo_enemigo(desde, e._dir_carga, float(pr.get("largo", 900)), float(pr.get("ancho", 30)), e.dano * 1.3, str(jd.get("elemento", "")))
				Sonido.efecto("rayo", -4, 0.2)
			else:
				p.disparo_enemigo(desde, e._dir_carga, float(pr.get("vel", 950)), e.dano * 1.6, Color(1.0, 0.95, 0.6), str(jd.get("elemento", "")), 2.0)
				Sonido.efecto("disparo", -2, 0.1)
			_anim(e, str(pr.get("anim", "atacar")))
			e._rafaga -= 1
			if e._rafaga > 0:
				e._estado_t = 0.45
				var hacia: Vector2 = (p.jugador.position - e.position).normalized()
				e._dir_carga = e._dir_carga.slerp(hacia, 0.5).rotated(randf_range(-1.0, 1.0) * float(pr.get("barrido", 0.0)))
				p.aviso_linea(desde, e._dir_carga, float(pr.get("largo", 900)), 0.45)
			else:
				e._estado = ""
		"tele":
			e.spr.modulate.a = clampf(e._estado_t / 0.45, 0.0, 1.0)
			if e._estado_t <= 0:
				var dest: Vector2 = p.jugador.position + Vector2(float(pr.get("dist", 190)), 0).rotated(randf() * TAU)
				e.position = p.mapa.resolver(dest, e.radio)
				e.spr.modulate.a = 1.0
				p.onda(e.position, 90.0, 0.0, Color(0.7, 0.8, 1.0))
				_anim(e, str(pr.get("anim", "mover")))
				e._estado = ""
		"rafaga":
			if e._estado_t > 0:
				return
			if como == "ametralla":
				p.disparo_enemigo(e.position + Vector2(0, -40), dir.rotated(randf_range(-1.0, 1.0) * float(pr.get("dispersion", 0.12))), float(pr.get("vel", 360)), e.dano * 0.5, Color(1.0, 0.75, 0.3), str(jd.get("elemento", "")))
				e._estado_t = float(pr.get("cada", 0.08))
			else:
				var n: int = int(pr.get("n", 7)) + int(e._fase) - 1
				for i in n:
					p.disparo_enemigo(e.position + Vector2(0, -50), dir.rotated((i - (n - 1) / 2.0) * float(pr.get("abanico", 0.13))), float(pr.get("vel", 340)), e.dano, Color(1.0, 0.8, 0.35), str(jd.get("elemento", "")))
				Sonido.efecto("escopeta_isa" if como == "escopeta" else "disparo", -4, 0.15)
				e._estado_t = 0.5
			e._rafaga -= 1
			if e._rafaga <= 0:
				e._estado = ""
				if como == "escopeta":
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
	p.sala = {"centro": p.jugador.position, "r": float(s.get("radio", 640)), "color": Color(str(s.get("color", "ff6a3c"))), "jefe": e,
		"intro": datos_jefe(e).get("intro", []).duplicate(), "intro_t": 2.6}
	e.position = p.jugador.position + (e.position - p.jugador.position).limit_length(float(s.get("radio", 640)) * 0.7)
	# 0.20: la primera vez, el Jinete habla antes de pelear (diálogo del original en viñeta)
	var H = load("res://scripts/core/historia.gd")
	var g: String = {"isa": "Isa-0", "orion": "Orion-0", "kolanna": "Kolanna-0", "talia": "Talia-0"}.get(str(e.d.get("jefe_id", "")), "")
	if g != "" and not H.vista(g) and not H.lineas(g).is_empty() and p.get("hud") != null:
		p.sala.intro = []
		H.marcar(g)
		load("res://scripts/ui/dialogo.gd").abrir(p.hud, H.lineas(g))
	p.hud.aviso("¡%s! Su sala no tiene salida hasta que caiga" % str(e.d.get("nombre", "")).split(",")[0])

static func paso_sala(p: Node2D) -> void:
	if p.sala.is_empty():
		return
	var j = p.sala.jefe
	if j == null or not is_instance_valid(j) or not j.vivo:
		p.sala.clear()
		return
	# 0.19: lo que dice el jefe al entrar (textos del original)
	if not p.sala.get("intro", []).is_empty():
		p.sala.intro_t -= p.get_process_delta_time()
		if p.sala.intro_t <= 0.0:
			p.sala.intro_t = 2.6
			var linea := str(p.sala.intro.pop_front())
			var quien := str(j.d.get("nombre", "")).split(",")[0]
			if "|" in linea:   # «Hablante|texto»: lo dice otro (Hilda)
				quien = linea.get_slice("|", 0)
				linea = linea.get_slice("|", 1)
			if linea != "":
				p.hud.aviso("%s: «%s»" % [quien, linea])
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

# ---------------------------------------------------------------- 0.19: las manos del Dios exiliado
static func _manos(e) -> void:
	var p: Node2D = e.partida
	var m: Dictionary = D().get("manos", {})
	var lista: Array = e.get_meta("manos", [])
	var nuevas: Array = []
	for i in 2:
		var lado := "i" if i == 0 else "d"
		var vieja = lista[i] if i < lista.size() else null
		if vieja != null and is_instance_valid(vieja) and vieja.vivo and not vieja.quitado:
			nuevas.append(vieja)
			continue
		var pos: Vector2 = e.position + Vector2(float(m.get("sep", 230)) * (-1 if i == 0 else 1), float(m.get("alto", -30)))
		var mano = p.aparecer("mano_caos", pos, {"vida": float(m.get("vida", 1500)), "lado": lado, "elite": true})
		if mano:
			mano.set_meta("dueno", e)
			mano._cd = 1.5 + i * float(m.get("cada", 3.2)) * 0.5
			mano.spr.poner(mano.spr.sprite_id, "aparecer_" + lado if mano.spr.tiene("aparecer_" + lado) else "idle_" + lado, true)
		nuevas.append(mano)
	e.set_meta("manos", nuevas)

## IA de cada mano: flota junto al Dios y alterna puñetazo (área) y rayo de la palma
static func paso_mano(e, dt: float) -> void:
	var p: Node2D = e.partida
	var m: Dictionary = D().get("manos", {})
	var dueno = e.get_meta("dueno") if e.has_meta("dueno") else null
	if dueno == null or not is_instance_valid(dueno) or not dueno.vivo:
		e.invulnerable_t = 0.0
		e._aguante = 1e12
		e.herir(e.vida_max * 10.0, Vector2.ZERO, "", false)
		return
	var lado := str(e.d.get("lado", "i"))
	var sentado: Vector2 = dueno.position + Vector2(float(m.get("sep", 230)) * (-1 if lado == "i" else 1), float(m.get("alto", -30)))
	match e._estado:
		"aviso":
			e._estado_t -= dt
			e.position = e.position.lerp(e._dir_carga, minf(1.0, dt * 3.0))
			if e._estado_t <= 0:
				e.position = e._dir_carga
				p.onda(e.position, float(m.get("golpe_area", 130)), e.dano * 1.6, Color(1.0, 0.4, 0.8), "caos")
				e.spr.poner(e.spr.sprite_id, "golpe_" + lado, true)
				Sonido.efecto("caida", -6, 0.2)
				e._estado = "vuelta"
				e._estado_t = 0.6
		"apunta":
			e._estado_t -= dt
			if e._estado_t <= 0:
				p.rayo_enemigo(e.position, e._dir_carga, float(m.get("rayo_largo", 900)), float(m.get("rayo_ancho", 30)), e.dano * 1.2, "caos")
				Sonido.efecto("rayo", -6, 0.2)
				e._estado = "vuelta"
				e._estado_t = 0.6
		"vuelta":
			e._estado_t -= dt
			e.position = e.position.lerp(sentado, minf(1.0, dt * 4.0))
			if e._estado_t <= 0:
				e._estado = ""
				e.spr.poner(e.spr.sprite_id, "idle_" + lado, true)
		_:
			e.position = e.position.lerp(sentado, minf(1.0, dt * 4.0))
			e._cd -= dt
			if e._cd <= 0.0 and e.calma <= 0:
				e._cd = float(m.get("cada", 3.2)) * randf_range(0.9, 1.2) / (1.0 + 0.15 * (int(dueno._fase) - 1))
				e._alt += 1
				if int(e._alt) % 2 == 1:
					e._estado = "aviso"
					e._estado_t = 0.8
					e._dir_carga = p.jugador.position
					p.aviso_area(p.jugador.position, float(m.get("golpe_area", 130)), 0.8)
					e.spr.poner(e.spr.sprite_id, "aviso_" + lado, true)
				else:
					e._estado = "apunta"
					e._estado_t = 0.8
					e._dir_carga = (p.jugador.position - e.position).normalized()
					p.aviso_linea(e.position, e._dir_carga, float(m.get("rayo_largo", 900)), 0.8)
					e.spr.poner(e.spr.sprite_id, "laser_" + lado, true)

# ---------------------------------------------------------------- 0.19: al caer un jefe original
static func al_morir(p: Node2D, e) -> void:
	var k := str(e.d.get("jefe_id", ""))
	if k == "":
		return
	vencidos()[k] = int(vencidos().get(k, 0)) + 1
	var lineas: Array = p.get_meta("lineas_jefes", [])
	match k:
		"heraldo":
			if not bool(Datos.progreso.get("alma", false)):
				Datos.progreso["alma"] = true
				lineas.append("%s: se abre «%s»" % [str(D().get("alma", {}).get("nombre", "Alma fracturada")), str(D().modos.oculus.nombre)])
			p.hud.aviso(str(D().get("alma", {}).get("nombre", "Alma fracturada")) + "!")
		"dios":
			lineas.append(str(D().get("fin_dios", "")))
		"isa", "orion", "kolanna", "talia":
			for tt in load("res://scripts/core/libros.gd").cartel_jinete(k):   # 0.22: cartel de «Se busca»
				lineas.append("Libro: " + str(tt))
			var faltan: Array = []
			for j in D().get("jinetes", []):
				if int(vencidos().get(j, 0)) <= 0:
					faltan.append(str(D().jefes[j].nombre).split(",")[0])
			if faltan.is_empty() and int(vencidos()[k]) == 1:
				lineas.append("Has vencido a los cuatro Jinetes: ya puedes invocar al Heraldo del caos")
	if e.has_meta("manos"):
		for m in e.get_meta("manos"):
			if is_instance_valid(m) and m.vivo:
				m.set_meta("dueno", null)
	p.set_meta("lineas_jefes", lineas)

static func lineas(p: Node2D) -> Array:
	return p.get_meta("lineas_jefes", [])
