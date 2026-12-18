extends RefCounted
const Armeria := preload("res://scripts/core/armeria.gd")   # 1.0.9
## 0.3/0.4: las balas del jugador. Movimiento (búsqueda, ondas, deriva, bumerán, aceleración, mortero),
## choques por la rejilla, efectos de cada bala, pólvoras del original y reacciones entre elementos
## (aceite + fuego, agua + frío, agua + electricidad, chispa + aceite, romper lo congelado).

class Bala:
	var pos: Vector2
	var vel: Vector2
	var vel0 := 0.0
	var id: String
	var familia: String
	var nivel: int
	var dano: float
	var radio: float
	var perfora: int
	var vida: float
	var vida0: float
	var color: Color
	var golpeados: Array = []
	var datos: Dictionary
	var critico: float
	var arm := {}   # 1.0.9: bonos de la Armería del arma que la disparó (dano_critico, empuje, elemental)
	var mods: Dictionary = {}
	var mortero := false
	var origen: Vector2
	var destino: Vector2
	var t := 0.0
	var dur := 1.0
	var recorrido := 0.0
	var estela_acum := 0.0
	var vuelta := false
	var fase := 0.0
	var rafaga_vel := 1.0
	var manual := false   # 0.11: disparada con apuntado manual (la teletransportadora solo lleva así)

var p: Node2D
var balas: Array = []
var _pool: Array = []
var _cuadro := 0
var _mods_cache: Dictionary = {}
var _rng := RandomNumberGenerator.new()
const CELDA := 96.0

var _fogonazo_t := -1.0
func _init(partida: Node2D) -> void:
	p = partida
	_rng.randomize()

# ---------------------------------------------------------------- pólvoras -> modificadores
## Junta las pólvoras de una recámara en un diccionario de modificadores (con caché)
func mods_de(polvoras: Array) -> Dictionary:
	if polvoras.is_empty():
		return {}
	var clave := "|".join(polvoras)
	if _mods_cache.has(clave):
		return _mods_cache[clave]
	var m := {}
	var px := float(Datos.b("mundo", "px_por_unidad", 32))
	for pid in polvoras:
		var pd: Dictionary = Datos.polvoras.get(pid, {})
		var ef: Dictionary = pd.get("efectos", {})
		var fam := str(pd.get("familia", pid))
		for st in ef.get("stats", []):
			var c := float(st.cantidad)
			match str(st.stat):
				"critico":
					if int(st.condicion) == 2:
						m["critico_aturdido"] = float(m.get("critico_aturdido", 0.0)) + c
					else:
						m["critico"] = float(m.get("critico", 0.0)) + c
				"dano_critico": m["mult_critico"] = float(m.get("mult_critico", 1.0)) * c
				"arcos": m["arcos"] = int(m.get("arcos", 0)) + int(c)
				"distancia_arco": m["dist_arco"] = float(m.get("dist_arco", 1.0)) * c
				"duracion_miedo":
					if int(st.condicion) == 2:
						m["miedo_si_veneno"] = c
					else:
						m["miedo_dur"] = float(m.get("miedo_dur", 1.0)) * c
				"duracion_congelar": m["congelar_dur"] = float(m.get("congelar_dur", 1.0)) * minf(c, 2.0)
				"pilas_veneno": m["veneno_miedo"] = int(m.get("veneno_miedo", 0)) + int(c)
				"max_encantados": m["encanto_max"] = int(m.get("encanto_max", 0)) + int(c)
				"vida_encantados": m["encanto_vida"] = float(m.get("encanto_vida", 0.0)) + c
				"dano_encantados": m["encanto_dano"] = float(m.get("encanto_dano", 0.0)) + c
				"tiempo_invocacion": m["inv_seg"] = float(m.get("inv_seg", 0.0)) + c   # 0.23
				"vida_invocacion": m["inv_vida"] = float(m.get("inv_vida", 1.0)) * c
				"estasis": m["inv_estasis"] = true
		if ef.has("area"):
			m["area"] = maxf(float(m.get("area", 0.0)), float(ef.area.diametro) * px * 0.5)
		if ef.has("buscar"):
			m["buscar"] = {"filtro": int(ef.buscar.filtro), "rango": float(ef.buscar.rango) * px, "giro": deg_to_rad(float(ef.buscar.giro))}
		if ef.has("estela"):
			m["estela"] = fam.replace("trail-", "")
		if ef.has("velocidad"):
			m["vel"] = float(m.get("vel", 1.0)) * float(ef.velocidad)
		if ef.has("acelera"):
			m["acelera"] = ef.acelera
		if ef.has("movimiento"):
			m["mov"] = str(ef.movimiento)
		if ef.has("atraviesa"):
			m["atraviesa"] = true
		if ef.has("veneno"):
			m["veneno_pilas"] = int(m.get("veneno_pilas", 0)) + int(ef.veneno.pilas)
			if bool(ef.veneno.denso):
				m["veneno_denso"] = true
		if ef.has("rotura"):
			m["rotura_fuerza" if bool(ef.rotura.solo_fuerza) else "rotura"] = float(ef.rotura.mult)
		match fam:
			"poison-fast-poison": m["veneno_x2"] = true
			"poison-slow-poison": m["veneno_largo"] = true
			"electricity-chance-of-fire": m["chispa_fuego"] = 0.5
			"fear-amplifyAllDamage": m["miedo_amp"] = true
			"fear-amplifyPoisonDamage": m["miedo_amp_veneno"] = true
			"fear-pausepoisonexpiry": m["miedo_pausa_veneno"] = true
			"fear-reducespeed": m["miedo_lento"] = true
			"fire-mortarspew": m["fuego_propaga"] = true
			"cold-duration-01", "cold-duration": m["frio_largo"] = true
			"cold-speed-01", "cold-speed": m["frio_fuerte"] = true
			"increase-force": m["fuerza_extra"] = 25.0
			"reverseForceDirection": m["fuerza_inversa"] = true
			"damagetoforce": m["dano_a_fuerza"] = true
			"charmlevel": m["encanto_nivel"] = true
			"oil-amplifyfire": m["aceite_amp"] = true
			"oil-mortarspew": m["aceite_gotea"] = true
			"oil-reducespeed": m["aceite_lento"] = true
			"oil-slowburn": m["aceite_quema_lenta"] = true
			"telekinesisArea": m["telequinesis"] = true
			"passthrough-enemy": m["atraviesa"] = true
			# 0.23: las pólvoras que faltaban
			"addhealovertime": m["cura_tiempo"] = ef.get("cura_tiempo", {"parte": 0.5, "seg": 6.0})
			"applyinitialforce": m["inv_rueda"] = true
			"oil-grounding": m["aceite_conduce"] = true
			"removefire": m["quita_fuego"] = true
			"removepoison": m["quita_veneno"] = true
			"removefear": m["quita_frio"] = true
	_mods_cache[clave] = m
	return m

