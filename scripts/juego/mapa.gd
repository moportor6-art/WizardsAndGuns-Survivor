extends Node2D
## 0.9: mapa original de cada región, generado como el worldgen del cliente (data/mapas.json, tools/datos_09.py):
##  - biomas de la región repartidos en anillos de tier (inicio, 1, 2, 3) por celdas de Voronoi;
##  - suelo de cada bioma: Perlin con su escala y sus umbrales de tiles (los del cliente);
##  - estructuras hechas a mano del original (ruinas, cementerios, granjas, barcos...) con sus tiles y objetos;
##  - objetos del bioma por densidad (rocas, árboles, ruinas: mallas 3D del cliente pre-renderizadas);
##  - eventos: carteles de recompensa, fallas del Caos, campamentos con fragmento, altares de mapa, emboscadas,
##    depósitos de recursos y cofres.
## El suelo se dibuja con suelo.gdshader sobre una ventana de tiles alrededor del jugador, calculada en un hilo.
## Un tile mide 1 unidad: 32 px de ancho y 32·sin(40°) de alto (la cámara del original mira inclinada 40°).

const TW := 32.0
const TH := 20.569
const CHUNK := 24
const VW := 112
const VH := 128
const CB := 36            # celda de bioma (tiles)
const CELDA_OB := 64.0    # rejilla de obstáculos (px)
const RADIO_CARGA := 2    # trozos cargados alrededor del jugador
const SOMBRA := preload("res://scripts/juego/sombra_suelo.gd")

var partida: Node2D
var D: Dictionary
var region := "imperium"
var biomas: Array = []
var por_tier: Dictionary = {}
var mats: Array = []
var semilla := 1
var _perm := PackedInt32Array()

var origen := Vector2i(-VW / 2, -VH / 2)     # tile de la esquina de la ventana
var ventana := PackedByteArray()
var _img: Image
var _tex: ImageTexture
var mini_img: Image                           # minimapa: un píxel por tile de la ventana
var mini_tex: ImageTexture
var rect: ColorRect
var _mat: ShaderMaterial
var _tarea := -1
var _pendiente: Array = []                    # [origen, bytes, colores]

var _planes: Dictionary = {}
var _celdas: Dictionary = {}
var _cargados: Dictionary = {}                # trozo -> {nodos, obst}
var _gastados: Dictionary = {}                # recursos recogidos, cofres abiertos, eventos hechos
var obst: Dictionary = {}                     # celda -> [[pos, rx, clave]]
var eventos: Array = []                       # eventos y objetos con los que se interactúa, de los trozos cargados
var revelado := false                         # altar de mapa: el minimapa enseña todos los eventos
var vistos: Dictionary = {}                   # eventos conocidos (para el minimapa), por clave
var _sombra_tex: Texture2D
var _cfg: Dictionary = {}                     # balance.json "mapa" (copia: el hilo no toca nodos)
## 0.23.1: abismos (region-chasm): {pos, rx, ry, puente (dir o Vector2.ZERO), ancho, trozo}; el dibujo va en _capa_abismo
var abismos: Array = []
var _capa_abismo: Node2D

func _exit_tree() -> void:
	if _tarea >= 0:
		WorkerThreadPool.wait_for_task_completion(_tarea)
		_tarea = -1

func iniciar(p: Node2D, reg: String) -> void:
	partida = p
	D = Datos.mapas
	region = reg if D.get("regiones", {}).has(reg) else "imperium"
	mats = D.get("materiales", [])
	_cfg = Datos.balance.get("mapa", {}).duplicate(true)
	biomas = D.regiones[region].biomas
	for i in biomas.size():
		var t := int(biomas[i].tier)
		if not por_tier.has(t):
			por_tier[t] = []
		por_tier[t].append(i)
	semilla = randi() % 100000 if not partida.has_meta("semilla_mapa") else int(partida.get_meta("semilla_mapa"))
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var p0 := []
	for i in 256:
		p0.append(i)
	for i in range(255, 0, -1):
		var j := r.randi_range(0, i)
		var t = p0[i]; p0[i] = p0[j]; p0[j] = t
	_perm.resize(512)
	for i in 512:
		_perm[i] = p0[i & 255]
	_sombra_tex = SOMBRA.textura()
	_crear_suelo()
	var res := _calcular(origen)
	_aplicar(res)

