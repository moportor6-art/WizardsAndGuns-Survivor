extends Node2D
## Partida survivor de 30 minutos en el Imperium: oleadas, jefes en los minutos 10, 20 y 30, balas del tambor y sus efectos.

const Animado := preload("res://scripts/juego/animado.gd")
const Jugador := preload("res://scripts/juego/jugador.gd")
const Enemigo := preload("res://scripts/juego/enemigo.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Mejora := preload("res://scripts/ui/mejora.gd")
const Fin := preload("res://scripts/ui/fin.gd")

class Bala:
	var pos: Vector2
	var vel: Vector2
	var id: String
	var familia: String
	var nivel: int
	var dano: float
	var radio: float
	var perfora: int
	var vida: float
	var color: Color
	var golpeados: Array = []
	var datos: Dictionary
	var critico: float

class BalaEnemiga:
	var pos: Vector2
	var vel: Vector2
	var dano: float
	var vida: float
	var radio: float
	var color: Color
	var bomba := false
	var destino: Vector2
	var origen: Vector2
	var t := 0.0
	var dur := 1.0
	var area := 60.0

var jugador: Jugador
var camara: Camera2D
var hud: Hud
var capa: Node2D          # dibujo por lotes: balas, gemas, zonas, números
var entidades: Node2D     # orden por Y
var suelo: TextureRect
var decor: Node2D

var enemigos: Array = []
var balas: Array = []
var balas_enemigas: Array = []
var gemas: Array = []        # [pos, valor, tipo] tipo 0 experiencia / 1 oro / 2 vida
var zonas: Array = []        # {pos, r, t, dur, tipo, dano, color, cada, acum}
var avisos: Array = []       # {pos, r, t, dur, linea, dir, largo}
var numeros: Array = []      # [pos, texto, t, color]
var rayos: Array = []        # [desde, hasta, t, color]
var _grid: Dictionary = {}
const CELDA := 96.0

var tiempo := 0.0
var bajas := 0
var oro := 0
var nivel := 1
var experiencia := 0.0
var exp_sig := 6.0
var dano_total := 0.0
var en_pausa := false
var terminada := false
var victoria := false
var entrada_tactil := Vector2.ZERO
var mejoras_pendientes := 0
var jefe_actual: Node2D = null
var _jefes_hechos: Array = []
var _oleada_t: Array = []
var _decor_hechas: Dictionary = {}
var _tex_suelo: Texture2D
var _encantados := 0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	suelo = TextureRect.new()
	_tex_suelo = Datos.textura("res://assets/suelo/cobblestone-01.png")
	suelo.texture = _tex_suelo
	suelo.stretch_mode = TextureRect.STRETCH_TILE
	suelo.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	suelo.modulate = Color(2.1, 1.95, 1.85)
	suelo.size = Vector2(4096, 4096)
	suelo.z_index = -10
	add_child(suelo)
	decor = Node2D.new()
	decor.y_sort_enabled = true
	add_child(decor)
	entidades = Node2D.new()
	entidades.y_sort_enabled = true
	add_child(entidades)
	capa = Node2D.new()
	capa.z_index = 5
	capa.draw.connect(_dibujar)
	add_child(capa)
	jugador = Jugador.new()
	jugador.iniciar(self)
	entidades.add_child(jugador)
	camara = Camera2D.new()
	camara.zoom = Vector2.ONE * 0.85
	camara.position_smoothing_enabled = true
	camara.position_smoothing_speed = 9.0
	add_child(camara)
	camara.make_current()
	for o in Datos.oleadas:
		_oleada_t.append(randf() * float(o.cada))
	exp_sig = float(Datos.b("survivor", "exp_base", 6))
	hud = Hud.new()
	hud.partida = self
	add_child(hud)
	Sonido.musica("imperium")

func minuto() -> float:
	return tiempo / 60.0

func _process(dt: float) -> void:
	if en_pausa or terminada:
		capa.queue_redraw()
		return
	dt = minf(dt, 1.0 / 20.0)
	tiempo += dt
	var entrada := entrada_tactil
	if entrada == Vector2.ZERO:
		entrada = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	jugador.paso(dt, entrada)
	camara.position = jugador.position
	_mover_suelo()
	_aparecer(dt)
	_reubicar(dt)
	_rehacer_grid()
	_separar(dt)
	var n := enemigos.size()
	for i in n:
		var e = enemigos[i]
		if not e.quitado:
			e.paso(dt)
	if _hay_quitados:
		_hay_quitados = false
		enemigos = enemigos.filter(func(x): return not x.quitado)
	_mover_balas(dt)
	_mover_balas_enemigas(dt)
	_mover_zonas(dt)
	_gemas(dt)
	_efimeros(dt)
	capa.queue_redraw()
	if not jugador.vivo and not terminada:
		_terminar(false)
	elif mejoras_pendientes > 0 and not en_pausa:
		_abrir_mejora()

# ---------------------------------------------------------------- mundo
func _mover_suelo() -> void:
	var t := 512.0
	suelo.position = Vector2(floor((jugador.position.x - 2048) / t) * t, floor((jugador.position.y - 2048) / t) * t)
	# decorado del Imperium por trozos alrededor del jugador (estatuas, pilares y escombros originales)
	var cx := int(floor(jugador.position.x / 900.0))
	var cy := int(floor(jugador.position.y / 900.0))
	for x in range(cx - 1, cx + 2):
		for y in range(cy - 1, cy + 2):
			var k := Vector2i(x, y)
			if not _decor_hechas.has(k):
				_decor_hechas[k] = true
				_poner_decor(k)

const DECOR := ["statue-broken", "godsmarble-pillar-01", "statue-magus", "statue-solus", "statue-alchemi", "foliage-rubble-1", "foliage-rubble-2", "foliage-rubble-3", "foliage-rubble-4", "foliage-rubble-5"]
func _poner_decor(k: Vector2i) -> void:
	if not bool(Opciones.v.get("decorado", true)):
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash(k)
	var n := r.randi_range(1, 4)
	for i in n:
		var nombre: String = DECOR[r.randi_range(0, DECOR.size() - 1)]
		var s := Sprite2D.new()
		s.texture = Datos.textura("res://assets/decor/%s.png" % nombre)
		s.position = Vector2(k) * 900.0 + Vector2(r.randf_range(60, 840), r.randf_range(60, 840))
		if s.position.distance_to(Vector2.ZERO) < 260:
			s.free()
			continue
		s.centered = true
		s.offset = Vector2(0, -s.texture.get_height() * 0.45)
		var esc := 0.45 if nombre.begins_with("foliage") else r.randf_range(0.55, 0.75)
		s.scale = Vector2.ONE * esc
		s.flip_h = r.randf() < 0.5
		if nombre.begins_with("foliage"):
			s.modulate = Color(0.75, 0.62, 0.72)
			s.z_index = -5
			decor.add_child(s)
		else:
			entidades.add_child(s)

func _aparecer(dt: float) -> void:
	var m := minuto()
	# jefes
	for j in Datos.jefes:
		var mj := float(j.minuto)
		if m >= mj and not _jefes_hechos.has(mj):
			_jefes_hechos.append(mj)
			var e := aparecer(str(j.base), _punto_borde(), j)
			if not bool(j.get("elite", false)):
				jefe_actual = e
				Sonido.musica("jefe")
			hud.aviso("¡%s!" % str(j.nombre))
	if enemigos.size() >= int(Datos.b("mundo", "tope_enemigos", 220)):
		return
	var limite := float(Datos.b("mundo", "duracion_min", 30))
	for i in Datos.oleadas.size():
		var o: Dictionary = Datos.oleadas[i]
		if m < float(o.desde) or m > float(o.hasta) + (999.0 if m >= limite else 0.0):
			continue
		_oleada_t[i] -= dt
		if _oleada_t[i] > 0:
			continue
		# la frecuencia sube con el tiempo
		_oleada_t[i] = float(o.cada) / (1.0 + m * 0.045)
		var tipos: Dictionary = o.tipos
		var total := 0
		for k in tipos:
			total += int(tipos[k])
		var base := _punto_borde()
		for g in int(o.grupo) + int(m / 8.0):
			var r := _rng.randi_range(1, total)
			var elegido := ""
			for k in tipos:
				r -= int(tipos[k])
				if r <= 0:
					elegido = k
					break
			aparecer(elegido, base + Vector2(_rng.randf_range(-70, 70), _rng.randf_range(-70, 70)))

## Los enemigos que se quedan muy atrás vuelven a aparecer por delante (como en los survivor), así no se acumulan lejos
var _reubicar_t := 0.0
func _reubicar(dt: float) -> void:
	_reubicar_t -= dt
	if _reubicar_t > 0:
		return
	_reubicar_t = 1.0
	var lejos := float(Datos.b("mundo", "radio_aparicion", 760)) * 1.75
	var hacia := entrada_tactil if entrada_tactil != Vector2.ZERO else Vector2.RIGHT.rotated(_rng.randf() * TAU)
	for e in enemigos:
		if e.vivo and e.jefe and e.position.distance_to(jugador.position) > lejos * 0.85:
			# el jefe no se queda atrás: reaparece cerca
			e.position = jugador.position + Vector2(520, 0).rotated(_rng.randf() * TAU)
			aviso_area(e.position, e.radio * 2.0, 0.5)
		elif e.vivo and not e.jefe and e.position.distance_to(jugador.position) > lejos:
			var ang := hacia.angle() + _rng.randf_range(-1.2, 1.2)
			e.position = jugador.position + Vector2(float(Datos.b("mundo", "radio_aparicion", 760)), 0).rotated(ang)

func _punto_borde() -> Vector2:
	return jugador.position + Vector2(float(Datos.b("mundo", "radio_aparicion", 760)), 0).rotated(_rng.randf() * TAU)

func aparecer(tipo: String, pos: Vector2, extra: Dictionary = {}) -> Node2D:
	var datos: Dictionary = Datos.enemigos.get(tipo, {}).duplicate()
	if datos.is_empty():
		return null
	for k in extra:
		datos[k] = extra[k]
	var e: Node2D
	if not _pool_e.is_empty():
		e = _pool_e.pop_back()
	else:
		e = Enemigo.new()
		entidades.add_child(e)
	e.position = pos
	e.iniciar(self, tipo, datos, minuto())
	enemigos.append(e)
	if e.jefe:
		hud.jefe(e)
	return e

## 0.2: el enemigo no se borra: se esconde y vuelve al pool; la lista se compacta una vez por cuadro
var _pool_e: Array = []
var _hay_quitados := false
func quitar_enemigo(e: Node2D) -> void:
	if e.quitado:
		return
	e.quitado = true
	e.visible = false
	_hay_quitados = true
	_pool_e.append(e)

func al_morir(e: Node2D) -> void:
	bajas += 1
	if e.encantado > 0:
		_encantados = maxi(0, _encantados - 1)
	var valor := int(round(float(e.d.get("exp", 1)) * (1.0 + minuto() * float(Datos.b("survivor", "exp_por_minuto", 0.08)))))
	if e.jefe or e.elite:
		valor = 30
		for i in 8:
			_soltar(e.position + Vector2(40, 0).rotated(TAU * i / 8.0), 3, 0)
		_soltar(e.position, 1, 2)
	_soltar(e.position, valor, 0)
	if _rng.randf() < 0.35 or e.jefe:
		_soltar(e.position + Vector2(12, 6), int(e.d.get("oro", 1)) * (10 if e.jefe else 1), 1)
	if _rng.randf() < 0.012:
		_soltar(e.position + Vector2(-12, 6), 1, 2)
	var s := "muerte"
	match e.id:
		"mecana", "torreta": s = "muerte_mecana"
		"aojato": s = "muerte_aojato"
		"cria_cabricornio": s = "muerte_cria"
		"cabricornio": s = "muerte_bill"
		"mecaguardian", "mecaguardian_endeble", "constructora": s = "muerte_robot"
	Sonido.efecto(s, -8)
	if e == jefe_actual:
		jefe_actual = null
		hud.jefe(null)
		Sonido.musica("imperium")
		Sonido.efecto("nivel", -2)
		if bool(e.d.get("final", false)):
			_terminar(true)

func _soltar(pos: Vector2, valor: int, tipo: int) -> void:
	if gemas.size() > 400:
		# se juntan con la más cercana para no saturar
		var g = gemas[_rng.randi_range(0, gemas.size() - 1)]
		if g[2] == tipo:
			g[1] += valor
			return
	gemas.append([pos, valor, tipo])

## 0.2: clave entera de celda (más rápida que Vector2i en el diccionario)
static func _celda(x: int, y: int) -> int:
	return (x + 32768) * 65536 + (y + 32768)

func _rehacer_grid() -> void:
	_grid.clear()
	for e in enemigos:
		if not e.vivo or e.quitado:
			continue
		var k := _celda(int(floor(e.position.x / CELDA)), int(floor(e.position.y / CELDA)))
		var c = _grid.get(k)
		if c != null:
			c.append(e)
		else:
			_grid[k] = [e]

## 0.2: separación por lotes: los enemigos de una misma celda se empujan para no apilarse en un punto
func _separar(dt: float) -> void:
	for c in _grid.values():
		var m: int = mini(c.size(), 10)
		if m < 2:
			continue
		for i in m:
			var a = c[i]
			if a.jefe:
				continue
			for j in range(i + 1, m):
				var b = c[j]
				var dd: Vector2 = a.position - b.position
				var lim: float = (a.radio + b.radio) * 0.8
				var l2 := dd.length_squared()
				if l2 < lim * lim and l2 > 0.01:
					var l := sqrt(l2)
					var emp := dd / l * (lim - l) * 0.5 * minf(1.0, dt * 12.0)
					a.position += emp
					if not b.jefe:
						b.position -= emp

func vecinos(pos: Vector2, r: float) -> Array:
	var res: Array = []
	var a := Vector2i(int(floor((pos.x - r) / CELDA)), int(floor((pos.y - r) / CELDA)))
	var b := Vector2i(int(floor((pos.x + r) / CELDA)), int(floor((pos.y + r) / CELDA)))
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			var c = _grid.get(_celda(x, y))
			if c:
				for e in c:
					if e.position.distance_squared_to(pos) <= (r + e.radio) * (r + e.radio):
						res.append(e)
	return res

func enemigo_cercano(pos: Vector2, r: float, excluir = null, solo_hostiles: bool = false) -> Node2D:
	var mejor: Node2D = null
	var md := r * r
	for e in (vecinos(pos, r) if r < 700 else enemigos):
		if e == excluir or not e.vivo or (solo_hostiles and e.encantado > 0):
			continue
		var dd: float = e.position.distance_squared_to(pos)
		if dd < md:
			md = dd
			mejor = e
	return mejor

# ---------------------------------------------------------------- balas del jugador
func mult_elemento(k: String) -> float:
	return 1.0 + jugador.pasiva(k)

var _pool_b: Array = []

func tope_balas() -> int:
	return int(Opciones.v.get("tope_proyectiles", Datos.b("mundo", "tope_proyectiles", 900)))

func disparar_bala(pos: Vector2, dir: Vector2, id: String, arma: Dictionary) -> void:
	if balas.size() >= tope_balas():
		return
	var d: Dictionary = Datos.balas.get(id, {})
	var b: Bala = _pool_b.pop_back() if not _pool_b.is_empty() else Bala.new()
	var px := float(Datos.b("mundo", "px_por_unidad", 32))
	b.pos = pos
	var vel := float(d.get("velocidad", 34.0)) * px * 0.6 * float(arma.get("mult_velocidad", 1.0))
	b.vel = dir * vel
	b.id = id
	b.familia = str(d.get("familia", id))
	b.nivel = int(d.get("nivel", 1))
	b.dano = float(d.get("dano", 0.0)) * float(arma.get("mult_efecto", 1.0))
	b.radio = maxf(6.0, float(d.get("tamano", 0.5)) * 16.0 * float(arma.get("mult_tamano", 1.0)))
	b.perfora = int(d.get("perfora", 0))
	b.vida = jugador.alcance() * 1.15 / vel
	b.color = Datos.color_familia(b.familia)
	b.datos = d
	b.critico = float(d.get("critico", 0.0))
	b.golpeados.clear()
	balas.append(b)
	var sonido := str(Datos.mejoras.get("familias", {}).get(b.familia, {}).get("sonido", "disparo"))
	Sonido.efecto(sonido, -10, 0.06)

## Primer enemigo que toca la bala, recorriendo la rejilla sin crear listas (0.2)
func _choque(b: Bala) -> Node2D:
	# solo las celdas que puede tocar (radio de la bala + el enemigo más grande)
	var alcance_c: float = b.radio + 50.0
	var x0 := int(floor((b.pos.x - alcance_c) / CELDA))
	var x1 := int(floor((b.pos.x + alcance_c) / CELDA))
	var y0 := int(floor((b.pos.y - alcance_c + 40.0) / CELDA))
	var y1 := int(floor((b.pos.y + alcance_c + 40.0) / CELDA))
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			var c = _grid.get(_celda(x, y))
			if c == null:
				continue
			for e in c:
				var r: float = b.radio + e.radio
				var dx: float = e.position.x - b.pos.x
				var dy: float = e.position.y - e.radio * 0.8 - b.pos.y
				if dx * dx + dy * dy <= r * r and e.vivo and e.encantado <= 0 and not b.golpeados.has(e):
					return e
	return null

var _cuadro := 0
func _mover_balas(dt: float) -> void:
	var w := 0
	_cuadro += 1
	# 0.2: cada bala comprueba choques un cuadro sí y otro no (la mitad cada cuadro); a 60 FPS avanza ~11 px por cuadro,
	# menos que el radio de choque más pequeño (24 px), así que no atraviesa a nadie
	var mitad := dt < 1.0 / 40.0
	for i in balas.size():
		var b: Bala = balas[i]
		b.pos += b.vel * dt
		b.vida -= dt
		var viva := true
		if b.vida <= 0:
			_al_final(b)
			viva = false
		elif not mitad or (i + _cuadro) % 2 == 0:
			var e := _choque(b)
			while e != null:
				b.golpeados.append(e)
				_impacto(b, e)
				if b.perfora <= 0:
					viva = false
					break
				b.perfora -= 1
				e = _choque(b)
		if viva:
			balas[w] = b
			w += 1
		else:
			b.datos = {}
			_pool_b.append(b)
	balas.resize(w)

func _al_final(b: Bala) -> void:
	# las balas de invocación y el relámpago actúan aunque no toquen a nadie
	if b.datos.get("efectos", {}).has("invocar") or b.familia == "lightning":
		_efectos_en_punto(b, b.pos)

func _impacto(b: Bala, e: Node2D) -> void:
	var ef: Dictionary = b.datos.get("efectos", {})
	var dano := b.dano
	if b.critico > 0 and _rng.randf() < b.critico:
		dano *= float(b.datos.get("mult_critico", 1.5))
	var emp := Vector2.ZERO
	if ef.has("fuerza"):
		dano *= mult_elemento("fuerza")
		emp = b.vel.normalized() * float(ef.fuerza.velocidad) * 14.0 * mult_elemento("fuerza")
	elif b.familia != "lightning":
		emp = b.vel.normalized() * 40.0
	if ef.has("fuego"):
		dano *= mult_elemento("fuego")
		e.quema = float(Datos.b("efectos", "quemadura_seg", 3.0))
		e.quema_dps = maxf(e.quema_dps, b.dano * float(Datos.b("efectos", "quemadura_parte", 0.35)) * mult_elemento("fuego") * (1.0 + 0.5 * (int(ef.fuego.nivel) - 1)))
		e.frio = 0.0
		e.congelado = 0.0
	if ef.has("temperatura") and float(ef.temperatura.potencia) < 0:
		dano *= mult_elemento("frio")
		var fm := float(Datos.b("efectos", "frio_max", 0.6))
		e.frio = minf(fm, e.frio + float(Datos.b("efectos", "frio_por_golpe", 0.18)) * (1.0 + 0.15 * (b.nivel - 1)))
		if e.frio >= fm and not e.jefe:
			e.congelado = float(Datos.b("efectos", "congelar_seg", 1.5))
			e.frio = fm * 0.5
		e.quema = 0.0
	if ef.has("veneno"):
		dano *= mult_elemento("veneno")
		e.veneno = mini(int(ef.veneno.max), e.veneno + int(ef.veneno.pilas) * b.nivel)
		e.veneno_t = float(Datos.b("efectos", "veneno_seg", 4.0)) / 4.0
	if ef.has("remate_veneno"):
		dano += e.veneno * 8.0
		e.veneno = 0
	if ef.has("estasis"):
		e.estasis = float(ef.estasis.frames) / 60.0 * (0.4 if e.jefe else 1.0)
	if ef.has("miedo") and not e.jefe:
		e.miedo = float(ef.miedo.frames) / 60.0
	if ef.has("aturdir") and _rng.randf() < float(ef.aturdir.prob):
		e.aturdido = float(ef.aturdir.seg) * (0.15 if e.jefe else 0.5)
	if ef.has("calma"):
		e.calma = float(ef.calma.frames) / 60.0 * (0.25 if e.jefe else 1.0)
	if ef.has("congelar") and not e.jefe:
		e.congelado = float(ef.congelar.frames) / 60.0
	if ef.has("aceite"):
		e.aceite = 8.0
	if ef.has("agua"):
		e.mojado = 8.0
		e.quema = 0.0
	if ef.has("encanto") and not e.jefe and not e.elite and _encantados < int(ef.encanto.max) + b.nivel - 1:
		e.encantado = float(Datos.b("efectos", "encanto_seg", 14.0)) * b.nivel
		_encantados += 1
	if ef.has("arco") and b.familia != "lightning":
		dano += float(ef.arco.dano) * 0.35 * mult_elemento("electrico") * (float(ef.arco.mojado) if e.mojado > 0 else 1.0)
		_cadena(e, b, ef.arco)
	e.herir(dano, emp, b.familia)
	_efectos_en_punto(b, e.position)

func _efectos_en_punto(b: Bala, pos: Vector2) -> void:
	var ef: Dictionary = b.datos.get("efectos", {})
	if b.familia == "lightning" and ef.has("arco"):
		var r := float(Datos.b("efectos", "relampago_radio", 70))
		for e in vecinos(pos, r):
			if e.vivo and e.encantado <= 0:
				e.herir(float(ef.arco.dano) * mult_elemento("electrico") * (float(ef.arco.mojado) if e.mojado > 0 else 1.0), Vector2.ZERO, "lightning")
				e.aturdido = maxf(e.aturdido, 0.25)
		rayos.append([pos + Vector2(_rng.randf_range(-30, 30), -520), pos, 0.25, Color(0.75, 0.85, 1.0)])
		zonas.append({"pos": pos, "r": r, "t": 0.0, "dur": 0.3, "tipo": "destello", "color": Color(0.7, 0.8, 1.0, 0.5)})
		Sonido.efecto("rayo", -6, 0.15)
		b.datos = {}
	elif ef.has("charco_veneno") and zonas.size() < 60:
		zonas.append({"pos": pos, "r": 38.0 + 6.0 * b.nivel, "t": 0.0, "dur": 3.0, "tipo": "charco", "pilas": 1, "cada": 0.5, "acum": 0.0, "color": Color(0.45, 0.85, 0.2, 0.3)})
	elif ef.has("invocar"):
		zonas.append({"pos": pos, "r": float(Datos.b("efectos", "espinas_radio", 60)), "t": 0.0, "dur": float(Datos.b("efectos", "espinas_seg", 6.0)), "tipo": "espinas", "dano": float(Datos.b("efectos", "espinas_dano", 25)), "cada": 0.5, "acum": 0.0, "color": Color(0.3, 0.75, 0.35, 0.35)})
		b.datos = {}

func _cadena(desde: Node2D, b: Bala, arco: Dictionary) -> void:
	var saltos := int(arco.saltos) + b.nivel - 1
	var actual := desde
	var tocados: Array = [desde]
	var px := float(Datos.b("mundo", "px_por_unidad", 32))
	for i in saltos:
		var mejor: Node2D = null
		var md := INF
		for e in vecinos(actual.position, float(arco.distancia) * px):
			if tocados.has(e) or not e.vivo or e.encantado > 0:
				continue
			var dd: float = e.position.distance_squared_to(actual.position)
			if dd < md:
				md = dd
				mejor = e
		if mejor == null:
			break
		rayos.append([actual.position + Vector2(0, -20), mejor.position + Vector2(0, -20), 0.15, Color(1.0, 0.95, 0.5)])
		mejor.herir(float(arco.dano) * mult_elemento("electrico") * (float(arco.mojado) if mejor.mojado > 0 else 1.0), Vector2.ZERO, "spark")
		tocados.append(mejor)
		actual = mejor

# ---------------------------------------------------------------- ataques enemigos
func disparo_enemigo(pos: Vector2, dir: Vector2, vel: float, dano: float, color: Color) -> void:
	if balas_enemigas.size() >= int(Datos.b("mundo", "tope_balas_enemigas", 260)):
		return
	var b := BalaEnemiga.new()
	b.pos = pos
	b.vel = dir * vel
	b.dano = dano * float(Datos.b("survivor", "dano_balas", 0.6))
	b.vida = 3.5
	b.radio = 9.0
	b.color = color
	balas_enemigas.append(b)

func bomba_enemiga(desde: Vector2, hacia: Vector2, dano: float, area: float) -> void:
	var b := BalaEnemiga.new()
	b.bomba = true
	b.origen = desde
	b.destino = hacia
	b.pos = desde
	b.dano = dano
	b.dur = clampf(desde.distance_to(hacia) / 300.0, 0.6, 1.4)
	b.vida = b.dur
	b.radio = 12.0
	b.area = area
	b.color = Color(0.55, 0.45, 0.35)
	balas_enemigas.append(b)
	aviso_area(hacia, area, b.dur)

func _mover_balas_enemigas(dt: float) -> void:
	var w := 0
	var centro := jugador.position + Vector2(0, -30)
	for i in balas_enemigas.size():
		var b: BalaEnemiga = balas_enemigas[i]
		var viva := true
		b.vida -= dt
		if b.bomba:
			b.t += dt
			var k := clampf(b.t / b.dur, 0.0, 1.0)
			b.pos = b.origen.lerp(b.destino, k) + Vector2(0, -sin(k * PI) * 140.0)
			if k >= 1.0:
				onda(b.destino, b.area, b.dano, Color(0.9, 0.6, 0.3))
				viva = false
		else:
			b.pos += b.vel * dt
			if b.vida <= 0:
				viva = false
			elif b.pos.distance_squared_to(centro) < (b.radio + jugador.radio) * (b.radio + jugador.radio):
				herir_jugador(b.dano, b.pos, "bala")
				viva = false
		if viva:
			balas_enemigas[w] = b
			w += 1
	balas_enemigas.resize(w)

## Golpe en área (al jugador)
func onda(pos: Vector2, r: float, dano: float, color: Color) -> void:
	zonas.append({"pos": pos, "r": r, "t": 0.0, "dur": 0.35, "tipo": "destello", "color": Color(color, 0.5)})
	if jugador.position.distance_to(pos) < r + jugador.radio:
		herir_jugador(dano, pos, "area")
	Sonido.efecto("golpe", -6, 0.1)

func aviso_area(pos: Vector2, r: float, dur: float) -> void:
	avisos.append({"pos": pos, "r": r, "t": 0.0, "dur": dur, "linea": false})

func aviso_linea(pos: Vector2, dir: Vector2, largo: float, dur: float) -> void:
	avisos.append({"pos": pos, "dir": dir, "largo": largo, "t": 0.0, "dur": dur, "linea": true, "r": 40.0})

var registro_dano: Dictionary = {}   # para las pruebas: de dónde viene el daño

func herir_jugador(cant: float, _desde: Vector2, fuente: String = "") -> void:
	if terminada:
		return
	if jugador.herir(cant):
		registro_dano[fuente] = float(registro_dano.get(fuente, 0.0)) + cant
		Sonido.efecto("dano_jugador", -4, 0.15)
		Opciones.vibrar(40)
		hud.golpe()
		numeros.append([jugador.position + Vector2(0, -90), str(int(cant)), 0.8, Color(1, 0.35, 0.3)])

func _mover_zonas(dt: float) -> void:
	var quitar: Array = []
	for z in zonas:
		z.t += dt
		if z.tipo == "charco":
			z.acum += dt
			if z.acum >= z.cada:
				z.acum = 0.0
				for e in vecinos(z.pos, z.r):
					if e.vivo and e.encantado <= 0:
						e.veneno = mini(70, e.veneno + int(z.pilas))
						e.veneno_t = maxf(e.veneno_t, 1.0)
		elif z.tipo == "espinas":
			z.acum += dt
			if z.acum >= z.cada:
				z.acum = 0.0
				for e in vecinos(z.pos, z.r):
					if e.vivo and e.encantado <= 0:
						e.herir(z.dano, Vector2.ZERO, "espinas")
		if z.t >= z.dur:
			quitar.append(z)
	for z in quitar:
		zonas.erase(z)
	var qa: Array = []
	for a in avisos:
		a.t += dt
		if a.t >= a.dur:
			qa.append(a)
	for a in qa:
		avisos.erase(a)

# ---------------------------------------------------------------- gemas, experiencia y mejoras
func _gemas(dt: float) -> void:
	var iman := float(Datos.b("jugador", "iman", 90)) * (1.0 + 0.15 * (nivel / 5))
	var quitar: Array = []
	for g in gemas:
		var d: Vector2 = jugador.position - g[0]
		var l := d.length()
		if l < iman:
			g[0] += d / maxf(l, 1.0) * minf(l, 620.0 * dt)
		if l < jugador.radio + 12:
			quitar.append(g)
			match int(g[2]):
				0:
					experiencia += float(g[1])
					Sonido.efecto("recoger", -14, 0.05)
				1:
					oro += int(g[1])
					Sonido.efecto("objeto", -12, 0.08)
				2:
					jugador.curar(jugador.vida_max * 0.2)
					Sonido.efecto("curar", -4)
	for g in quitar:
		gemas.erase(g)
	while experiencia >= exp_sig:
		experiencia -= exp_sig
		nivel += 1
		exp_sig = exp_sig * float(Datos.b("survivor", "exp_crece", 1.22)) + float(Datos.b("survivor", "exp_suma", 3))
		exp_sig = minf(exp_sig, float(Datos.b("survivor", "exp_tope_base", 24)) + nivel * float(Datos.b("survivor", "exp_tope_nivel", 7)))
		mejoras_pendientes += 1

func _abrir_mejora() -> void:
	var ops := opciones_mejora()
	if ops.is_empty():
		mejoras_pendientes = 0
		return
	en_pausa = true
	Sonido.efecto("nivel", -4)
	var m := Mejora.new()
	m.opciones = ops
	m.elegido.connect(_al_elegir.bind(m))
	hud.add_child(m)

func _al_elegir(op: Dictionary, m: Node) -> void:
	aplicar_mejora(op)
	m.queue_free()
	mejoras_pendientes -= 1
	en_pausa = false

## Opciones de subida de nivel: bala nueva, mejorar bala, recámara extra, pistola mejor o un encantamiento
func opciones_mejora() -> Array:
	var todas: Array = []
	var fams: Dictionary = Datos.mejoras.get("familias", {})
	var en_tambor := {}
	for id in jugador.tambor:
		en_tambor[Datos.familia_de(id)] = id
	if jugador.tambor.size() < jugador.recamaras:
		for f in fams:
			if not en_tambor.has(f):
				var id := Datos.id_bala(f, 1)
				if Datos.balas.has(id):
					todas.append({"tipo": "bala", "id": id, "peso": 3})
	for f in en_tambor:
		var id: String = en_tambor[f]
		var n := int(Datos.balas[id].get("nivel", 1))
		if n < Datos.nivel_max(f):
			todas.append({"tipo": "subir", "id": id, "nuevo": Datos.id_bala(f, n + 1), "peso": 4})
	if jugador.recamaras < int(Datos.b("jugador", "recamaras_max", 6)):
		todas.append({"tipo": "recamara", "peso": 4 if jugador.tambor.size() >= jugador.recamaras else 1})
	if jugador.arma_nivel < 5 and nivel >= jugador.arma_nivel * 4:
		todas.append({"tipo": "arma", "nivel": jugador.arma_nivel + 1, "peso": 3})
	for k in Datos.mejoras.get("pasivas", {}):
		var p: Dictionary = Datos.mejoras.pasivas[k]
		if jugador.nivel_pasiva(k) < int(p.max):
			todas.append({"tipo": "pasiva", "id": k, "actual": jugador.nivel_pasiva(k), "peso": 2})
	var res: Array = []
	while res.size() < 3 and not todas.is_empty():
		var total := 0
		for o in todas:
			total += int(o.peso)
		var r := _rng.randi_range(1, total)
		for o in todas:
			r -= int(o.peso)
			if r <= 0:
				res.append(o)
				todas.erase(o)
				break
	if res.is_empty():
		res.append({"tipo": "curar", "peso": 1})
	return res

func aplicar_mejora(op: Dictionary) -> void:
	match str(op.tipo):
		"bala":
			jugador.tambor.append(op.id)
		"subir":
			var i: int = jugador.tambor.find(op.id)
			if i >= 0:
				jugador.tambor[i] = op.nuevo
		"recamara":
			jugador.recamaras += 1
		"arma":
			jugador.poner_arma(int(op.nivel))
		"pasiva":
			jugador.pasivas[op.id] = jugador.nivel_pasiva(op.id) + 1
			if op.id == "vida":
				var antes: float = jugador.vida_max
				jugador.vida_max = Datos.vida_jugador * (1.0 + jugador.pasiva("vida"))
				jugador.vida += jugador.vida_max - antes
		"curar":
			jugador.curar(jugador.vida_max * 0.3)
			oro += 25
	Sonido.efecto("carga_bala", -6)

func contar_dano(c: float) -> void:
	dano_total += c

func numero(pos: Vector2, cant: float, fuente: String) -> void:
	if not bool(Opciones.v.get("numeros", true)) or numeros.size() > 80:
		return
	var col := Color.WHITE
	if fuente != "":
		col = Datos.color_familia(fuente) if fuente in Datos.mejoras.get("familias", {}) else Color(1, 0.9, 0.7)
	numeros.append([pos, str(int(round(cant))), 0.7, col])

func _efimeros(dt: float) -> void:
	for n in numeros:
		n[2] -= dt
		n[0].y -= 40 * dt
	numeros = numeros.filter(func(n): return n[2] > 0)
	for r in rayos:
		r[2] -= dt
	rayos = rayos.filter(func(r): return r[2] > 0)

# ---------------------------------------------------------------- dibujo por lotes
func _dibujar() -> void:
	var c := capa
	var vis := Rect2(camara.position - Vector2(900, 600), Vector2(1800, 1200))
	for a in avisos:
		var k: float = a.t / a.dur
		if a.linea:
			var fin: Vector2 = a.pos + a.dir * a.largo
			c.draw_line(a.pos, fin, Color(1, 0.2, 0.15, 0.25 + 0.3 * k), 46.0)
		else:
			c.draw_circle(a.pos, a.r, Color(1, 0.25, 0.15, 0.12 + 0.18 * k))
			c.draw_arc(a.pos, a.r, 0, TAU, 40, Color(1, 0.35, 0.2, 0.8), 2.5)
			c.draw_arc(a.pos, a.r * k, 0, TAU, 40, Color(1, 0.5, 0.3, 0.6), 2.0)
	for z in zonas:
		var k2: float = z.t / z.dur
		if z.tipo == "charco":
			var a := 1.0 - maxf(0.0, (k2 - 0.7) / 0.3)
			c.draw_set_transform(z.pos, 0.0, Vector2(1.0, 0.55))
			c.draw_circle(Vector2.ZERO, z.r, Color(0.35, 0.75, 0.15, 0.35 * a))
			c.draw_circle(Vector2(z.r * 0.3, -z.r * 0.2), z.r * 0.35, Color(0.6, 0.95, 0.3, 0.3 * a))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		elif z.tipo == "espinas":
			c.draw_circle(z.pos, z.r, Color(0.2, 0.55, 0.2, 0.32))
			for i in 7:
				var p: Vector2 = z.pos + Vector2(z.r * 0.65, 0).rotated(i * 0.9 + float(i))
				c.draw_colored_polygon(PackedVector2Array([p + Vector2(-6, 4), p + Vector2(0, -16), p + Vector2(6, 4)]), Color(0.35, 0.7, 0.3))
		else:
			c.draw_circle(z.pos, z.r * (0.6 + 0.4 * k2), Color(z.color, z.color.a * (1.0 - k2)))
	for g in gemas:
		if not vis.has_point(g[0]):
			continue
		match int(g[2]):
			0:
				var t := 5.0 + minf(float(g[1]), 30.0) * 0.25
				c.draw_colored_polygon(PackedVector2Array([g[0] + Vector2(0, -t), g[0] + Vector2(t * 0.7, 0), g[0] + Vector2(0, t), g[0] + Vector2(-t * 0.7, 0)]), Color(0.55, 0.85, 1.0) if g[1] < 5 else Color(0.85, 0.5, 1.0))
			1:
				c.draw_circle(g[0], 6.0, Color(1.0, 0.82, 0.25))
				c.draw_arc(g[0], 6.0, 0, TAU, 12, Color(0.6, 0.4, 0.1), 1.5)
			2:
				c.draw_circle(g[0], 10.0, Color(1.0, 0.3, 0.35))
				c.draw_rect(Rect2(g[0] - Vector2(2, 6), Vector2(4, 12)), Color.WHITE)
				c.draw_rect(Rect2(g[0] - Vector2(6, 2), Vector2(12, 4)), Color.WHITE)
	var alta := str(Opciones.v.get("calidad", "alta")) == "alta"
	for b in balas:
		var col: Color = b.color
		if alta:
			c.draw_line(b.pos - b.vel.normalized() * b.radio * 2.6, b.pos, Color(col, 0.35), b.radio * 1.1)
			c.draw_circle(b.pos, b.radio * 1.6, Color(col, 0.25))
		c.draw_circle(b.pos, b.radio, col)
		if alta:
			c.draw_circle(b.pos, b.radio * 0.45, Color(1, 1, 1, 0.85))
	for b in balas_enemigas:
		if b.bomba:
			c.draw_circle(b.pos, b.radio, b.color)
			c.draw_arc(b.pos, b.radio, 0, TAU, 14, Color(0.2, 0.15, 0.1), 2.0)
		else:
			c.draw_circle(b.pos, b.radio * 1.6, Color(b.color, 0.3))
			c.draw_circle(b.pos, b.radio, b.color)
			c.draw_circle(b.pos, b.radio * 0.4, Color(1, 1, 0.9))
	for r in rayos:
		var pts := PackedVector2Array()
		var n := 7
		for i in n + 1:
			var p: Vector2 = r[0].lerp(r[1], float(i) / n)
			if i > 0 and i < n:
				p += Vector2(_rng.randf_range(-12, 12), _rng.randf_range(-12, 12))
			pts.append(p)
		c.draw_polyline(pts, r[3], 3.0)
		c.draw_polyline(pts, Color(1, 1, 1, 0.8), 1.2)
	var fuente := ThemeDB.fallback_font
	for n in numeros:
		var a: float = clampf(n[2] / 0.4, 0.0, 1.0)
		c.draw_string_outline(fuente, n[0], n[1], HORIZONTAL_ALIGNMENT_CENTER, -1, 22, 5, Color(0, 0, 0, a))
		c.draw_string(fuente, n[0], n[1], HORIZONTAL_ALIGNMENT_CENTER, -1, 22, Color(n[3], a))

# ---------------------------------------------------------------- fin
func _terminar(gano: bool) -> void:
	if terminada:
		return
	terminada = true
	victoria = gano
	Sonido.musica("victoria" if gano else "menu")
	if not gano:
		Sonido.efecto("caida", -2)
	Datos.registrar_partida(tiempo, bajas, oro, gano)
	var f := Fin.new()
	f.partida = self
	hud.add_child(f)

func salir_al_menu() -> void:
	get_tree().change_scene_to_file("res://escenas/menu.tscn")
