extends Control
## Subida de nivel: 3 opciones (bala nueva, mejorar bala, recámara, pistola o encantamiento) con iconos y textos originales.

signal elegido(op: Dictionary)

var opciones: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.05, 0.72)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	var vp := get_viewport().get_visible_rect().size
	var vertical := vp.y > vp.x
	var cont: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	cont.add_theme_constant_override("separation", 16)
	cont.set_anchors_preset(Control.PRESET_CENTER)
	var ancho := minf(vp.x - 40, 1150.0)
	var alto := minf(vp.y - 120, 430.0) if not vertical else minf(vp.y - 160, 900.0)
	cont.offset_left = -ancho / 2; cont.offset_right = ancho / 2
	cont.offset_top = -alto / 2 + 30; cont.offset_bottom = alto / 2 + 30
	add_child(cont)
	var t := Label.new()
	t.text = "¡Subes de nivel! Elige una mejora"
	t.add_theme_font_size_override("font_size", 34)
	t.add_theme_color_override("font_outline_color", Color.BLACK)
	t.add_theme_constant_override("outline_size", 7)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.set_anchors_preset(Control.PRESET_CENTER_TOP)
	t.offset_left = -500; t.offset_right = 500; t.offset_top = maxf(10.0, vp.y / 2 - alto / 2 - 40)
	add_child(t)
	for op in opciones:
		cont.add_child(_tarjeta(op))

func _tarjeta(op: Dictionary) -> Control:
	var info := describir(op)
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.14, 0.1, 0.08, 0.96)
	st.border_color = info.color
	st.set_border_width_all(3)
	st.set_corner_radius_all(14)
	b.add_theme_stylebox_override("normal", st)
	var st2 := st.duplicate()
	st2.bg_color = Color(0.24, 0.17, 0.11, 0.98)
	b.add_theme_stylebox_override("hover", st2)
	b.add_theme_stylebox_override("pressed", st2)
	b.pressed.connect(func():
		Sonido.efecto("clic", -4)
		elegido.emit(op))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 14; v.offset_right = -14; v.offset_top = 12; v.offset_bottom = -12
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 8)
	b.add_child(v)
	var cab := Label.new()
	cab.text = info.tipo
	cab.add_theme_font_size_override("font_size", 18)
	cab.add_theme_color_override("font_color", info.color)
	cab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(cab)
	var fila := HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fila)
	if info.icono:
		var ic := TextureRect.new()
		ic.texture = info.icono
		ic.custom_minimum_size = Vector2(84, 84)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fila.add_child(ic)
	var nombre := Label.new()
	nombre.text = info.nombre
	nombre.add_theme_font_size_override("font_size", 24)
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nombre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nombre.custom_minimum_size = Vector2(150, 0)
	nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(nombre)
	var d := Label.new()
	d.text = info.desc
	d.add_theme_font_size_override("font_size", 18)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_color_override("font_color", Color(0.88, 0.85, 0.8))
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(d)
	return b

static func describir(op: Dictionary) -> Dictionary:
	var r := {"tipo": "", "nombre": "", "desc": "", "icono": null, "color": Color(0.9, 0.75, 0.5)}
	match str(op.tipo):
		"bala":
			var b: Dictionary = Datos.balas.get(op.id, {})
			r.tipo = "Bala nueva para el tambor"
			r.nombre = str(b.get("nombre", op.id))
			r.desc = str(b.get("desc", ""))
			r.icono = Datos.icono_bala(op.id)
			r.color = Datos.color_familia(str(b.get("familia", "")))
		"subir":
			var b2: Dictionary = Datos.balas.get(op.nuevo, {})
			r.tipo = "Mejorar bala (nivel %d)" % int(b2.get("nivel", 2))
			r.nombre = str(b2.get("nombre", op.nuevo))
			var antes := float(Datos.balas.get(op.id, {}).get("dano", 0))
			var ahora := float(b2.get("dano", 0))
			r.desc = str(b2.get("desc", ""))
			if ahora > antes:
				r.desc += "\nDaño %d → %d" % [int(antes), int(ahora)]
			r.icono = Datos.icono_bala(op.nuevo)
			r.color = Datos.color_familia(str(b2.get("familia", "")))
		"recamara":
			r.tipo = "Tambor"
			r.nombre = "Recámara extra"
			r.desc = "Una recámara más en el tambor para cargar otra bala. Las balas se disparan en orden, una tras otra."
			r.color = Color(1.0, 0.85, 0.45)
		"arma":
			var a: Dictionary = Datos.armas.get(Datos.id_pistola(int(op.nivel)), {})
			r.tipo = "Pistola mejor"
			r.nombre = str(a.get("nombre", "Pistola"))
			r.desc = "%s\nTambor %d · recarga %.2f s · alcance %.1f" % [str(a.get("desc", "")), int(a.get("tambor", 12)), float(a.get("recarga", 1.2)), float(a.get("alcance", 11))]
			r.icono = Datos.textura("res://assets/iconos/armas/pistola-%d.png" % int(op.nivel))
			r.color = Color(0.95, 0.7, 0.35)
		"pasiva":
			var p: Dictionary = Datos.mejoras.get("pasivas", {}).get(op.id, {})
			r.tipo = "Encantamiento (nivel %d)" % (int(op.get("actual", 0)) + 1)
			r.nombre = str(p.get("nombre", op.id))
			var pn := float(p.get("por_nivel", 0))
			match str(op.id):
				"regen": r.desc = "+%d de salud por segundo." % int(pn)
				"vida": r.desc = "+%d%% de salud máxima." % int(pn * 100)
				_: r.desc = "+%d%%." % int(pn * 100)
			r.icono = Datos.textura("res://assets/iconos/pasivas/%s.png" % op.id)
			r.color = Color(0.6, 0.85, 1.0)
		"curar":
			r.tipo = "Todo al máximo"
			r.nombre = "Poción de salud"
			r.desc = "Recuperas el 30% de la salud y 25 de oro."
			r.color = Color(1.0, 0.45, 0.45)
	return r