# ---------------------------------------------------------------- suelo (shader)
func _crear_suelo() -> void:
	rect = ColorRect.new()
	rect.z_index = -10
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/juego/suelo.gdshader")
	var imgs: Array[Image] = []
	for t in D.texturas:
		var im: Image = Datos.textura("res://assets/mapa/suelo/%s.png" % t).get_image()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		if im.get_width() != 512:
			im.resize(512, 512)
		im.generate_mipmaps()
		imgs.append(im)
	var arr := Texture2DArray.new()
	arr.create_from_images(imgs)
	_mat.set_shader_parameter("suelos", arr)
	var fs: Array[Image] = []
	for t in D.formas:
		var im: Image = Datos.textura("res://assets/mapa/suelo/%s.png" % t).get_image()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		if im.get_width() != 512:
			im.resize(512, 512)
		im.generate_mipmaps()
		fs.append(im)
	var af := Texture2DArray.new()
	af.create_from_images(fs)
	_mat.set_shader_parameter("formas", af)
	var mt := PackedFloat32Array(); var mf := PackedFloat32Array(); var mp := PackedFloat32Array(); var ma := PackedFloat32Array()
	var mtin := PackedVector3Array()
	for m in mats:
		mt.append(float(m.tex)); mf.append(float(m.forma)); mp.append(float(m.prioridad)); ma.append(1.0 if bool(m.agua) else 0.0)
		mtin.append(Vector3(float(m.tinte[0]), float(m.tinte[1]), float(m.tinte[2])))
	while mt.size() < 64:
		mt.append(0.0); mf.append(-1.0); mp.append(0.0); ma.append(0.0); mtin.append(Vector3.ONE)
	_mat.set_shader_parameter("m_tex", mt)
	_mat.set_shader_parameter("m_forma", mf)
	_mat.set_shader_parameter("m_prio", mp)
	_mat.set_shader_parameter("m_agua", ma)
	_mat.set_shader_parameter("m_tinte", mtin)
	var br: Array = Datos.region_datos().get("brillo_mapa", [1.55, 1.5, 1.45])
	_mat.set_shader_parameter("brillo", Vector3(float(br[0]), float(br[1]), float(br[2])))
	_mat.set_shader_parameter("tam", Vector2(VW, VH))
	var ri := Image.create(256, 256, false, Image.FORMAT_R8)   # 1.0.11: ruido de valor para los bordes ondulados
	var rr := RandomNumberGenerator.new()
	rr.seed = 7731
	for yy in 256:
		for xx in 256:
			ri.set_pixel(xx, yy, Color(rr.randf(), 0, 0))
	_mat.set_shader_parameter("ruido_tex", ImageTexture.create_from_image(ri))
	_mat.set_shader_parameter("detalle", bool(Opciones.v.get("suelo_detallado", true)))
	rect.material = _mat
	rect.size = Vector2(VW * TW, VH * TH)

func _aplicar(res: Array) -> void:
	origen = res[0]
	ventana = res[1]
	_img = Image.create_from_data(VW, VH, false, Image.FORMAT_RG8, res[3])
	if _tex == null:
		_tex = ImageTexture.create_from_image(_img)
	else:
		_tex.update(_img)
	mini_img = Image.create_from_data(VW, VH, false, Image.FORMAT_RGB8, res[2])
	if mini_tex == null:
		mini_tex = ImageTexture.create_from_image(mini_img)
	else:
		mini_tex.update(mini_img)
	_mat.set_shader_parameter("mapa", _tex)
	_mat.set_shader_parameter("origen", Vector2(origen))
	rect.position = Vector2(origen.x * TW, origen.y * TH)

# ---------------------------------------------------------------- generación (funciones puras: sirven en el hilo)
static func _fade(t: float) -> float:
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)

static func _grad(h: int, x: float, y: float) -> float:
	match h & 7:
		0: return x + y
		1: return -x + y
		2: return x - y
		3: return -x - y
		4: return x
		5: return -x
		6: return y
		_: return -y

## Perlin 2D (0..1 aproximadamente, como Mathf.PerlinNoise)
func perlin(x: float, y: float) -> float:
	var xi := int(floor(x)); var yi := int(floor(y))
	var xf := x - xi; var yf := y - yi
	var X := xi & 255; var Y := yi & 255
	var u := _fade(xf); var v := _fade(yf)
	var aa := _perm[_perm[X] + Y]; var ab := _perm[_perm[X] + Y + 1]
	var ba := _perm[_perm[X + 1] + Y]; var bb := _perm[_perm[X + 1] + Y + 1]
	var x1 := lerpf(_grad(aa, xf, yf), _grad(ba, xf - 1.0, yf), u)
	var x2 := lerpf(_grad(ab, xf, yf - 1.0), _grad(bb, xf - 1.0, yf - 1.0), u)
	return clampf(0.5 + lerpf(x1, x2, v) * 0.5, 0.0, 1.0)

func _h(a: int, b: int, c: int = 0) -> int:
	var h := (a * 73856093) ^ (b * 19349663) ^ (c * 83492791) ^ (semilla * 2654435)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))

func _celda_bioma(c: Vector2i, cache: Dictionary) -> Array:
	var v = cache.get(c)
	if v != null:
		return v
	var h := _h(c.x, c.y, 7)
	var p := Vector2((c.x + 0.15 + 0.7 * float(h % 1000) / 1000.0) * CB, (c.y + 0.15 + 0.7 * float((h / 1000) % 1000) / 1000.0) * CB)
	var d := Vector2(p.x, p.y * TH / TW).length()   # distancia en pantalla
	var tier := 1 if d < 55 else (2 if d < 115 else 3)
	while not por_tier.has(tier) and tier > 0:
		tier -= 1
	var lista: Array = por_tier.get(tier, por_tier.values()[0])
	var res := [p, int(lista[(h >> 5) % lista.size()])]
	cache[c] = res
	return res

