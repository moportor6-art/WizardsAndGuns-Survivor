extends Control
## Pantalla de victoria o derrota con las estadísticas de la partida.

var partida: Node2D

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.04, 0.8)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.offset_left = -300; v.offset_right = 300; v.offset_top = -250; v.offset_bottom = 250
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	var t := Label.new()
	t.text = "¡Victoria! Derrotaste a %s" % Datos.t("Name/NPC/IsaGladwell", "Isa Gladwell") if partida.victoria else "Has caído"
	t.add_theme_font_size_override("font_size", 40)
	t.add_theme_color_override("font_color", Color(1, 0.85, 0.4) if partida.victoria else Color(1, 0.45, 0.4))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := int(partida.tiempo)
	var est := Label.new()
	est.text = "Tiempo %02d:%02d\nNivel %d · Bajas %d · Oro %d\nDaño total %d\nBalas: %s" % [s / 60, s % 60, partida.nivel, partida.bajas, partida.oro, int(partida.dano_total),
		", ".join(partida.jugador.tambor.map(func(id): return str(Datos.balas.get(id, {}).get("nombre", id))))]
	# 0.5: arcana ganada para los árboles de investigación
	est.text += "\nArcana +%d (tienes %d) · Investigación en el menú" % [int(partida.arcana), int(Datos.progreso.get("arcana", 0))]
	est.add_theme_font_size_override("font_size", 22)
	est.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	est.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(est)
	for b in [["Otra partida", func(): get_tree().reload_current_scene()], ["Menú principal", func(): partida.salir_al_menu()]]:
		var bt := Button.new()
		bt.text = b[0]
		bt.custom_minimum_size = Vector2(0, 70)
		bt.add_theme_font_size_override("font_size", 28)
		bt.pressed.connect(b[1])
		v.add_child(bt)