# ---------------------------------------------------------------- disparo
func disparar(pos: Vector2, dir: Vector2, id: String, arma: Dictionary, polvoras: Array = [], destino: Vector2 = Vector2.ZERO) -> void:
	if balas.size() >= p.tope_balas():
		return
	var d: Dictionary = Datos.bala_nivel(id, p.jugador.nivel_mas(id)) if p.jugador else Datos.balas.get(id, {})
	var b: Bala = _pool.pop_back() if not _pool.is_empty() else Bala.new()
	var px := float(Datos.b("mundo", "px_por_unidad", 32))
	b.mods = mods_de(polvoras)
	b.pos = pos
	var fam := Armeria.familia(str(arma.get("id", "")))   # 1.0.9: entrenamiento de la Armería
	var vel := float(d.get("velocidad", 34.0)) * px * 0.6 * float(arma.get("mult_velocidad", 1.0)) * float(b.mods.get("vel", 1.0)) * (1.0 + Armeria.bono(fam, "vel_bala"))
	b.vel0 = vel
	b.vel = dir * vel
	b.id = id
	b.familia = str(d.get("familia", id))
	b.manual = p.jugador.apuntado.length() > 0.25
	b.nivel = int(d.get("nivel", 1))
	b.dano = float(d.get("dano", 0.0)) * float(arma.get("mult_efecto", 1.0)) * (1.0 + Armeria.bono(fam, "dano"))
	if p.sobrecarga_tiro:   # 1.0.10: Tambor sobrecargado
		b.dano *= 1.15
	b.arm = {"dano_critico": Armeria.bono(fam, "dano_critico"), "empuje": Armeria.bono(fam, "empuje"), "elemental": Armeria.bono(fam, "elemental")}
	b.radio = maxf(6.0, float(d.get("tamano", 0.5)) * 16.0 * float(arma.get("mult_tamano", 1.0)))
	b.perfora = 9999 if b.mods.get("atraviesa", false) else int(d.get("perfora", 0))
	var alcance := float(arma.get("alcance", 11.0)) * px * 1.35
	b.vida = alcance * 1.15 / maxf(vel * (0.5 if b.mods.has("acelera") else 1.0), 30.0)
	if b.mods.get("mov", "") == "bumeran":
		b.vida *= 2.0
	b.vida0 = b.vida
	b.color = Datos.color_familia(b.familia)
	b.datos = d
	b.critico = float(d.get("critico", 0.0)) + float(b.mods.get("critico", 0.0)) + Armeria.bono(fam, "critico")
	b.golpeados.clear()
	b.mortero = bool(arma.get("mortero", false)) and destino != Vector2.ZERO
	b.recorrido = 0.0
	b.estela_acum = 0.0
	b.vuelta = false
	b.fase = _rng.randf() * TAU
	if b.mortero:
		b.origen = pos
		b.destino = destino + Vector2(_rng.randf_range(-20, 20), _rng.randf_range(-20, 20))
		b.t = 0.0
		b.dur = clampf(pos.distance_to(destino) / maxf(vel, 1.0) * 1.6, 0.45, 1.3)
		b.radio = maxf(b.radio, 10.0)
	balas.append(b)
	_limpiar_jugador(b.mods)   # 0.23: pólvoras apagafuegos, antídoto y de valor
	var sonido := str(Datos.mejoras.get("familias", {}).get(b.familia, {}).get("sonido", "disparo"))
	Sonido.disparo(str(arma.get("id", "pistol")), sonido)   # 0.10: disparo del original según arma y elemento
	if p.efx and p.tiempo - _fogonazo_t > 0.04:   # 0.10.2: fogonazo del original (uno por disparo)
		_fogonazo_t = p.tiempo
		p.efx.lanzar(b.familia, "Muzzle", b.nivel, pos, dir.angle(), 0.75)