func bioma_en(tx: int, ty: int, cache: Dictionary = _celdas) -> int:
	if por_tier.has(0) and Vector2(tx, ty * TH / TW).length() < 16:
		return int(por_tier[0][0])
	var c := Vector2i(floori(float(tx) / CB), floori(float(ty) / CB))
	var mejor := 1e18
	var b := 0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var e := _celda_bioma(c + Vector2i(dx, dy), cache)
			var dd: float = (e[0] - Vector2(tx, ty)).length_squared()
			if dd < mejor:
				mejor = dd
				b = e[1]
	return b

func _suelo_natural(tx: int, ty: int, cache: Dictionary) -> int:
	var b: Dictionary = biomas[bioma_en(tx, ty, cache)]
	var s := float(b.perlin)
	var off := float(hash(b.id) % 997)
	var v := perlin(tx * s + off, ty * s + off * 0.37)
	var suelo: Array = b.suelo
	for e in suelo:
		if v < float(e[1]):
			return int(e[0])
	return int(suelo[suelo.size() - 1][0])

## Plan de un trozo: estructura o evento que tiene (determinista)
func plan(c: Vector2i, cache_planes: Dictionary = _planes, cache: Dictionary = _celdas) -> Dictionary:
	var v = cache_planes.get(c)
	if v != null:
		return v
	var pl := {}
	var r := RandomNumberGenerator.new()
	r.seed = _h(c.x, c.y, 31)
	var dist := Vector2(c.x + 0.5, (c.y + 0.5) * TH / TW).length()
	if dist > 0.9:
		var b: Dictionary = biomas[bioma_en(c.x * CHUNK + CHUNK / 2, c.y * CHUNK + CHUNK / 2, cache)]
		var ev: Dictionary = D.regiones[region].eventos
		var cfg: Dictionary = _cfg
		var nombre := ""
		var tipo := ""
		if dist > float(cfg.get("eventos_desde_trozos", 1.6)) and r.randf() < float(cfg.get("prob_evento", 0.3)):
			var pesos: Dictionary = cfg.get("pesos_eventos", {"recompensa": 4, "fragmento": 3, "falla": 1.5, "altar": 1.2, "emboscada": 1.5})
			tipo = _elegir_peso(r, pesos)
			var lista: Array = ev.get(tipo, [])
			if lista.size() > 0:
				nombre = str(lista[r.randi() % lista.size()])
		if nombre == "" and r.randf() < float(cfg.get("prob_estructura", 0.45)) and b.estructuras.size() > 0:
			var pe := {}
			for e in b.estructuras:
				pe[e[0]] = float(e[1])
			nombre = _elegir_peso(r, pe)
		if nombre != "" and D.estructuras.has(nombre):
			var e: Dictionary = D.estructuras[nombre]
			var w := int(e.ancho); var hh := int(e.alto)
			pl = {"nombre": nombre, "tipo": str(e.tipo), "w": w, "h": hh,
				"ox": c.x * CHUNK + (r.randi_range(1, CHUNK - w - 1) if w < CHUNK - 2 else 0),
				"oy": c.y * CHUNK + (r.randi_range(1, CHUNK - hh - 1) if hh < CHUNK - 2 else 0)}
	cache_planes[c] = pl
	return pl

static func _elegir_peso(r: RandomNumberGenerator, pesos: Dictionary) -> String:
	var tot := 0.0
	for k in pesos:
		tot += float(pesos[k])
	var x := r.randf() * tot
	for k in pesos:
		x -= float(pesos[k])
		if x <= 0:
			return str(k)
	return str(pesos.keys()[0])

func material_calc(tx: int, ty: int, cache_planes: Dictionary = _planes, cache: Dictionary = _celdas) -> int:
	var cx := floori(float(tx) / CHUNK); var cy := floori(float(ty) / CHUNK)
	for dy in range(-1, 1):
		for dx in range(-1, 1):
			var pl: Dictionary = plan(Vector2i(cx + dx, cy + dy), cache_planes, cache)
			if pl.is_empty():
				continue
			var lx := tx - int(pl.ox); var ly := ty - int(pl.oy)
			if lx >= 0 and ly >= 0 and lx < int(pl.w) and ly < int(pl.h):
				var e: Dictionary = D.estructuras[pl.nombre]
				var m := int(e.tiles[(int(pl.h) - 1 - ly) * int(pl.w) + lx])
				if m >= 0:
					return m
	return _suelo_natural(tx, ty, cache)

