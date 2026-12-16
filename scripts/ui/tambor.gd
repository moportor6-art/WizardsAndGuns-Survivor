extends Control
## Tambor del arma principal: recámaras en círculo con el icono original de cada bala y sus pólvoras,
## la siguiente resaltada y la recarga. 0.3: las otras armas salen en pequeño arriba. Tocarlo abre el editor de tambor.

var hud: Node
const Estilo := preload("res://scripts/ui/estilo.gd")   # 0.7: piezas y fuente del original

func _gui_input(ev: InputEvent) -> void:
	if (ev is InputEventScreenTouch or ev is InputEventMouseButton) and ev.pressed and hud and hud.partida and not hud.partida.terminada:
		hud.abrir_editor_tambor()
		accept_event()

func _draw() -> void:
	if hud == null or hud.partida == null:
		return
	var j = hud.partida.jugador
	if j.armas.is_empty():
		return
	var a = j.armas[0]
	var r := size.x * 0.5 - 14
	var c := Vector2(size.x / 2, r + 14)
	draw_circle(c, r + 6, Color(0.09, 0.06, 0.05, 0.78))
	draw_arc(c, r + 6, 0, TAU, 48, Color(0.55, 0.32, 0.14, 0.95), 4.0)
	draw_arc(c, r - 2, 0, TAU, 48, Color(0.3, 0.18, 0.1, 0.8), 2.0)
	_dibujar_tambor(a, c, r)
	# 0.7: barra de recarga del original (marco y relleno) y balas que quedan
	var f := Estilo.fuente(true)
	var br := Rect2(c + Vector2(-80, r + 14), Vector2(160, 32))
	var marco: Texture2D = Estilo.tex("reloadbar-normal")
	var lleno: Texture2D = Estilo.tex("reloadbar-success")
	var frac: float = a.progreso_recarga(j) if a.recargando > 0 else float(a.tiros) / maxf(1.0, float(a.tam_tambor()))
	if lleno:
		draw_texture_rect_region(lleno, Rect2(br.position, Vector2(br.size.x * clampf(frac, 0.0, 1.0), br.size.y)), Rect2(0, 0, lleno.get_width() * clampf(frac, 0.0, 1.0), lleno.get_height()), Color(1, 1, 1, 0.9) if a.recargando > 0 else Color(1, 0.75, 0.4, 0.9))
	if marco:
		draw_texture_rect(marco, br, false)
	var txt := "Recargando" if a.recargando > 0 else "%d/%d" % [a.tiros, a.tam_tambor()]
	draw_string_outline(f, br.position + Vector2(0, 58), txt, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 22, 6, Color.BLACK)
	draw_string(f, br.position + Vector2(0, 58), txt, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 22, Color(1, 0.92, 0.75))
	# las otras armas, en pequeño
	for i in range(1, j.armas.size()):
		var o = j.armas[i]
		var pc := Vector2(26 + (i - 1) * 52, 26)
		draw_circle(pc, 24, Color(0.08, 0.06, 0.05, 0.75))
		draw_arc(pc, 24, 0, TAU, 24, Color(0.55, 0.42, 0.3, 0.9), 2.0)
		var tx: Texture2D = o.icono()
		if tx:
			draw_texture_rect(tx, Rect2(pc - Vector2(20, 20), Vector2(40, 40)), false)
		if o.recargando > 0:
			draw_arc(pc, 27, -PI / 2, -PI / 2 + TAU * o.progreso_recarga(j), 24, Color(1, 0.85, 0.4), 3.0)
		var t2 := "%d" % o.cargadas()
		draw_string_outline(f, pc + Vector2(8, 22), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color.BLACK)
		draw_string(f, pc + Vector2(8, 22), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)

func _dibujar_tambor(a, c: Vector2, r: float) -> void:
	var n: int = a.recamaras.size()
	var ic := r * (0.42 if n > 1 else 0.6)
	for i in n:
		var ang := -PI / 2 + TAU * i / n
		var p := c + Vector2(r * 0.62, 0).rotated(ang) if n > 1 else c
		var cam: Dictionary = a.recamaras[i]
		draw_circle(p, ic * 0.62, Color(0.02, 0.02, 0.02, 0.7))
		draw_arc(p, ic * 0.62, 0, TAU, 24, Color(0.75, 0.6, 0.4, 0.8), 2.0)
		if str(cam.bala) != "":
			var tx: Texture2D = Datos.icono_bala(str(cam.bala))
			if tx:
				draw_texture_rect(tx, Rect2(p - Vector2(ic, ic) * 0.62, Vector2(ic, ic) * 1.24), false)
			# pólvoras cargadas en la recámara
			for k in cam.polvoras.size():
				var pp := p + Vector2(ic * 0.55, ic * 0.4) + Vector2(-k * ic * 0.45, 0)
				var tp: Texture2D = Datos.icono_polvora(str(cam.polvoras[k]))
				draw_circle(pp, ic * 0.24, Color(0.1, 0.08, 0.05, 0.9))
				if tp:
					draw_texture_rect(tp, Rect2(pp - Vector2(ic, ic) * 0.22, Vector2(ic, ic) * 0.44), false)
			if i == a.siguiente % maxi(1, n) and a.recargando <= 0:
				var anillo: Texture2D = Estilo.tex("equipped-gun")
				if anillo:
					draw_texture_rect(anillo, Rect2(p - Vector2(ic, ic) * 0.82, Vector2(ic, ic) * 1.64), false)
				else:
					draw_arc(p, ic * 0.7, 0, TAU, 24, Color(1, 0.9, 0.5), 3.0)