# ---------------------------------------------------------------- movimiento y choques
func _choque(b: Bala) -> Node2D:
	var alc: float = b.radio + 50.0
	var x0 := int(floor((b.pos.x - alc) / CELDA))
	var x1 := int(floor((b.pos.x + alc) / CELDA))
	var y0 := int(floor((b.pos.y - alc + 40.0) / CELDA))
	var y1 := int(floor((b.pos.y + alc + 40.0) / CELDA))
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			var c = p._grid.get(p._celda(x, y))
			if c == null:
				continue
			for e in c:
				var r: float = b.radio + e.radio
				var dx: float = e.position.x - b.pos.x
				var dy: float = e.position.y - e.radio * 0.8 - b.pos.y
				if dx * dx + dy * dy <= r * r and e.vivo and e.encantado <= 0 and not b.golpeados.has(e):
					return e
	return null

func _limpiar_jugador(m: Dictionary) -> void:
	var j = p.jugador
	if j == null:
		return
	if m.get("quita_fuego", false):
		j.quema_t = 0.0
	if m.get("quita_veneno", false):
		j.veneno_pilas = 0
		j.veneno_t = 0.0
	if m.get("quita_frio", false):
		j.frio_t = 0.0
		j.congelado_t = 0.0

static func es_caos(e: Node2D) -> bool:
	return str(e.elemento) == "caos" or bool(e.d.get("grieta", false)) or bool(e.d.get("heraldo", false)) or bool(e.d.get("evento_caos", false))

## 0.23: la bala o estela de orden borra el Caos del suelo (charcos de baba y zonas de Caos)
func _limpiar_caos(pos: Vector2, r: float) -> void:
	for z in p.zonas:
		if str(z.get("tipo", "")) == "peligro" and str(z.get("elemento", "")) == "caos" and pos.distance_to(z.pos) < r + float(z.r):
			z.t = float(z.dur)

func _cumple_filtro(e: Node2D, filtro: int) -> bool:
	match filtro:
		7: return es_caos(e)   # 0.23: búsqueda de caos
		1: return e.congelado > 0
		2: return e.estasis > 0
		3: return e.quema > 0
		4: return e.mojado > 0
		5: return e.veneno > 0
	return true

func mover(dt: float) -> void:
	var w := 0
	_cuadro += 1
	var mitad := dt < 1.0 / 40.0
	for i in balas.size():
		var b: Bala = balas[i]
		var viva := true
		if b.mortero:
			b.t += dt
			var k := clampf(b.t / b.dur, 0.0, 1.0)
			b.pos = b.origen.lerp(b.destino, k) + Vector2(0, -sin(k * PI) * 160.0)
			if k >= 1.0:
				_explosion_mortero(b)
				viva = false
		else:
			_mover_una(b, dt)
			b.vida -= dt
			if b.vida <= 0:
				_al_final(b)
				viva = false
			elif not mitad or (i + _cuadro) % 2 == 0:
				var e := _choque(b)
				while e != null:
					b.golpeados.append(e)
					impacto(b, e)
					if b.mods.get("mov", "") == "bumeran":
						b.vuelta = true
					if b.perfora <= 0:
						viva = false
						break
					b.perfora -= 1
					e = _choque(b)
		if viva:
			balas[w] = b
			w += 1
		else:
			if b.manual and b.familia == "teleport":   # 0.11: te lleva a donde cae
				p.teletransportar(b.pos)
			b.datos = {}
			_pool.append(b)
	balas.resize(w)