func _calcular(o: Vector2i) -> Array:
	var cp := {}
	var cc := {}
	var bytes := PackedByteArray()
	bytes.resize(VW * VH)
	var col := PackedByteArray()
	col.resize(VW * VH * 3)
	for y in VH:
		for x in VW:
			var m := material_calc(o.x + x, o.y + y, cp, cc)
			var i := y * VW + x
			bytes[i] = m
			var c: Array = mats[m].color
			col[i * 3] = int(clampf(float(c[0]) * 3.4, 0, 1) * 255)
			col[i * 3 + 1] = int(clampf(float(c[1]) * 3.4, 0, 1) * 255)
			col[i * 3 + 2] = int(clampf(float(c[2]) * 3.4, 0, 1) * 255)
	# 1.0.11: textura RG del suelo: R = material, G = algún vecino tiene más prioridad (el shader solo busca bordes ahí)
	var rg := PackedByteArray()
	rg.resize(VW * VH * 2)
	var pr := PackedFloat32Array()
	for m in mats:
		pr.append(float(m.prioridad))
	for y in VH:
		for x in VW:
			var i := y * VW + x
			var pm: float = pr[bytes[i]]
			var borde := 0
			for dy in range(-1, 2):
				var yy := y + dy
				if yy < 0 or yy >= VH:
					continue
				for dx in range(-1, 2):
					var xx := x + dx
					if xx < 0 or xx >= VW or (dx == 0 and dy == 0):
						continue
					if pr[bytes[yy * VW + xx]] > pm:
						borde = 255
						break
				if borde:
					break
			rg[i * 2] = bytes[i]
			rg[i * 2 + 1] = borde
	return [o, bytes, col, rg]

func _en_hilo(o: Vector2i) -> void:
	_pendiente = _calcular(o)

# ---------------------------------------------------------------- consultas
static func tile_de(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x / TW), floori(pos.y / TH))

static func centro(t: Vector2i) -> Vector2:
	return Vector2((t.x + 0.5) * TW, (t.y + 0.5) * TH)

func material_en(pos: Vector2) -> int:
	var t := tile_de(pos) - origen
	if t.x >= 0 and t.y >= 0 and t.x < VW and t.y < VH:
		return ventana[t.y * VW + t.x]
	return material_calc(t.x + origen.x, t.y + origen.y)

func velocidad_en(pos: Vector2) -> float:
	var t := tile_de(pos) - origen
	if t.x >= 0 and t.y >= 0 and t.x < VW and t.y < VH:
		return float(mats[ventana[t.y * VW + t.x]].velocidad)
	return 1.0

## Saca un círculo de radio r (px) de los obstáculos sólidos (huella elíptica por la inclinación de la cámara)
func resolver(pos: Vector2, r: float) -> Vector2:
	if not abismos.is_empty():
		pos = _fuera_abismo(pos, r)
	if obst.is_empty():
		return pos
	var k := Vector2i(floori(pos.x / CELDA_OB), floori(pos.y / CELDA_OB))
	var esc := TW / TH
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var l = obst.get(k + Vector2i(dx, dy))
			if l == null:
				continue
			for o in l:
				var d: Vector2 = pos - o[0]
				var de := Vector2(d.x, d.y * esc)
				var lim: float = r + o[1]
				var l2 := de.length_squared()
				if l2 < lim * lim:
					if l2 < 0.01:
						de = Vector2(1, 0); l2 = 1.0
					var nd := de / sqrt(l2) * lim
					pos = o[0] + Vector2(nd.x, nd.y / esc)
	return pos

# ---------------------------------------------------------------- 0.23.1: abismos y puentes
## ¿Está el punto (con margen m) dentro del óvalo del abismo?
static func _dentro_abismo(ab: Dictionary, pos: Vector2, m: float = 0.0) -> bool:
	var d: Vector2 = pos - ab.pos
	var nx: float = d.x / (float(ab.rx) + m)
	var ny: float = d.y / (float(ab.ry) + m * 0.6)
	return nx * nx + ny * ny < 1.0

static func en_puente(ab: Dictionary, pos: Vector2) -> bool:
	if ab.puente == Vector2.ZERO:
		return false
	var d: Vector2 = pos - ab.pos
	return absf(d.dot(Vector2(ab.puente).orthogonal())) < float(ab.ancho) * 0.5

## Losa de suelo invocada (bala de invocación de suelo): tapa el abismo mientras dura
func _en_losa(pos: Vector2) -> bool:
	for z in partida.zonas:
		if str(z.get("tipo", "")) == "barro" and pos.distance_to(z.pos) < float(z.r):
			return true
	return false

## El abismo es el borde del mundo: nadie entra andando (salvo por el puente o una losa de suelo)
func _fuera_abismo(pos: Vector2, r: float) -> Vector2:
	for ab in abismos:
		if not _dentro_abismo(ab, pos, r * 0.6) or en_puente(ab, pos) or _en_losa(pos):
			continue
		var d: Vector2 = pos - ab.pos
		var a := atan2(d.y / float(ab.ry), d.x / float(ab.rx))
		pos = Vector2(ab.pos) + Vector2(cos(a) * (float(ab.rx) + r * 0.6 + 1.0), sin(a) * (float(ab.ry) + r * 0.36 + 1.0))
	return pos

## ¿Cae al vacío? (empujado dentro del abismo, sin puente ni losa)
func cae(pos: Vector2) -> bool:
	for ab in abismos:
		if _dentro_abismo(ab, pos, -8.0) and not en_puente(ab, pos) and not _en_losa(pos):
			return true
	return false

