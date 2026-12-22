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



## Vida y nivel del original. 0.10: en piezas sueltas para el editor de HUD:
##  "vida" figura encapuchada y corazón con la vida · "nivel" nivel y barra de experiencia · "vida_texto" vida / vida máxima
class Estado extends Control:
	var hud: Node
	var parte := "vida"
	const TAM := {"vida": Vector2(236, 150), "nivel": Vector2(150, 70), "vida_texto": Vector2(150, 30)}
	func _init(p: String = "vida") -> void:
		parte = p
		custom_minimum_size = TAM[parte]
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if hud == null or hud.partida == null:
			return
		var p = hud.partida
		var j = p.jugador
		var H = load("res://scripts/ui/hud_piezas.gd")
		match parte:
			"vida":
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
			"nivel":
				# nivel y experiencia: barra de vida de NPC del original, en naranja
				var bx := Rect2(0, 36, 146, 30)
				var fr: Texture2D = H._t("hud-npchealthbar-frame")
				var fx: Texture2D = H._t("hud-npchealthbar-fill-orange")
				if fr:
					draw_texture_rect(fr, bx, false)
				H.relleno_horizontal(self, fx, Rect2(bx.position + Vector2(8, 8), bx.size - Vector2(16, 16)), p.experiencia / maxf(1.0, p.exp_sig))
				H.texto(self, Vector2(2, 28), "Nivel %d" % p.nivel, 26, Estilo.ORO, -1, HORIZONTAL_ALIGNMENT_LEFT, true)
			"vida_texto":
				H.texto(self, Vector2(0, 22), "%d / %d" % [int(j.vida), int(j.vida_max)], 19, Color(0.95, 0.85, 0.8))


## Reloj del Caos del original: el marco y, en su ventana, cómo avanza la partida hacia la calavera.
## 0.10: el marco mantiene su proporción (420x135); los números van aparte (Cronometro) y caben en la ventana.
class Reloj extends Control:
	var hud: Node
	const VENTANA := Rect2(128.0 / 420.0, 12.0 / 135.0, 164.0 / 420.0, 58.0 / 135.0)
	func _init() -> void:
		custom_minimum_size = Vector2(360, 116)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if hud == null or hud.partida == null:
			return
		var H = load("res://scripts/ui/hud_piezas.gd")
		var v := Rect2(VENTANA.position * size, VENTANA.size * size)
		draw_rect(v, Color(0.05, 0.02, 0.04, 0.9))
		var lim := float(Datos.b("mundo", "duracion_min", 30)) * 60.0
		var frac := clampf(float(hud.partida.tiempo) / lim, 0.0, 1.0)
		draw_rect(Rect2(v.position, Vector2(v.size.x * frac, v.size.y)), Color(0.55, 0.1, 0.22, 0.75))
		var fr: Texture2D = H._t("hud-chaosclock-normal-frame")
		if fr:
			draw_texture_rect(fr, Rect2(Vector2.ZERO, size), false)


## 0.10: los números del cronómetro (pieza suelta; por defecto, pegada a la ventana del reloj)
class Cronometro extends Control:
	var hud: Node
	func _init() -> void:
		custom_minimum_size = Vector2(80, 54)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if hud == null or hud.partida == null:
			return
		var H = load("res://scripts/ui/hud_piezas.gd")
		var t := int(hud.partida.tiempo)
		var s := "%02d:%02d" % [t / 60, t % 60]
		var f := Estilo.fuente(true)
		var tam := 40
		while tam > 14 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > size.x - 4:
			tam -= 1
		var alto := f.get_ascent(tam) - f.get_descent(tam) * 0.3
		H.texto(self, Vector2(0, (size.y + alto) * 0.5), s, tam, Color(1, 0.92, 0.82), size.x, HORIZONTAL_ALIGNMENT_CENTER, true)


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
		var lista: Array = p.obj.senales()
		if p.get("jefe_actual") != null and is_instance_valid(p.jefe_actual):
			lista.append([p.jefe_actual.position, "map-icon-chaos-boss"])   # 0.9: flecha al jefe
		if p.get("mapa") != null:
			for ev in p.mapa.eventos:
				if ev.estado == "activo" and str(ev.tipo) in ["falla", "recompensa", "fragmento"]:
					lista.append([ev.pos, {"falla": "map-icon-chaos-rift", "recompensa": "map-icon-bounty", "fragmento": "map-icon-world-fragment"}[str(ev.tipo)]])
		var g = p.get("guia")
		if g != null and g.activa() and g.objetivo != Vector2.INF:   # 1.0.4: flecha dorada de la guía, con la distancia
			var relg: Vector2 = (g.objetivo - cam.position) * cam.zoom
			if not Rect2(-centro + Vector2(30, 30), vp - Vector2(60, 60)).has_point(relg):
				var dg := relg.normalized()
				var kg := minf((centro.x - 60) / maxf(0.001, absf(dg.x)), (centro.y - 60) / maxf(0.001, absf(dg.y)))
				var pg := centro + dg * kg
				var oro := Color(1.0, 0.82, 0.35)
				draw_circle(pg, 30, Color(0.08, 0.05, 0.04, 0.8))
				draw_arc(pg, 30, 0, TAU, 24, oro, 3.0)
				draw_colored_polygon(PackedVector2Array([pg + dg * 44, pg + dg.orthogonal() * 12 + dg * 30, pg - dg.orthogonal() * 12 + dg * 30]), oro)
				H.texto(self, pg + Vector2(-30, 8), "%dm" % int(p.jugador.position.distance_to(g.objetivo) / 32.0), 18, oro, 60, HORIZONTAL_ALIGNMENT_CENTER, true)
		for s in lista:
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