func _mover_una(b: Bala, dt: float) -> void:
	var m: Dictionary = b.mods
	if not m.is_empty():
		var vel := b.vel0
		if m.has("acelera"):
			var k := 1.0 - b.vida / maxf(b.vida0, 0.01)
			vel = b.vel0 * lerpf(float(m.acelera[0]), float(m.acelera[1]), k)
			vel = maxf(vel, 30.0)
		var dir := b.vel.normalized()
		if m.has("buscar"):
			var bs: Dictionary = m.buscar
			var mejor: Node2D = null
			var md := float(bs.rango) * float(bs.rango)
			for e in p.vecinos(b.pos, float(bs.rango)):
				if e.vivo and e.encantado <= 0 and not b.golpeados.has(e) and _cumple_filtro(e, int(bs.filtro)):
					var dd: float = e.position.distance_squared_to(b.pos)
					if dd < md:
						md = dd
						mejor = e
			if mejor:
				var quiere: Vector2 = (mejor.position + Vector2(0, -mejor.radio * 0.8) - b.pos).normalized()
				dir = dir.rotated(clampf(dir.angle_to(quiere), -float(bs.giro) * dt, float(bs.giro) * dt))
		match str(m.get("mov", "")):
			"ondas":
				b.fase += dt * TAU * 1.5
				b.pos += dir.orthogonal() * cos(b.fase) * 90.0 * dt
			"deriva":
				dir = dir.rotated(_rng.randf_range(-1.0, 1.0) * dt * 2.5)
			"bumeran":
				if b.vida < b.vida0 * 0.5:
					b.vuelta = true
				if b.vuelta:
					var hacia: Vector2 = (p.jugador.position + Vector2(0, -30) - b.pos)
					dir = dir.lerp(hacia.normalized(), minf(1.0, dt * 6.0)).normalized()
					if hacia.length() < 30:
						b.vida = 0.0
		b.vel = dir * vel
	var paso := b.vel * dt
	b.pos += paso
	b.recorrido += paso.length()
	if b.mods.has("estela"):
		b.estela_acum += paso.length()
		if b.estela_acum >= 34.0 and p.zonas.size() < 140:
			b.estela_acum = 0.0
			p.zonas.append({"pos": b.pos, "r": 26.0, "t": 0.0, "dur": 1.6, "tipo": "estela", "elemento": str(b.mods.estela), "cada": 0.4, "acum": 0.0, "color": _color_estela(str(b.mods.estela))})

func _color_estela(e: String) -> Color:
	if e == "order":
		return Color(1.0, 0.92, 0.6, 0.35)
	if e == "summon-ground":
		return Color(0.55, 0.42, 0.28, 0.4)
	match e:
		"fire": return Color(1.0, 0.45, 0.1, 0.35)
		"cold": return Color(0.6, 0.9, 1.0, 0.35)
		"lightning": return Color(1.0, 0.95, 0.4, 0.35)
		"oil": return Color(0.25, 0.2, 0.12, 0.45)
		"poison": return Color(0.45, 0.85, 0.2, 0.35)
		"water": return Color(0.3, 0.6, 1.0, 0.35)
	return Color(1, 1, 1, 0.3)

## Lo que deja una estela cuando un enemigo la pisa
func efecto_estela(e: Node2D, elemento: String) -> void:
	match elemento:
		"fire": prender(e, 12.0, 1, null)
		"cold": enfriar(e, 0.12, null)
		"lightning":
			e.herir(10.0 * p.mult_elemento("electrico") * (2.0 if e.mojado > 0 else 1.0), Vector2.ZERO, "spark")
			if e.aceite > 0:
				prender(e, 10.0, 1, null)
		"oil": e.aceite = maxf(e.aceite, 6.0)
		"poison":
			e.veneno = mini(70, e.veneno + 1)
			e.veneno_t = maxf(e.veneno_t, 1.0)
		"water":
			e.mojado = maxf(e.mojado, 6.0)
			e.quema = 0.0
		"order":   # 0.23: rastro de orden: daña al Caos
			if es_caos(e):
				e.herir(14.0 * p.mult_elemento("orden"), Vector2.ZERO, "repair")
		"summon-ground":   # 0.23: rastro de tierra: frena
			e.barro = maxf(e.barro, 1.0)

func _al_final(b: Bala) -> void:
	var ef: Dictionary = b.datos.get("efectos", {})
	if ef.has("invocar") or b.familia == "lightning":
		efectos_en_punto(b, b.pos)

func _explosion_mortero(b: Bala) -> void:
	# la varita cañón cae en el sitio y explota (más grande con la pólvora de área)
	var r := 60.0 + float(b.mods.get("area", 0.0)) * 0.5
	p.zonas.append({"pos": b.destino, "r": r, "t": 0.0, "dur": 0.35, "tipo": "destello", "color": Color(b.color, 0.55)})
	if p.efx:
		p.efx.lanzar(b.familia, "Hit", b.nivel, b.destino, 0.0, 1.2)
	Sonido.efecto("golpe", -8, 0.1)
	var golpeo := false
	for e in p.vecinos(b.destino, r):
		if e.vivo and e.encantado <= 0:
			b.pos = e.position + Vector2(0, -e.radio * 0.8)
			impacto(b, e, 1.0, true)
			golpeo = true
	if not golpeo:
		efectos_en_punto(b, b.destino)