## La capa del dibujo de los abismos (se crea cuando ya existe la capa de decorado de la partida)
func _redibujar_abismos() -> void:
	if _capa_abismo == null or not is_instance_valid(_capa_abismo):
		if partida.get("decor") == null:
			return
		_capa_abismo = Node2D.new()
		_capa_abismo.z_index = -5
		_capa_abismo.draw.connect(_dibujar_abismos)
		partida.decor.add_child(_capa_abismo)
	_capa_abismo.queue_redraw()

func _dibujar_abismos() -> void:
	var ab_cfg: Dictionary = D.get("abismos", {})
	var negro := Color(str(ab_cfg.get("color", "07060c")))
	var borde := Color(str(ab_cfg.get("borde", "3a2c22")))
	var tex_p: Texture2D = Datos.textura(str(ab_cfg.get("puente", "")))
	for ab in abismos:
		var pts := PackedVector2Array()
		var pts2 := PackedVector2Array()
		for i in 40:
			var a := TAU * i / 40.0
			var w := 1.0 + 0.06 * sin(a * 5.0 + float(ab.rx))   # borde irregular
			pts.append(Vector2(ab.pos) + Vector2(cos(a) * float(ab.rx) * w, sin(a) * float(ab.ry) * w))
			pts2.append(Vector2(ab.pos) + Vector2(cos(a) * float(ab.rx) * w * 1.07, sin(a) * float(ab.ry) * w * 1.1 + 6.0))
		_capa_abismo.draw_colored_polygon(pts2, borde)
		_capa_abismo.draw_colored_polygon(pts, negro)
		# paredes: degradado hacia dentro
		for k in range(1, 4):
			var pk := PackedVector2Array()
			for q in pts:
				pk.append(Vector2(ab.pos) + (q - Vector2(ab.pos)) * (1.0 - 0.08 * k) + Vector2(0, 6.0 * k))
			_capa_abismo.draw_colored_polygon(pk, Color(negro.lightened(0.04 * (4 - k)), 0.5))
		if ab.puente != Vector2.ZERO:
			var dir: Vector2 = ab.puente
			var largo: float = 2.0 * sqrt(1.0 / (pow(dir.x / float(ab.rx), 2) + pow(dir.y / float(ab.ry), 2))) + 40.0
			_capa_abismo.draw_set_transform(Vector2(ab.pos), dir.angle(), Vector2.ONE)
			if tex_p:
				var n := int(ceil(largo / 64.0))
				for i in n:
					_capa_abismo.draw_texture_rect(tex_p, Rect2(Vector2(-largo / 2.0 + i * 64.0, -float(ab.ancho) / 2.0), Vector2(66, ab.ancho)), false)
			else:
				_capa_abismo.draw_rect(Rect2(Vector2(-largo / 2.0, -float(ab.ancho) / 2.0), Vector2(largo, ab.ancho)), Color(0.45, 0.32, 0.2))
			_capa_abismo.draw_line(Vector2(-largo / 2.0, -float(ab.ancho) / 2.0), Vector2(largo / 2.0, -float(ab.ancho) / 2.0), Color(0.2, 0.14, 0.1), 4.0)
			_capa_abismo.draw_line(Vector2(-largo / 2.0, float(ab.ancho) / 2.0), Vector2(largo / 2.0, float(ab.ancho) / 2.0), Color(0.2, 0.14, 0.1), 4.0)
			_capa_abismo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func bloqueado(pos: Vector2, r: float) -> bool:
	return resolver(pos, r) != pos

# ---------------------------------------------------------------- cada cuadro
## 0.25: lo alto (árboles, muros, rocas grandes) que tapa al jugador se vuelve translúcido
var _tapan: Array = []
var _tapan_t := 0.0
func _translucidos(dt: float, jp: Vector2) -> void:
	_tapan_t -= dt
	if _tapan_t > 0.0:
		return
	_tapan_t = 0.1
	for s in _tapan:
		if is_instance_valid(s):
			s.modulate.a = 1.0
	_tapan.clear()
	var t := tile_de(jp)
	var c := Vector2i(floori(float(t.x) / CHUNK), floori(float(t.y) / CHUNK))
	var cuerpo := jp + Vector2(0, -18)
	var a := float(_cfg.get("alfa_translucido", 0.4))
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var reg: Dictionary = _cargados.get(c + Vector2i(dx, dy), {})
			for s in reg.get("altos", []):
				if not is_instance_valid(s) or s.position.y <= jp.y:
					continue
				var tam: Vector2 = s.texture.get_size() * s.scale
				var r := Rect2(s.position + s.offset * s.scale, tam).grow(-tam.x * 0.12)
				if r.has_point(cuerpo):
					s.modulate.a = a
					_tapan.append(s)