## 0.9: minimapa con el suelo de la región (colores de minimapa del original), eventos, cofres, enemigos y el jefe.
## Los eventos fuera del cuadro y el jefe se quedan pegados al borde. Tras un altar de mapa salen los de alrededor.
class Minimapa extends Control:
	var hud: Node
	const LADO := 190.0
	const TILES := 70.0          # tiles de ancho que abarca
	const ICONOS := {"recompensa": "map-icon-bounty", "fragmento": "map-icon-world-fragment", "falla": "map-icon-chaos-rift",
		"altar": "map-icon-star", "emboscada": "map-icon-enemy-hard", "objeto_altar": "map-icon-star", "objeto_cofre": "map-icon-chest",
		"objeto_recurso": "map-icon-metal"}
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(LADO, LADO)
		size = custom_minimum_size
	var _t := 0.0
	func _process(dt: float) -> void:   # 1.0.11: se redibuja 15 veces por segundo (antes cada cuadro)
		_t -= dt
		if _t <= 0.0:
			_t = 1.0 / 15.0
			queue_redraw()
	func _draw() -> void:
		if hud == null or hud.partida == null or hud.partida.mapa == null or not bool(Opciones.v.get("minimapa", true)):
			return
		var p = hud.partida
		var m = p.mapa
		if m.mini_tex == null:
			return
		var jp: Vector2 = p.jugador.position
		var esc: float = LADO / (TILES * float(m.TW))            # px de minimapa por px de mundo
		var c := Vector2(LADO, LADO) / 2.0
		draw_rect(Rect2(Vector2(-6, -6), Vector2(LADO + 12, LADO + 12)), Color(0.06, 0.04, 0.03, 0.85))
		# suelo: un píxel de la textura = un tile (los tiles no son cuadrados en pantalla)
		var tj: Vector2 = Vector2(jp.x / float(m.TW), jp.y / float(m.TH)) - Vector2(m.origen)
		var alto_tiles: float = TILES * float(m.TW) / float(m.TH)
		var src := Rect2(tj - Vector2(TILES, alto_tiles) / 2.0, Vector2(TILES, alto_tiles))
		draw_texture_rect_region(m.mini_tex, Rect2(Vector2.ZERO, Vector2(LADO, LADO)), src, Color(1, 1, 1, 0.92))
		# enemigos
		var n := 0
		for e in p.enemigos:
			if not e.vivo or e.jefe:
				continue
			var q: Vector2 = c + (e.position - jp) * esc
			if Rect2(Vector2.ZERO, Vector2(LADO, LADO)).has_point(q):
				draw_rect(Rect2(q - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.95, 0.25, 0.2, 0.9) if not e.elite else Color(1, 0.8, 0.2))
				n += 1
				if n > 120:
					break
		# eventos y objetos
		var hechos := {}
		for ev in m.eventos:
			hechos[ev.clave] = true
			if ev.estado == "hecho" or (str(ev.tipo) == "objeto_recurso" and ev.pos.distance_to(jp) > 1400):
				continue
			_icono(c, (ev.pos - jp) * esc, str(ev.tipo), 22.0 if not str(ev.tipo).begins_with("objeto_") else 15.0, ev.estado == "activo")
		for k in m.vistos:
			var ev: Dictionary = m.vistos[k]
			if hechos.has(k) or ev.estado == "hecho" or (not m.revelado and ev.pos.distance_to(jp) > 2200):
				continue
			_icono(c, (ev.pos - jp) * esc, str(ev.tipo), 20.0, false)
		for cf in p.obj.cofres:
			_icono(c, (cf.pos - jp) * esc, "objeto_cofre", 15.0, false)
		# jefe
		if p.jefe_actual != null and is_instance_valid(p.jefe_actual):
			_icono(c, (p.jefe_actual.position - jp) * esc, "jefe", 26.0, true)
		# 1.0.4: objetivo de la guía (línea de ruta y marca dorada que late; pegada al borde si está lejos)
		var g = p.get("guia")
		if g != null and g.activa() and g.objetivo != Vector2.INF:
			var qg: Vector2 = c + (g.objetivo - jp) * esc
			qg = Vector2(clampf(qg.x, 8, LADO - 8), clampf(qg.y, 8, LADO - 8))
			var oro := Color(1.0, 0.82, 0.35)
			draw_dashed_line(c, qg, Color(oro, 0.8), 2.0, 6.0)
			draw_circle(qg, 7.0 + 2.0 * sin(Time.get_ticks_msec() / 160.0), Color(oro, 0.45))
			draw_arc(qg, 7.0, 0, TAU, 16, oro, 2.0)
		# jugador
		var tp: Texture2D = Estilo.tex("map-icon-player1")
		if tp:
			draw_texture_rect(tp, Rect2(c - Vector2(11, 11), Vector2(22, 22)), false)
		else:
			draw_circle(c, 4, Color.WHITE)
		draw_rect(Rect2(Vector2(-6, -6), Vector2(LADO + 12, LADO + 12)), Estilo.NARANJA, false, 3.0)
	func _icono(c: Vector2, rel: Vector2, tipo: String, t: float, activo: bool) -> void:
		var q := c + rel
		var dentro := Rect2(Vector2(6, 6), Vector2(LADO - 12, LADO - 12))
		if not dentro.has_point(q):
			if tipo.begins_with("objeto_"):
				return
			q = Vector2(clampf(q.x, 6, LADO - 6), clampf(q.y, 6, LADO - 6))
			t *= 0.8
		var tex: Texture2D = Estilo.tex("map-icon-chaos-boss" if tipo == "jefe" else str(ICONOS.get(tipo, "map-icon-star")))
		if activo:
			draw_circle(q, t * 0.62, Color(1, 0.3, 0.2, 0.35 + 0.25 * sin(Time.get_ticks_msec() / 150.0)))
		if tex:
			draw_texture_rect(tex, Rect2(q - Vector2(t, t) / 2.0, Vector2(t, t)), false)
		else:
			draw_circle(q, t * 0.3, Estilo.NARANJA)


