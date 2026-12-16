extends Control
## Tambor de la pistola: las recámaras en círculo con el icono original de cada bala, la siguiente resaltada y la recarga.

var hud: Node

func _draw() -> void:
	if hud == null or hud.partida == null:
		return
	var j = hud.partida.jugador
	var r := size.x * 0.5 - 14
	var c := Vector2(size.x / 2, r + 14)
	draw_circle(c, r + 6, Color(0.08, 0.06, 0.05, 0.55))
	draw_arc(c, r + 6, 0, TAU, 48, Color(0.55, 0.42, 0.3, 0.9), 3.0)
	# recarga
	if j.recargando > 0:
		draw_arc(c, r + 12, -PI / 2, -PI / 2 + TAU * j.progreso_recarga(), 48, Color(1, 0.85, 0.4), 6.0)
	var n: int = j.recamaras
	var ic := r * 0.42
	for i in n:
		var ang := -PI / 2 + TAU * i / n
		var p := c + Vector2(r * 0.62, 0).rotated(ang) if n > 1 else c
		var lleno: bool = i < j.tambor.size()
		draw_circle(p, ic * 0.62, Color(0.02, 0.02, 0.02, 0.7))
		draw_arc(p, ic * 0.62, 0, TAU, 24, Color(0.75, 0.6, 0.4, 0.8), 2.0)
		if lleno:
			var id: String = j.tambor[i]
			var tx: Texture2D = Datos.icono_bala(id)
			if tx:
				draw_texture_rect(tx, Rect2(p - Vector2(ic, ic) * 0.62, Vector2(ic, ic) * 1.24), false)
			var siguiente: int = j._siguiente % maxi(1, j.tambor.size())
			if i == siguiente and j.recargando <= 0:
				draw_arc(p, ic * 0.7, 0, TAU, 24, Color(1, 0.9, 0.5), 3.0)
	# tiros que quedan en el tambor
	var f := ThemeDB.fallback_font
	var txt := "Recargando" if j.recargando > 0 else "%d/%d" % [j._tiros, j.tam_tambor()]
	draw_string_outline(f, c + Vector2(-60, r + 30), txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 18, 5, Color.BLACK)
	draw_string(f, c + Vector2(-60, r + 30), txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 18, Color(1, 0.92, 0.75))