func paso(_dt: float) -> void:
	_translucidos(_dt, partida.jugador.position)
	for ev in eventos:   # 0.23.1: los altares de mapa animados
		if ev.has("spr") and is_instance_valid(ev.spr):
			ev.spr.avanzar(_dt)
	var jp: Vector2 = partida.jugador.position
	var t := tile_de(jp)
	# ventana: recentrar en un hilo antes de llegar al borde
	if _tarea >= 0 and WorkerThreadPool.is_task_completed(_tarea):
		WorkerThreadPool.wait_for_task_completion(_tarea)
		_tarea = -1
		if not _pendiente.is_empty():
			_aplicar(_pendiente)
			_pendiente = []
	var cen := origen + Vector2i(VW / 2, VH / 2)
	if _tarea < 0 and (absi(t.x - cen.x) > 18 or absi(t.y - cen.y) > 26):
		var nuevo := t - Vector2i(VW / 2, VH / 2)
		# los planes del hilo se calculan aparte (sus cachés son propias)
		_tarea = WorkerThreadPool.add_task(_en_hilo.bind(nuevo))
	# trozos: cargar alrededor, descargar lejos (pocos por cuadro)
	var c := Vector2i(floori(float(t.x) / CHUNK), floori(float(t.y) / CHUNK))
	var hechos := 0
	for dy in range(-RADIO_CARGA, RADIO_CARGA + 1):
		for dx in range(-RADIO_CARGA, RADIO_CARGA + 1):
			var k := c + Vector2i(dx, dy)
			if not _cargados.has(k) and hechos < 2:
				_cargar(k)
				hechos += 1
	if hechos == 0:
		for k in _cargados.keys():
			if absi(k.x - c.x) > RADIO_CARGA + 1 or absi(k.y - c.y) > RADIO_CARGA + 1:
				_descargar(k)
				break

func cargar_todo_cerca() -> void:
	var t := tile_de(partida.jugador.position)
	var c := Vector2i(floori(float(t.x) / CHUNK), floori(float(t.y) / CHUNK))
	for dy in range(-RADIO_CARGA, RADIO_CARGA + 1):
		for dx in range(-RADIO_CARGA, RADIO_CARGA + 1):
			if not _cargados.has(c + Vector2i(dx, dy)):
				_cargar(c + Vector2i(dx, dy))