## 0.11: botón de esquiva con las cargas del original (dodge-container / dodge-bar). Tocar = esquiva;
## mantener = correr (más rápido, sin disparar).
class Esquiva extends Control:
	var hud: Node
	var _dedo := -2
	const R := 58.0
	func _init() -> void:
		custom_minimum_size = Vector2(R * 2 + 8, R * 2 + 44)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _gui_input(ev: InputEvent) -> void:
		if hud == null or hud.partida == null or hud.partida.en_pausa:
			return
		if ev is InputEventScreenTouch:
			if ev.pressed and _dedo == -2:
				_dedo = ev.index
				hud.partida.boton_esquiva(true)
			elif not ev.pressed and ev.index == _dedo:
				_dedo = -2
				hud.partida.boton_esquiva(false)
			accept_event()
		elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			hud.partida.boton_esquiva(ev.pressed)
			accept_event()
	func soltar() -> void:
		if _dedo != -2 and hud and hud.partida:
			hud.partida.boton_esquiva(false)
		_dedo = -2
	func _draw() -> void:
		if hud == null or hud.partida == null:
			return
		var H = load("res://scripts/ui/hud_piezas.gd")
		var j = hud.partida.jugador
		var c := Vector2(R + 4, R + 4)
		var lista: bool = j.esq_cargas >= 1.0
		draw_circle(c, R, Color(0.1, 0.06, 0.05, 0.55 if lista else 0.35))
		draw_arc(c, R, 0, TAU, 48, Estilo.NARANJA if lista else Color(0.5, 0.4, 0.35), 4.0, true)
		if j.corriendo:
			draw_arc(c, R - 7, 0, TAU, 48, Color(1, 0.85, 0.4, 0.8), 3.0, true)
		H.texto(self, c + Vector2(-R, 12), "»", 54, Estilo.ORO if lista else Color(0.6, 0.55, 0.5), R * 2, HORIZONTAL_ALIGNMENT_CENTER, true)
		# cargas del original, debajo
		var caja: Texture2D = H._t("dodge-container")
		var barra: Texture2D = H._t("dodge-bar")
		var n: int = j.esq_max()
		var w := 46.0
		var h := w * 54.0 / 95.0
		var x0 := c.x - (n * w + (n - 1) * 4) / 2.0
		for i in n:
			var r := Rect2(Vector2(x0 + i * (w + 4), R * 2 + 12), Vector2(w, h))
			if caja:
				draw_texture_rect(caja, r, false)
			var f := clampf(j.esq_cargas - i, 0.0, 1.0)
			if barra and f > 0.0:
				var rb := Rect2(r.position + Vector2(w * 0.07, h * 0.0), Vector2(w * 0.82 * f, h * 0.9))
				draw_texture_rect_region(barra, rb, Rect2(0, 0, barra.get_width() * f, barra.get_height()), Color(1, 1, 1, 1.0 if f >= 1.0 else 0.5))