# ---------------------------------------------------------------- impacto
func impacto(b: Bala, e: Node2D, factor: float = 1.0, secundario: bool = false) -> void:
	if not secundario and p.efx:   # 0.10.2: impacto del original
		p.efx.lanzar(b.familia, "Hit", b.nivel, e.position + Vector2(0, -e.radio * 0.7), b.vel.angle() if b.vel != Vector2.ZERO else 0.0, 0.8)
	var ef: Dictionary = b.datos.get("efectos", {})
	var m: Dictionary = b.mods
	var dano := b.dano * factor
	var crit := b.critico + (float(m.get("critico_aturdido", 0.0)) if e.aturdido > 0 else 0.0)
	var es_critico := crit > 0 and _rng.randf() < crit
	if es_critico:
		dano *= (float(b.datos.get("mult_critico", 1.5)) + float(b.arm.get("dano_critico", 0.0))) * float(m.get("mult_critico", 1.0))
	var emp := Vector2.ZERO
	var dir: Vector2 = b.vel.normalized() if b.vel != Vector2.ZERO else (e.position - p.jugador.position).normalized()
	var fuerza := 0.0
	if b.familia == "repair":
		dano *= p.mult_elemento("orden")   # 0.6: encantamiento de daño de balas de orden
		if es_caos(e):
			dano *= float(Datos.b("efectos", "orden_vs_caos", 3.0))   # 0.23: inflige grandes daños al caos
		_limpiar_caos(e.position, 80.0)
	if ef.has("fuerza"):
		dano *= p.mult_elemento("fuerza")
		fuerza = float(ef.fuerza.velocidad)
	fuerza += float(m.get("fuerza_extra", 0.0))
	if m.get("dano_a_fuerza", false):
		fuerza += clampf(dano / 150.0, 0.2, 1.0) * 35.0
		dano = 0.0
	if fuerza > 0:
		emp = dir * fuerza * 14.0 * p.mult_elemento("fuerza")
		if m.get("fuerza_inversa", false):
			emp = -emp
	elif b.familia != "lightning":
		emp = dir * 40.0
	emp *= 1.0 + float(b.arm.get("empuje", 0.0))   # 1.0.9
	var elem := 1.0 + float(b.arm.get("elemental", 0.0))
	# romper lo congelado: la fuerza (o daño suficiente) parte el bloque de hielo
	if e.congelado > 0:
		e.dano_hielo += dano
		if fuerza > 0 or e.dano_hielo >= 100.0:
			romper(e, b, fuerza > 0)
	if ef.has("fuego"):
		dano *= p.mult_elemento("fuego") * elem
		prender(e, b.dano * float(Datos.b("efectos", "quemadura_parte", 0.35)) * (1.0 + 0.5 * (int(ef.fuego.nivel) - 1)), int(ef.fuego.nivel), m)
	if ef.has("temperatura") and float(ef.temperatura.potencia) < 0:
		dano *= p.mult_elemento("frio") * elem
		enfriar(e, float(Datos.b("efectos", "frio_por_golpe", 0.18)) * (1.0 + 0.15 * (b.nivel - 1)), m)
	if ef.has("veneno"):
		dano *= p.mult_elemento("veneno") * elem
		var pilas := int(ef.veneno.pilas) * b.nivel + int(m.get("veneno_pilas", 0))
		if m.get("veneno_denso", false) and b.familia != "":
			pilas += 1
		if m.get("veneno_x2", false):
			pilas *= 2
		if e.miedo > 0:
			pilas += int(m.get("veneno_miedo", 0))
		envenenar(e, maxi(1, pilas), int(ef.veneno.max), m)
	if ef.has("remate_veneno"):
		_remate(e, ef.remate_veneno)
	if ef.has("estasis"):
		e.estasis = float(ef.estasis.frames) / 60.0 * (0.4 if e.jefe else 1.0)
	if ef.has("miedo") and not e.jefe:
		var dur := float(ef.miedo.frames) / 60.0 * float(m.get("miedo_dur", 1.0))
		if e.veneno > 0:
			dur *= float(m.get("miedo_si_veneno", 1.0))
		e.miedo = dur
		_marcar(e, m, ["miedo_amp", "miedo_amp_veneno", "miedo_pausa_veneno", "miedo_lento"])
	if ef.has("aturdir") and _rng.randf() < float(ef.aturdir.prob):
		e.aturdido = float(ef.aturdir.seg) * (0.15 if e.jefe else 0.5)
	if ef.has("calma"):
		e.calma = float(ef.calma.frames) / 60.0 * (0.25 if e.jefe else 1.0)
	if ef.has("congelar") and not e.jefe:
		congelar(e, float(ef.congelar.frames) / 60.0 * float(m.get("congelar_dur", 1.0)))
	if ef.has("aceite"):
		e.aceite = 8.0
		_marcar(e, m, ["aceite_amp", "aceite_gotea", "aceite_lento", "aceite_quema_lenta"])
	if ef.has("agua"):
		mojar(e)
	if ef.has("encanto") and e.jefe and e.d.has("jefe_id") and p.has_method("encantar_jinete"):   # 0.20: encantar a un Jinete
		if load("res://scripts/core/historia.gd").intentar_encanto(e):
			p.encantar_jinete(e)
	if ef.has("encanto") and not e.jefe and not e.elite:
		var tope := int(ef.encanto.max) + b.nivel - 1 + int(m.get("encanto_max", 0))
		if p._encantados < tope:
			e.encantado = float(Datos.b("efectos", "encanto_seg", 14.0)) * b.nivel * (1.5 if m.get("encanto_nivel", false) else 1.0) * _ratio(ef.encanto, "potencia")
			e.encanto_dano = 1.0 + float(m.get("encanto_dano", 0.0))
			e.vida = minf(e.vida_max * (1.0 + float(m.get("encanto_vida", 0.0))), e.vida + e.vida_max * float(m.get("encanto_vida", 0.0)))
			p._encantados += 1
	if ef.has("curar") and b.familia == "life":   # 0.23: la bala curativa te cura a ti una parte
		var cura: float = float(ef.curar.cantidad) * float(Datos.b("efectos", "curativa_parte", 0.08)) * p.mult_elemento("vida")
		p.jugador.curar(cura)
		if m.has("cura_tiempo"):
			p.jugador.cura_progresiva(cura * float(m.cura_tiempo.parte) * 4.0, float(m.cura_tiempo.seg))
	if ef.has("resucitar") and not e.jefe and not e.elite and e.vida <= e.vida_max * float(Datos.b("efectos", "reanimar_vida", 0.25)):   # 0.23
		e.encantado = float(Datos.b("efectos", "reanimar_seg", 20.0)) * b.nivel
		e.encanto_dano = 1.0
		e.vida = e.vida_max * float(ef.resucitar.vida)
		p._encantados += 1
		p.onda(e.position, 50.0, 0.0, Color(1.0, 0.95, 0.6))
		dano = 0.0
	if m.get("aceite_conduce", false) and e.aceite > 0:   # 0.23: aceite conductor
		dano += 12.0 * p.mult_elemento("electrico") * elem
		cadena(e, b, {"dano": 18.0, "distancia": 4.0, "mojado": 1.0, "saltos": 2})
	if ef.has("arco") and b.familia != "lightning":
		dano += float(ef.arco.dano) * 0.35 * p.mult_elemento("electrico") * (float(ef.arco.mojado) if e.mojado > 0 else 1.0) * elem
		cadena(e, b, ef.arco)
	if m.get("telequinesis", false):
		p.atraer_gemas(e.position, 160.0)
	# daño amplificado por estados (pólvoras de miedo)
	if e.miedo > 0 and e.marcas.get("miedo_amp", false):
		dano *= 1.25
	if dano > 0 or emp != Vector2.ZERO:
		e.herir(dano, emp, b.familia, true, es_critico)
	if not secundario:
		if m.has("area"):
			_area(b, e.position, float(m.area), e)
		efectos_en_punto(b, e.position)