# ---------------------------------------------------------------- objetos de un trozo
func _cargar(c: Vector2i) -> void:
	var reg := {"nodos": [], "obst": [], "eventos": [], "escan": [], "altos": []}   # 0.14: escan = [pos, nombre] para el escáner
	_cargados[c] = reg
	var r := RandomNumberGenerator.new()
	r.seed = _h(c.x, c.y, 91)
	var pl := plan(c)
	var decorado := bool(Opciones.v.get("decorado", true))
	var ev_actual: Dictionary = {}
	if not pl.is_empty():
		var e: Dictionary = D.estructuras[pl.nombre]
		var h := int(pl.h)
		var cen := centro(Vector2i(int(pl.ox) + int(pl.w) / 2, int(pl.oy) + h / 2))
		if str(pl.tipo) != "decor":
			var clave := "ev%d_%d" % [c.x, c.y]
			ev_actual = {"tipo": str(pl.tipo), "pos": cen, "clave": clave, "estado": "hecho" if _gastados.has(clave) else "espera",
				"guardias": [], "spawns": [], "nombre": str(pl.nombre), "trozo": c, "r": maxf(int(pl.w), int(pl.h)) * TW * 0.5}
			vistos[clave] = ev_actual
		var i := 0
		for o in e.objetos:
			var pos := centro(Vector2i(int(pl.ox) + int(floor(float(o[1]))), int(pl.oy) + h - 1 - int(floor(float(o[2])))))
			var nombre := str(o[0])
			if nombre.begins_with("@"):
				if not ev_actual.is_empty():
					ev_actual.spawns.append([nombre, pos, str(o[3]) if o.size() > 3 else "", bool(o[4]) if o.size() > 4 else false])
			elif decorado or str(D.objetos.get(nombre, {}).get("tipo", "decor")) != "decor":
				_poner(nombre, pos, r, reg, "e%d_%d_%d" % [c.x, c.y, i])
			i += 1
		if not ev_actual.is_empty():
			# 0.10.2: el cartel de recompensas de la región marca el sitio (antes no se veía nada hasta acercarse)
			if ev_actual.tipo == "recompensa" and D.get("carteles", {}).has(region) and ev_actual.estado != "hecho":
				_poner(str(D.carteles[region]), cen + Vector2(0, TH * 1.5), r, reg, "c%d_%d" % [c.x, c.y])
			if ev_actual.tipo == "falla" and ev_actual.spawns.is_empty():
				ev_actual.spawns.append(["@falla", cen, "", false])
			eventos.append(ev_actual)
			reg.eventos.append(ev_actual)
	# 0.23.1: abismo (a veces con su puente de plomo), en los trozos sin estructura
	var ab_cfg: Dictionary = D.get("abismos", {})
	var dist_c := Vector2(c.x + 0.5, (c.y + 0.5) * TH / TW).length()
	if pl.is_empty() and dist_c > float(ab_cfg.get("desde_trozos", 2.2)) and r.randf() < float(ab_cfg.get("prob", {}).get(region, 0.0)):
		var rx := r.randf_range(float(ab_cfg.rx[0]), float(ab_cfg.rx[1]))
		var cen_a := centro(Vector2i(c.x * CHUNK + CHUNK / 2, c.y * CHUNK + CHUNK / 2)) + Vector2(r.randf_range(-60, 60), r.randf_range(-40, 40))
		var ab := {"pos": cen_a, "rx": rx, "ry": rx * float(ab_cfg.get("ry_prop", 0.6)), "puente": Vector2.ZERO, "ancho": float(ab_cfg.get("ancho_puente", 54)), "trozo": c}
		if r.randf() < float(ab_cfg.get("prob_puente", 0.75)):
			ab.puente = Vector2.RIGHT.rotated(r.randf_range(-0.5, 0.5) + (PI / 2.0 if r.randf() < 0.3 else 0.0))
		abismos.append(ab)
		reg["abismo"] = ab
		_redibujar_abismos.call_deferred()
	# 0.23.1: huesos que se levantan (esqueletos del original)
	var hu: Dictionary = D.get("esqueletos", {})
	if pl.is_empty() and dist_c > 1.8 and not reg.has("abismo") and r.randf() < float(hu.get("prob", 0.0)):
		var pos_h := centro(Vector2i(c.x * CHUNK + r.randi_range(4, CHUNK - 5), c.y * CHUNK + r.randi_range(4, CHUNK - 5)))
		var clave_h := "hu%d_%d" % [c.x, c.y]
		var evh := {"tipo": "esqueletos", "pos": pos_h, "clave": clave_h, "estado": "hecho" if _gastados.has(clave_h) else "espera", "guardias": [], "spawns": [],
			"nombre": "esqueletos", "trozo": c, "r": 80.0}
		var nn: int = r.randi_range(int(hu.n[0]), int(hu.n[1]))
		for i in nn:
			evh.spawns.append(["@enemigo", pos_h + Vector2(60, 0).rotated(TAU * i / nn), str(hu.tipos[i % hu.tipos.size()]), false])
		if evh.estado != "hecho":
			var hs := Datos.hoja("esqueleto_rompedor", "morir")
			if not hs.is_empty():
				var at := AtlasTexture.new()
				at.atlas = hs.tex
				var fr: int = int(hs.frames) - 1
				at.region = Rect2((fr % int(hs.cols)) * float(hs.w), (fr / int(hs.cols)) * float(hs.h), float(hs.w), float(hs.h))
				var spr := Sprite2D.new()
				spr.texture = at
				spr.centered = false
				spr.offset = -Vector2(hs.pivot[0], hs.pivot[1])
				spr.scale = Vector2.ONE * 0.85
				spr.modulate = Color(0.85, 0.82, 0.78)
				spr.position = pos_h
				partida.entidades.add_child(spr)
				reg.nodos.append(spr)
				evh["nodo"] = spr
		eventos.append(evh)
		reg.eventos.append(evh)
	# objetos del bioma por densidad
	var b: Dictionary = biomas[bioma_en(c.x * CHUNK + CHUNK / 2, c.y * CHUNK + CHUNK / 2)]
	var pesos := {}
	for o in b.objetos:
		pesos[o[0]] = float(o[1])
	if pesos.is_empty():
		return
	var n := int(float(b.densidad) * CHUNK * CHUNK * float(Datos.balance.get("mapa", {}).get("densidad_objetos", 0.85)))
	for i in n:
		var t := Vector2i(c.x * CHUNK + r.randi_range(0, CHUNK - 1), c.y * CHUNK + r.randi_range(0, CHUNK - 1))
		var nombre := _elegir_peso(r, pesos)
		if not pl.is_empty() and t.x >= int(pl.ox) - 1 and t.y >= int(pl.oy) - 1 and t.x <= int(pl.ox) + int(pl.w) and t.y <= int(pl.oy) + int(pl.h):
			continue
		if Vector2(t.x, t.y * TH / TW).length() < 7:
			continue
		var m := material_calc(t.x, t.y)
		if bool(mats[m].agua):
			continue
		var tipo := str(D.objetos.get(nombre, {}).get("tipo", "decor"))
		if not decorado and tipo == "decor":
			continue
		var pos := centro(t) + Vector2(r.randf_range(-0.3, 0.3) * TW, r.randf_range(-0.3, 0.3) * TH)
		if reg.has("abismo") and _dentro_abismo(reg.abismo, pos, 40.0):
			continue
		_poner(nombre, pos, r, reg, "b%d_%d_%d" % [c.x, c.y, i])
	# 0.1: la estatuaria del Imperium sigue en sus ruinas
	if region == "imperium" and decorado and "ruin" in str(b.id) and r.randf() < 0.6:
		var t2 := Vector2i(c.x * CHUNK + r.randi_range(2, CHUNK - 3), c.y * CHUNK + r.randi_range(2, CHUNK - 3))
		if not bool(mats[material_calc(t2.x, t2.y)].agua) and Vector2(t2.x, t2.y * TH / TW).length() > 8:
			_estatua(str(D.decor_01[r.randi() % D.decor_01.size()]), centro(t2), r, reg)

