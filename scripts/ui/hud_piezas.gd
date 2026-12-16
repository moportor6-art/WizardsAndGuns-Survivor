extends RefCounted
## 0.7: piezas del HUD con el arte original del cliente (hud-bottombar, reloj del Caos, barra de jefe, cinturón de pociones).
## Cada pieza es un Control que se dibuja solo y va dentro de un bloque del editor de HUD.

const Estilo := preload("res://scripts/ui/estilo.gd")

static func _t(n: String) -> Texture2D:
	return Estilo.tex(n)

static func texto(c: CanvasItem, pos: Vector2, s: String, tam: int, col: Color = Estilo.TEXTO, ancho: float = -1, al := HORIZONTAL_ALIGNMENT_LEFT, negra := false) -> void:
	var f := Estilo.fuente(negra)
	c.draw_string_outline(f, pos, s, al, ancho, tam, maxi(4, tam / 4), Color(0.05, 0.02, 0.01))
	c.draw_string(f, pos, s, al, ancho, tam, col)

## Dibuja la parte de abajo de una textura (relleno que sube con el valor, como el corazón del original)
static func relleno_vertical(c: CanvasItem, tx: Texture2D, r: Rect2, frac: float) -> void:
	frac = clampf(frac, 0.0, 1.0)
	if tx == null or frac <= 0.0:
		return
	var h := tx.get_height() * frac
	var src := Rect2(0, tx.get_height() - h, tx.get_width(), h)
	var dst := Rect2(r.position.x, r.position.y + r.size.y * (1.0 - frac), r.size.x, r.size.y * frac)
	c.draw_texture_rect_region(tx, dst, src)

static func relleno_horizontal(c: CanvasItem, tx: Texture2D, r: Rect2, frac: float, col := Color.WHITE) -> void:
	frac = clampf(frac, 0.0, 1.0)
	if tx == null or frac <= 0.0:
		return
	var w := tx.get_width() * frac
	c.draw_texture_rect_region(tx, Rect2(r.position, Vector2(r.size.x * frac, r.size.y)), Rect2(0, 0, w, tx.get_height()), col)


## Vida y nivel: la figura encapuchada y el corazón del original, con la vida llenándolo; debajo, la experiencia
class Estado extends Control:
	var hud: Node
	func _init() -> void:
		custom_minimum_size = Vector2(390, 150)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if hud == null or hud.partida == null:
			return
		var p = hud.partida
		var j = p.jugador
		var H = load("res://scripts/ui/hud_piezas.gd")
		var fig: Texture2D = H._t("hud-bottombar-hoodedfigure01")
		if fig:
			draw_texture_rect(fig, Rect2(0, 22, 128, 124), false, Color(1, 1, 1, 0.95))
		# corazón: marco, relleno (verde con regeneración de poción, amarillo con poca vida) y aviso de poca vida
		var frac: float = j.vida / maxf(1.0, j.vida_max)
		var rc := Rect2(84, 10, 150, 128)
		var bajo: Texture2D = H._t("hud-bottombar-health-lowhealth")
		if frac < 0.25 and bajo:
			draw_texture_rect(bajo, Rect2(rc.position - Vector2(22, 16), rc.size + Vector2(44, 34)), false, Color(1, 1, 1, 0.55 + 0.45 * sin(p.tiempo * 7.0)))
		var fill := "hud-bottombar-health-fill"
		for e in j.estados:
			if str(e.get("tipo", "")) == "regen":
				fill = "hud-bottombar-health-fill-green"
		if frac < 0.25:
			fill = "hud-bottombar-health-fill-yellow"
		# el marco del original es el corazón vacío: el relleno (154x121) va encima, centrado en él (178x151)
		var marco: Texture2D = H._t("hud-bottombar-health-frame")
		if marco:
			draw_texture_rect(marco, rc, false)
		var interior := Rect2(rc.position + rc.size * Vector2(12.0 / 178.0, 15.0 / 151.0), rc.size * Vector2(154.0 / 178.0, 121.0 / 151.0))
		H.relleno_vertical(self, H._t(fill), interior, frac)
		H.texto(self, rc.position + Vector2(0, rc.size.y * 0.6), "%d" % int(j.vida), 30, Color(1, 1, 1), rc.size.x, HORIZONTAL_ALIGNMENT_CENTER, true)
		# nivel y experiencia: barra de vida de NPC del original, en naranja
		var bx := Rect2(240, 54, 146, 30)
		var fr: Texture2D = H._t("hud-npchealthbar-frame")
		var fx: Texture2D = H._t("hud-npchealthbar-fill-orange")
		if fr:
			draw_texture_rect(fr, bx, false)
		H.relleno_horizontal(self, fx, Rect2(bx.position + Vector2(8, 8), bx.size - Vector2(16, 16)), p.experiencia / maxf(1.0, p.exp_sig))
		H.texto(self, Vector2(242, 46), "Nivel %d" % p.nivel, 26, Estilo.ORO, -1, HORIZONTAL_ALIGNMENT_LEFT, true)
		H.texto(self, Vector2(242, 112), "%d / %d" % [int(j.vida), int(j.vida_max)], 19, Color(0.95, 0.85, 0.8))
		# efectos activos (pociones): icono y segundos
		var x := 242.0
		for e in j.estados:
			var ic: Texture2D = H._t("speed-up" if str(e.get("tipo", "")) == "velocidad" else "hud-staticon-heal")
			if ic:
				draw_texture_rect(ic, Rect2(x, 120, 22, 28), false)
			H.texto(self, Vector2(x + 22, 144), "%d" % int(ceil(float(e.t))), 16)
			x += 52.0


