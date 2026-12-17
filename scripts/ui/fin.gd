extends Control
## Pantalla de victoria o derrota con las estadísticas de la partida.

var partida: Node2D
const Estilo := preload("res://scripts/ui/estilo.gd")   # 0.7: ventana del original

func _ready() -> void:
	theme = Estilo.tema()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.04, 0.8)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	var vp := get_viewport().get_visible_rect().size
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Estilo.ventana())
	panel.custom_minimum_size = Vector2(minf(vp.x - 30, 680.0), 0)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	# 0.10.3: el jefe final de la región jugada (antes decía siempre Isa Gladwell)
	var jf := "el jefe final"
	for j in Datos.regiones.get(Datos.region, {}).get("jefes", []):
		if bool(j.get("final", false)):
			jf = str(j.get("nombre", jf))
	var t := Estilo.titulo("¡Victoria! Derrotaste a %s" % jf if partida.victoria else "Has caído", 44, Estilo.ORO if partida.victoria else Color(1, 0.45, 0.4))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	v.add_child(Estilo.separador())
	var s := int(partida.tiempo)
	var est := Label.new()
	est.text = "Tiempo %02d:%02d\nNivel %d · Bajas %d · Oro %d\nDaño total %d\nBalas: %s" % [s / 60, s % 60, partida.nivel, partida.bajas, partida.oro, int(partida.dano_total),
		", ".join(partida.jugador.tambor.map(func(id): return str(Datos.balas.get(id, {}).get("nombre", id))))]
	# 0.5: arcana ganada para los árboles de investigación
	for ab in partida.abierto:   # 0.10.3
		est.text += "\n» " + str(ab)
	est.text += "\nArcana +%d (tienes %d) · Investigación en el menú" % [int(partida.arcana), int(Datos.progreso.get("arcana", 0))]
	est.add_theme_font_size_override("font_size", 22)
	est.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	est.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(est)
	v.add_child(Estilo.separador())
	for b in [["Otra partida", func(): get_tree().reload_current_scene()], ["Menú principal", func(): partida.salir_al_menu()]]:
		var bt := Button.new()
		bt.text = b[0]
		if b[0] == "Otra partida":
			Estilo.boton_principal(bt)
		bt.custom_minimum_size = Vector2(0, 70)
		bt.add_theme_font_size_override("font_size", 28)
		bt.pressed.connect(b[1])
		v.add_child(bt)