func _poner(nombre: String, pos: Vector2, r: RandomNumberGenerator, reg: Dictionary, clave: String) -> void:
	var o: Dictionary = D.objetos.get(nombre, {})
	if o.is_empty() or o.sprites.is_empty() or _gastados.has(clave):
		return
	var sp: Dictionary = o.sprites[r.randi() % o.sprites.size()]
	if str(o.tipo) == "altar" and not Datos.hoja("altar_mapa", "idle").is_empty():   # 0.23.1: el altar de mapa animado (Spine del original)
		var al = load("res://scripts/juego/animado.gd").new()
		al.poner("altar_mapa", "idle")
		al.scale = Vector2.ONE * 0.9
		al.position = pos
		var nodo_al := Node2D.new()
		nodo_al.position = pos
		partida.entidades.add_child(nodo_al)
		al.position = Vector2.ZERO
		nodo_al.add_child(al)
		reg.nodos.append(nodo_al)
		var it_al := {"tipo": "objeto_altar", "pos": pos, "clave": clave, "estado": "espera", "nodo": nodo_al, "spr": al, "nombre": nombre, "t": 0.0}
		eventos.append(it_al)
		reg.eventos.append(it_al)
		if reg.has("escan"):
			reg.escan.append([pos, nombre])
		return
	var s := Sprite2D.new()
	s.texture = Datos.textura(str(sp.png))
	s.centered = false
	s.offset = -Vector2(float(sp.ancla[0]), float(sp.ancla[1]))
	var esc := 32.0 / float(D.get("ppu_props", 48))
	s.scale = Vector2.ONE * esc
	s.flip_h = r.randf() < 0.5 and str(o.tipo) == "decor"
	if s.flip_h:
		s.offset.x = -(float(sp.tam[0]) - float(sp.ancla[0]))
	s.position = pos
	partida.entidades.add_child(s)
	reg.nodos.append(s)
	if reg.has("escan"):
		reg.escan.append([pos, nombre])
	if float(sp.tam[1]) * esc > float(_cfg.get("alto_translucido", 56.0)) and reg.has("altos"):   # 0.25: árboles y muros que pueden tapar
		reg.altos.append(s)
	var ancho := float(sp.tam[0]) * esc
	if ancho > 18:
		var sh := Sprite2D.new()
		sh.texture = _sombra_tex
		sh.position = pos
		sh.scale = Vector2(ancho / 64.0 * 0.9, ancho / 64.0 * 0.9 * TH / TW)
		sh.z_index = -4
		partida.decor.add_child(sh)
		reg.nodos.append(sh)
	var rad := float(o.radio)
	if rad > 0.0:
		var ob := [pos, rad * TW * 0.85, clave]
		var k := Vector2i(floori(pos.x / CELDA_OB), floori(pos.y / CELDA_OB))
		if not obst.has(k):
			obst[k] = []
		obst[k].append(ob)
		reg.obst.append([k, ob])
	var tipo := str(o.tipo)
	if tipo in ["recurso", "cofre", "altar", "libro"]:
		var it := {"tipo": "objeto_" + tipo, "pos": pos, "clave": clave, "estado": "espera", "nodo": s, "nombre": nombre, "t": 0.0}
		eventos.append(it)
		reg.eventos.append(it)

func _estatua(nombre: String, pos: Vector2, r: RandomNumberGenerator, reg: Dictionary) -> void:
	var s := Sprite2D.new()
	s.texture = Datos.textura("res://assets/decor/%s.png" % nombre)
	s.centered = true
	s.offset = Vector2(0, -s.texture.get_height() * 0.45)
	s.scale = Vector2.ONE * r.randf_range(0.5, 0.65)
	s.flip_h = r.randf() < 0.5
	s.position = pos
	partida.entidades.add_child(s)
	reg.nodos.append(s)

func _descargar(c: Vector2i) -> void:
	var reg: Dictionary = _cargados[c]
	if reg.has("abismo"):
		abismos.erase(reg.abismo)
		_redibujar_abismos()
	for n in reg.nodos:
		if is_instance_valid(n):
			n.queue_free()
	for e in reg.obst:
		var l = obst.get(e[0])
		if l != null:
			l.erase(e[1])
			if l.is_empty():
				obst.erase(e[0])
	for ev in reg.eventos:
		if ev.estado == "activo":
			continue   # un evento en marcha sigue aunque el jugador se aleje
		eventos.erase(ev)
	_cargados.erase(c)

## Quita un objeto (recurso recogido, cofre abierto): no vuelve a salir
func gastar(it: Dictionary) -> void:
	_gastados[str(it.clave)] = true
	it.estado = "hecho"
	var n = it.get("nodo")
	if n != null and is_instance_valid(n):
		var tw: Tween = n.create_tween()
		tw.tween_property(n, "modulate:a", 0.0, 0.35)
		tw.tween_callback(n.queue_free)
	for k in obst.keys():
		var l: Array = obst[k]
		for o in l.duplicate():
			if o[2] == it.clave:
				l.erase(o)

func marcar_hecho(ev: Dictionary) -> void:
	_gastados[str(ev.clave)] = true
	ev.estado = "hecho"