## Reloj del Caos del original con el tiempo de la partida
class Reloj extends Control:
	var hud: Node
	func _init() -> void:
		custom_minimum_size = Vector2(300, 96)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if hud == null or hud.partida == null:
			return
		var H = load("res://scripts/ui/hud_piezas.gd")
		var fr: Texture2D = H._t("hud-chaosclock-normal-frame")
		if fr:
			draw_texture_rect(fr, Rect2(Vector2.ZERO, size), false)
		var t := int(hud.partida.tiempo)
		H.texto(self, Vector2(size.x * 0.17, size.y * 0.8), "%02d:%02d" % [t / 60, t % 60], 38, Color(1, 0.92, 0.82), size.x * 0.52, HORIZONTAL_ALIGNMENT_CENTER, true)


## Barra de jefe del original (marco con calavera) con su nombre
class Jefe extends Control:
	var hud: Node
	var jefe: Node2D
	func _init() -> void:
		custom_minimum_size = Vector2(620, 160)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var H = load("res://scripts/ui/hud_piezas.gd")
		var vivo: bool = jefe != null and is_instance_valid(jefe) and jefe.vivo
		var frac: float = clampf(jefe.vida / maxf(1.0, jefe.vida_max), 0.0, 1.0) if vivo else 1.0
		var fr: Texture2D = H._t("boss-health-bar")
		var r := Rect2(0, 32, size.x, size.x * 0.251)
		var dentro := Rect2(r.position + Vector2(r.size.x * 0.185, r.size.y * 0.2), Vector2(r.size.x * 0.63, r.size.y * 0.25))
		if fr:
			draw_texture_rect(fr, r, false)
		H.relleno_horizontal(self, H._t("hud-npchealthbar-fill-red"), dentro, frac)
		var nombre := str(jefe.d.get("nombre", "")) if vivo else "Jefe"
		H.texto(self, Vector2(0, 30), nombre, 30, Estilo.ORO, size.x, HORIZONTAL_ALIGNMENT_CENTER, true)


## Cinturón de pociones: hasta 4 huecos con el icono original, cuántas quedan y la recarga; tocar = beber
class Cinturon extends Control:
	var hud: Node
	const HUECO := Vector2(78, 104)
	func _init() -> void:
		custom_minimum_size = Vector2(HUECO.x * 4 + 18, HUECO.y + 8)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _gui_input(ev: InputEvent) -> void:
		if (ev is InputEventScreenTouch or ev is InputEventMouseButton) and ev.pressed and hud and hud.partida and not hud.partida.en_pausa:
			var i := int(ev.position.x / (HUECO.x + 6))
			hud.partida.jugador.usar_pocion(i)
			accept_event()
	func _draw() -> void:
		if hud == null or hud.partida == null:
			return
		var H = load("res://scripts/ui/hud_piezas.gd")
		var j = hud.partida.jugador
		var marco: Texture2D = H._t("potion-container")
		for i in j.MAX_POCIONES:
			var r := Rect2(Vector2(i * (HUECO.x + 6), 4), HUECO)
			if marco:
				draw_texture_rect(marco, r, false, Color(1, 1, 1, 0.9 if i < j.pociones.size() else 0.45))
			if i >= j.pociones.size():
				continue
			var po: Dictionary = j.pociones[i]
			var ic: Texture2D = Datos.icono_objeto("pocion", str(po.id))
			if ic:
				var lado := 62.0
				draw_texture_rect(ic, Rect2(r.position + Vector2((HUECO.x - lado) / 2, 22), Vector2(lado, lado)), false, Color(1, 1, 1, 0.45 if j.espera_pocion > 0 else 1.0))
			H.texto(self, r.position + Vector2(HUECO.x - 26, HUECO.y - 6), "%d" % int(po.n), 24, Color(1, 1, 1), -1, HORIZONTAL_ALIGNMENT_LEFT, true)
			if j.vida < j.vida_max * 0.3 and str(po.id).begins_with("healing"):
				draw_rect(r.grow(-6), Color(1, 0.3, 0.2, 0.18 + 0.12 * sin(hud.partida.tiempo * 8.0)))


## Flechas en el borde de la pantalla hacia los cofres y la forja del Armero (iconos de mapa del original)
class Senales extends Control:
	var hud: Node
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	func _draw() -> void:
		if hud == null or hud.partida == null or hud.partida.obj == null:
			return
		var p = hud.partida
		var vp := get_viewport_rect().size
		var cam: Camera2D = p.camara
		var centro := vp / 2.0
		var H = load("res://scripts/ui/hud_piezas.gd")
		for s in p.obj.senales():
			var rel: Vector2 = (s[0] - cam.position) * cam.zoom
			var en_pantalla := Rect2(-centro + Vector2(30, 30), vp - Vector2(60, 60)).has_point(rel)
			if en_pantalla:
				continue
			var dir := rel.normalized()
			var k := minf((centro.x - 60) / maxf(0.001, absf(dir.x)), (centro.y - 60) / maxf(0.001, absf(dir.y)))
			var pos := centro + dir * k
			var ic: Texture2D = H._t(str(s[1]))
			draw_circle(pos, 30, Color(0.08, 0.05, 0.04, 0.75))
			draw_arc(pos, 30, 0, TAU, 24, Estilo.NARANJA, 3.0)
			draw_colored_polygon(PackedVector2Array([pos + dir * 44, pos + dir.orthogonal() * 12 + dir * 30, pos - dir.orthogonal() * 12 + dir * 30]), Estilo.NARANJA)
			if ic:
				draw_texture_rect(ic, Rect2(pos - Vector2(22, 22), Vector2(44, 44)), false)