## 0.11: cambio rápido de arma (botón del banco de carga del original). Solo se ve con 2 armas o más.
class CambioArma extends Control:
	var hud: Node
	func _init() -> void:
		custom_minimum_size = Vector2(96, 60)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _gui_input(ev: InputEvent) -> void:
		if bool(Opciones.v.get("hud_dinamico", false)) and hud and hud.editor == null:
			return
		if (ev is InputEventScreenTouch or ev is InputEventMouseButton) and ev.pressed and hud and hud.partida and not hud.partida.en_pausa:
			hud.partida.jugador.cambiar_arma()
			accept_event()
	func _draw() -> void:
		if hud == null or hud.partida == null:
			return
		var j = hud.partida.jugador
		var en_editor: bool = hud.editor != null
		if (j.armas.size() < 2 or bool(Opciones.v.get("hud_dinamico", false))) and not en_editor:
			return   # 1.0.3: con el HUD dinámico el arma cambia sola y el botón se oculta
		var H = load("res://scripts/ui/hud_piezas.gd")
		var t: Texture2D = H._t("loadingbench-button-swap")
		if t:
			draw_texture_rect(t, Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, 0.9))
		if j.armas.size() >= 2:
			H.texto(self, Vector2(size.x - 22, size.y - 2), "%d" % j.armas.size(), 20, Color.WHITE, -1, HORIZONTAL_ALIGNMENT_LEFT, true)