## 0.5: cuánto sube un número con el nivel «+» (potencia del «+» / potencia base del original)
static func _ratio(ef: Dictionary, k: String) -> float:
	var v0 := float(ef.get(k + "0", 0.0))
	return float(ef.get(k, 1.0)) / v0 if v0 > 0.0 else 1.0

func _marcar(e: Node2D, m: Dictionary, claves: Array) -> void:
	for k in claves:
		if m.get(k, false):
			e.marcas[k] = true

func _area(b: Bala, pos: Vector2, r: float, excluir: Node2D) -> void:
	p.zonas.append({"pos": pos, "r": r, "t": 0.0, "dur": 0.3, "tipo": "destello", "color": Color(b.color, 0.45)})
	for e in p.vecinos(pos, r):
		if e != excluir and e.vivo and e.encantado <= 0:
			impacto(b, e, 0.6, true)

func efectos_en_punto(b: Bala, pos: Vector2) -> void:
	var ef: Dictionary = b.datos.get("efectos", {})
	if b.familia == "lightning" and ef.has("arco"):
		var r := float(Datos.b("efectos", "relampago_radio", 70))
		for e in p.vecinos(pos, r):
			if e.vivo and e.encantado <= 0:
				e.herir(float(ef.arco.dano) * p.mult_elemento("electrico") * (float(ef.arco.mojado) if e.mojado > 0 else 1.0), Vector2.ZERO, "lightning")
				e.aturdido = maxf(e.aturdido, 0.25)
				if e.aceite > 0:
					prender(e, 15.0, 1, null)
				if e.mojado > 0:
					_conducir_agua(e, float(ef.arco.dano) * 0.5)
		p.rayos.append([pos + Vector2(_rng.randf_range(-30, 30), -520), pos, 0.25, Color(0.75, 0.85, 1.0)])
		p.zonas.append({"pos": pos, "r": r, "t": 0.0, "dur": 0.3, "tipo": "destello", "color": Color(0.7, 0.8, 1.0, 0.5)})
		Sonido.efecto("rayo", -6, 0.15)
		b.datos = {}
	elif ef.has("charco_veneno") and p.zonas.size() < 80:
		p.zonas.append({"pos": pos, "r": 38.0 + 6.0 * b.nivel, "t": 0.0, "dur": 3.0, "tipo": "charco", "pilas": 1, "cada": 0.5, "acum": 0.0, "color": Color(0.45, 0.85, 0.2, 0.3)})
	elif ef.has("invocar"):
		var dir: Vector2 = b.vel.normalized()
		var n0: int = p.zonas.size()
		match str(ef.invocar.que):
			"ground":   # 0.23: losa de suelo: frena a quien la pisa y tapa los abismos (0.23.1)
				p.zonas.append({"pos": pos, "r": 70.0, "t": 0.0, "dur": float(Datos.b("efectos", "suelo_seg", 8.0)), "tipo": "barro", "cada": 0.25, "acum": 0.0, "color": Color(0.55, 0.42, 0.28, 0.45)})
			"thornbush":
				p.zonas.append({"pos": pos, "r": float(Datos.b("efectos", "espinas_radio", 60)), "t": 0.0, "dur": float(Datos.b("efectos", "espinas_seg", 6.0)), "tipo": "espinas", "dano": float(Datos.b("efectos", "espinas_dano", 25)), "cada": 0.5, "acum": 0.0, "color": Color(0.3, 0.75, 0.35, 0.35)})
			"boulder":
				# pedrusco: bloquea a los enemigos y se deteriora poco a poco
				p.zonas.append({"pos": pos, "r": 42.0, "t": 0.0, "dur": 7.0, "tipo": "roca", "dano": 0.0, "cada": 0.5, "acum": 0.0, "color": Color(0.55, 0.48, 0.4)})
			"icewall":
				p.zonas.append({"pos": pos, "dir": dir.orthogonal(), "largo": 190.0, "r": 26.0, "t": 0.0, "dur": 5.0, "tipo": "hielo", "cada": 0.3, "acum": 0.0, "color": Color(0.7, 0.92, 1.0)})
			"metal-sphere":
				p.zonas.append({"pos": pos, "vel": dir * 260.0, "r": 26.0, "t": 0.0, "dur": 6.0, "tipo": "esfera", "dano": 45.0, "cada": 0.0, "acum": 0.0, "golpes": {}, "color": Color(0.62, 0.66, 0.72)})
		# 0.23: pólvoras de invocación (duración, salud, estasis e inercia)
		var m: Dictionary = b.mods
		for i in range(n0, p.zonas.size()):
			var z: Dictionary = p.zonas[i]
			z.dur = (float(z.dur) + float(m.get("inv_seg", 0.0))) * float(m.get("inv_vida", 1.0)) * (1.5 if m.get("inv_estasis", false) else 1.0)
			if z.has("dano"):
				z.dano = float(z.dano) * float(m.get("inv_vida", 1.0))
			if m.get("inv_rueda", false) and str(z.tipo) in ["roca", "esfera"]:
				z["vel"] = dir * 200.0 if not z.has("vel") else z.vel * 1.4
				if str(z.tipo) == "roca":
					z["rueda"] = true
		b.datos = {}

