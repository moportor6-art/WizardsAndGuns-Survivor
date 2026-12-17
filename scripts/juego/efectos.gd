extends RefCounted
## 0.10.2: efectos de partículas del original (disparo, impacto y proyectil de cada familia de bala y nivel),
## pre-renderizados desde sus ParticleSystem (tools/vfx) a hojas de fotogramas: en el móvil son sprites animados.
## Estilo Original (estos) o Remaster (el dibujado del port), y calidad de partículas: Opciones > Mod Plus.
## Los aditivos se pintan en una capa con mezcla aditiva, como en el original.

var p: Node2D
var D: Dictionary = {}
var vivos: Array = []          # [nombre, pos, ang, t, escala]
var capa_suma: Node2D
var _tex: Dictionary = {}
const TOPE := {"alta": 70, "media": 35, "baja": 14, "no": 0}

func _init(partida: Node2D) -> void:
	p = partida
	D = Datos._json("res://data/efectos.json")
	capa_suma = Node2D.new()
	capa_suma.z_index = 6
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	capa_suma.material = m
	capa_suma.draw.connect(_dibujar_suma)
	p.add_child(capa_suma)

static func original() -> bool:
	return str(Opciones.v.get("estilo_efectos", "original")) == "original"

static func calidad() -> String:
	return str(Opciones.v.get("particulas", "alta"))

## Efecto de la familia y el tipo ("Muzzle", "Hit", "Projectile") para el nivel de la bala
func nombre(familia: String, tipo: String, nivel: int) -> String:
	var l: Array = D.get("familias", {}).get(familia, {}).get(tipo, [])
	if l.is_empty():
		return ""
	return str(l[clampi(nivel, 1, l.size()) - 1])

func lanzar(familia: String, tipo: String, nivel: int, pos: Vector2, ang: float, escala := 1.0) -> void:
	if not original() or vivos.size() >= int(TOPE.get(calidad(), 70)):
		return
	var n := nombre(familia, tipo, nivel)
	if n == "":
		return
	vivos.append([n, pos, ang, 0.0, escala])

func paso(dt: float) -> void:
	if vivos.is_empty():
		return
	var w := 0
	for i in vivos.size():
		var v: Array = vivos[i]
		v[3] += dt
		var d: Dictionary = D.efectos.get(v[0], {})
		if v[3] < float(d.get("frames", 0)) / float(d.get("fps", 20)):
			vivos[w] = v
			w += 1
	vivos.resize(w)
	capa_suma.queue_redraw()

func textura(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = Datos.textura(str(D.efectos[n].png))
	return _tex[n]

## Pinta un fotograma de un efecto (centrado en su ancla, girado hacia donde va la bala)
func pintar(c: CanvasItem, n: String, pos: Vector2, ang: float, t: float, escala: float, bucle: bool) -> void:
	var d: Dictionary = D.efectos.get(n, {})
	if d.is_empty():
		return
	var nf := int(d.frames)
	var f := int(t * float(d.fps))
	f = f % nf if bucle else mini(f, nf - 1)
	var w := float(d.w); var h := float(d.h); var cols := int(d.cols)
	var src := Rect2((f % cols) * w, (f / cols) * h, w, h)
	var flip := absf(wrapf(ang, -PI, PI)) > PI / 2
	c.draw_set_transform(pos, ang, Vector2(escala, -escala if flip else escala))
	c.draw_texture_rect_region(textura(n), Rect2(-Vector2(float(d.ancla[0]), float(d.ancla[1])), Vector2(w, h)), src)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Capa normal (efectos de mezcla alfa): la llama partida._dibujar
func dibujar(c: CanvasItem) -> void:
	for v in vivos:
		if not bool(D.efectos[v[0]].get("aditivo", false)):
			pintar(c, v[0], v[1], v[2], v[3], v[4], false)

func _dibujar_suma() -> void:
	for v in vivos:
		if bool(D.efectos[v[0]].get("aditivo", false)):
			pintar(capa_suma, v[0], v[1], v[2], v[3], v[4], false)
	# proyectiles del original (los aditivos) en la misma capa
	if original() and calidad() != "no":
		for b in p.balas:
			_proyectil(capa_suma, b, true)

func dibujar_proyectiles(c: CanvasItem) -> void:
	for b in p.balas:
		_proyectil(c, b, false)

## Devuelve true si la bala tiene proyectil del original (entonces no se pinta el círculo del Remaster)
func tiene_proyectil(b) -> bool:
	return original() and calidad() != "no" and nombre(b.familia, "Projectile", b.nivel) != ""

func _proyectil(c: CanvasItem, b, suma: bool) -> void:
	if not tiene_proyectil(b):
		return
	var n := nombre(b.familia, "Projectile", b.nivel)
	if bool(D.efectos[n].get("aditivo", false)) != suma:
		return
	var ang: float = b.vel.angle() if b.vel != Vector2.ZERO else 0.0
	pintar(c, n, b.pos, ang, p.tiempo + b.fase, 0.8, true)