## 0.17: reloj del Caos (reloj de arena del original, cuenta atrás, nivel de Caos y barra)
class RelojCaos extends Control:
	var hud: Node
	func _init() -> void:
		custom_minimum_size = Vector2(200, 64)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if hud and hud.partida and hud.partida.get("sinfin") != null:   # 0.24: Sin Fin: oleada y lo que queda
			var Hs = load("res://scripts/ui/hud_piezas.gd")
			var sf = hud.partida.sinfin
			var cs := Color(0.85, 0.2, 0.55) if not sf.en_descanso else Color(0.5, 0.8, 1.0)
			draw_rect(Rect2(Vector2(4, 6), Vector2(size.x - 8, size.y - 12)), Color(0.08, 0.02, 0.06, 0.78))
			draw_rect(Rect2(Vector2(4, size.y - 14), Vector2((size.x - 8) * sf.fraccion(), 6)), cs)
			draw_rect(Rect2(Vector2(4, 6), Vector2(size.x - 8, size.y - 12)), Color(0.85, 0.35, 0.6, 0.8), false, 2.0)
			Hs.texto(self, Vector2(12, 38), sf.texto(), 26, Color(1, 0.85, 0.92), int(size.x - 20), HORIZONTAL_ALIGNMENT_LEFT, true)
			return
		if hud == null or hud.partida == null or hud.partida.get("caos") == null or not hud.partida.caos.activo:
			return
		var H = load("res://scripts/ui/hud_piezas.gd")
		var c = hud.partida.caos
		var lib: bool = c.liberado
		var frac: float = clampf(c.t / float(c.D.get("inicio", 720)), 0.0, 1.0)
		var pulso := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 150.0)
		draw_rect(Rect2(Vector2(4, 6), Vector2(size.x - 8, size.y - 12)), Color(0.08, 0.02, 0.06, 0.78))
		var col := Color(0.85, 0.2, 0.55) if not lib else Color(1.0, 0.2 + 0.3 * pulso, 0.5)
		if lib:
			draw_rect(Rect2(Vector2(4, size.y - 14), Vector2(size.x - 8, 6)), col)
		else:
			draw_rect(Rect2(Vector2(4, size.y - 14), Vector2((size.x - 8) * frac, 6)), col)
		draw_rect(Rect2(Vector2(4, 6), Vector2(size.x - 8, size.y - 12)), Color(0.85, 0.35, 0.6, 0.8), false, 2.0)
		var rj: Texture2D = Datos.textura(str(c.D.get("hud", {}).get("reloj", "")))
		if rj:
			draw_texture_rect(rj, Rect2(Vector2(10, 10), Vector2(24, 36)), false, col)
		H.texto(self, Vector2(42, 38), c.texto(), 30, Color(1, 0.85, 0.92) if not (c.t < 60.0 and not lib) else Color(1, 0.4 + 0.4 * pulso, 0.5), -1, HORIZONTAL_ALIGNMENT_LEFT, true)
		if lib:
			H.texto(self, Vector2(size.x - 84, 34), "¡CAOS!", 20, Color(1, 0.4 + 0.4 * pulso, 0.6), 76, HORIZONTAL_ALIGNMENT_RIGHT, true)
		elif c.nivel > 0:
			H.texto(self, Vector2(size.x - 64, 34), "Caos %d" % c.nivel, 18, Color(1, 0.6, 0.8), 60, HORIZONTAL_ALIGNMENT_RIGHT, true)


## 1.0.4: panel de la guía: paso de la misión, qué hacer y objetivo del halo. Tocarlo cambia de objetivo.
class GuiaPanel extends Control:
	var hud: Node
	func _init() -> void:
		custom_minimum_size = Vector2(360, 160)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _gui_input(ev: InputEvent) -> void:
		if (ev is InputEventScreenTouch or ev is InputEventMouseButton) and ev.pressed and hud and hud.editor == null and hud.partida.guia != null:
			hud.partida.guia.cambiar()
			accept_event()
	func _draw() -> void:
		if hud == null or hud.partida == null or hud.partida.get("guia") == null:
			return
		var g = hud.partida.guia
		if not g.activa() and hud.editor == null:
			return
		var H = load("res://scripts/ui/hud_piezas.gd")
		var oro := Color(1.0, 0.82, 0.35)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.04, 0.03, 0.72))
		draw_rect(Rect2(Vector2.ZERO, size), oro, false, 2.0)
		var m: String = g.mision_txt if g.mision_txt != "" else "Sin misiones pendientes"
		H.texto(self, Vector2(8, 22), m, 17, oro, size.x - 16, HORIZONTAL_ALIGNMENT_LEFT, true)
		var f := Estilo.fuente(false)
		draw_multiline_string_outline(f, Vector2(8, 42), g.instruccion, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 14, 2, 4, Color(0.05, 0.02, 0.01))
		draw_multiline_string(f, Vector2(8, 42), g.instruccion, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 14, 2, Color(0.92, 0.9, 0.85))
		var o: String = ("→ " + g.objetivo_txt) if g.objetivo_txt != "" else "→ sin objetivo en este mapa"
		if g.fuente_txt != "":
			o += "\n" + g.fuente_txt
		draw_multiline_string_outline(f, Vector2(8, 84), o, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 14, 4, 4, Color(0.05, 0.02, 0.01))
		draw_multiline_string(f, Vector2(8, 84), o, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 14, 4, Color(0.75, 1.0, 0.7))
		if not g.materiales.is_empty():
			H.texto(self, Vector2(8, size.y - 6), "toca: %d/%d" % [g.eleccion, g.materiales.size()], 13, Color(1, 1, 1, 0.7), size.x - 16, HORIZONTAL_ALIGNMENT_RIGHT)