# ---------------------------------------------------------------- estados y reacciones
func prender(e: Node2D, dps: float, _nivel: int, m) -> void:
	if e.congelado > 0:
		e.congelado = 0.0   # el fuego descongela
	e.frio = 0.0
	if e.mojado > 0:
		e.mojado = maxf(0.0, e.mojado - 3.0)
		return              # el agua apaga el fuego
	var dur := float(Datos.b("efectos", "quemadura_seg", 3.0))
	if e.aceite > 0:
		dps *= 2.0
		if e.marcas.get("aceite_amp", false):
			dps *= 1.5
		if e.marcas.get("aceite_quema_lenta", false):
			dur *= 1.5
		# aceite + fuego: el fuego salta a los enemigos aceitados de alrededor
		if e.quema <= 0:
			for o in p.vecinos(e.position, 90.0):
				if o != e and o.vivo and o.aceite > 0 and o.quema <= 0:
					o.quema = dur
					o.quema_dps = maxf(o.quema_dps, dps * 0.8)
	e.quema = maxf(e.quema, dur)
	e.quema_dps = maxf(e.quema_dps if e.quema > 0 else 0.0, dps)
	if m != null and m.get("fuego_propaga", false):
		e.marcas["fuego_propaga"] = true

func enfriar(e: Node2D, cant: float, m) -> void:
	e.quema = 0.0
	var fm := float(Datos.b("efectos", "frio_max", 0.6)) * (1.2 if m != null and m.get("frio_fuerte", false) else 1.0)
	e.frio = minf(fm, e.frio + cant)
	e.frio_t = 6.0 if m != null and m.get("frio_largo", false) else 3.0
	# agua + frío: lo mojado se congela al momento
	if e.mojado > 0 and not e.jefe:
		congelar(e, float(Datos.b("efectos", "congelar_seg", 1.5)))
		e.mojado = 0.0
	elif e.frio >= fm and not e.jefe:
		congelar(e, float(Datos.b("efectos", "congelar_seg", 1.5)))
		e.frio = fm * 0.5

func congelar(e: Node2D, seg: float) -> void:
	if e.congelado <= 0:
		e.dano_hielo = 0.0
	e.congelado = maxf(e.congelado, seg)
	e.quema = 0.0

func mojar(e: Node2D) -> void:
	e.mojado = 8.0
	e.quema = 0.0
	if e.frio > 0.2 and not e.jefe:
		congelar(e, float(Datos.b("efectos", "congelar_seg", 1.5)))

func envenenar(e: Node2D, pilas: int, maximo: int, m) -> void:
	e.veneno = mini(maxi(maximo, 1), e.veneno + pilas)
	e.veneno_t = float(Datos.b("efectos", "veneno_seg", 4.0)) / 4.0 * (1.6 if m != null and m.get("veneno_largo", false) else (0.6 if m != null and m.get("veneno_x2", false) else 1.0))

## Romper un bloque de hielo: daño de rotura y 3 esquirlas a los de alrededor (pólvoras de taladro de hielo)
func romper(e: Node2D, b: Bala, con_fuerza: bool) -> void:
	e.congelado = 0.0
	var dano := float(b.datos.get("efectos", {}).get("congelar", {}).get("rotura", 50.0)) * float(b.mods.get("rotura", 1.0))
	if con_fuerza:
		dano *= 1.0 + float(b.mods.get("rotura_fuerza", 0.0))
	e.herir(dano, Vector2.ZERO, "freeze", true)
	var objetivos: Array = p.vecinos(e.position, 9.0 * 32.0 * 0.6)
	var n := 0
	for o in objetivos:
		if o != e and o.vivo and o.encantado <= 0 and n < 3:
			o.herir(dano * 0.5, Vector2.ZERO, "freeze", true)
			p.rayos.append([e.position + Vector2(0, -20), o.position + Vector2(0, -20), 0.15, Color(0.8, 0.95, 1.0)])
			n += 1
	p.zonas.append({"pos": e.position, "r": 50.0, "t": 0.0, "dur": 0.3, "tipo": "destello", "color": Color(0.8, 0.95, 1.0, 0.55)})

## La electricidad corre por el agua a los enemigos mojados de alrededor
func _conducir_agua(desde: Node2D, dano: float) -> void:
	for o in p.vecinos(desde.position, 5.0 * 32.0):
		if o != desde and o.vivo and o.mojado > 0 and o.encantado <= 0:
			o.herir(dano, Vector2.ZERO, "spark")
			p.rayos.append([desde.position + Vector2(0, -20), o.position + Vector2(0, -20), 0.12, Color(0.5, 0.8, 1.0)])

func _remate(e: Node2D, r: Dictionary) -> void:
	var pilas: int = e.veneno
	if pilas <= 0:
		return
	e.veneno = 0
	match int(r.tipo):
		0:  # bala infecciosa: daño por dosis consumida
			e.herir(pilas * float(r.cantidad) * p.mult_elemento("veneno"), Vector2.ZERO, "poison")
		1:  # bala del delirio: aturde según las dosis
			e.aturdido = maxf(e.aturdido, pilas * float(r.cantidad) * (0.3 if e.jefe else 1.0))
		2:  # aliento tóxico: nube de veneno desde el objetivo
			p.zonas.append({"pos": e.position, "r": 70.0 + pilas * 2.0, "t": 0.0, "dur": 4.0, "tipo": "charco", "pilas": maxi(1, int(pilas * float(r.cantidad))), "cada": 0.5, "acum": 0.0, "color": Color(0.6, 0.9, 0.3, 0.3)})

func cadena(desde: Node2D, b: Bala, arco: Dictionary) -> void:
	var m: Dictionary = b.mods
	var saltos := int(arco.saltos) + b.nivel - 1 + int(m.get("arcos", 0))
	var actual := desde
	var tocados: Array = [desde]
	var px := float(Datos.b("mundo", "px_por_unidad", 32))
	var dist := float(arco.distancia) * px * float(m.get("dist_arco", 1.0))
	for i in saltos:
		var mejor: Node2D = null
		var md := INF
		for e in p.vecinos(actual.position, dist):
			if tocados.has(e) or not e.vivo or e.encantado > 0:
				continue
			var dd: float = e.position.distance_squared_to(actual.position)
			if dd < md:
				md = dd
				mejor = e
		if mejor == null:
			break
		p.rayos.append([actual.position + Vector2(0, -20), mejor.position + Vector2(0, -20), 0.15, Color(1.0, 0.95, 0.5)])
		mejor.herir(float(arco.dano) * p.mult_elemento("electrico") * (float(arco.mojado) if mejor.mojado > 0 else 1.0), Vector2.ZERO, "spark")
		if mejor.aceite > 0 or _rng.randf() < float(m.get("chispa_fuego", 0.0)):
			prender(mejor, 12.0, 1, null)
		tocados.append(mejor)
		actual = mejor
