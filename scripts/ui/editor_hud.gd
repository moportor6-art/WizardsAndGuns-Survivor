extends Control
## Editor de HUD: arrastra cada bloque, cambia su tamaño, elige preajustes y el lado del joystick.
## Hay un perfil para horizontal y otro para vertical (se edita el de la orientación actual).

var hud: Node
var _marcos: Dictionary = {}
var _sel := ""
var _arrastre := -1
var _ultimo := Vector2.ZERO
var _lb_sel: Label
var _slider: HSlider
var _bt_joy: Button
var _preajustes: OptionButton

const PREAJUSTES := ["Predeterminado", "Compacto", "Grande", "Zurdo", "Mínimo"]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var velo := ColorRect.new()
	velo.color = Color(0.02, 0.0, 0.05, 0.45)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo)
	for k in hud.bloques:
		var m := Panel.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.95, 0.7, 0.35, 0.18)
		st.border_color = Color(1.0, 0.8, 0.5, 0.9)
		st.set_border_width_all(3)
		st.set_corner_radius_all(8)
		m.add_theme_stylebox_override("panel", st)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := Label.new()
		l.text = hud.NOMBRES.get(k, k)
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 5)
		l.position = Vector2(6, 2)
		m.add_child(l)
		add_child(m)
		_marcos[k] = m
	# el bloque de jefe se muestra para poder colocarlo
	hud._jefe_box.visible = true
	_barra_inferior()
	_seleccionar("tambor")
	_refrescar()

func _barra_inferior() -> void:
	var vp := get_viewport().get_visible_rect().size
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color(0.13, 0.1, 0.08, 0.96)
	st.border_color = Color(0.7, 0.55, 0.35); st.set_border_width_all(2); st.set_corner_radius_all(12)
	st.content_margin_left = 12; st.content_margin_right = 12; st.content_margin_top = 8; st.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", st)
	p.set_anchors_preset(Control.PRESET_CENTER)
	var ancho := minf(vp.x - 20.0, 860.0)
	p.offset_left = -ancho / 2; p.offset_right = ancho / 2
	p.offset_top = -120; p.offset_bottom = 120
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var t := Label.new()
	t.text = "Editar HUD (%s) · arrastra los recuadros" % hud.orientacion()
	t.add_theme_font_size_override("font_size", 20)
	v.add_child(t)
	var f1 := HBoxContainer.new()
	v.add_child(f1)
	_lb_sel = Label.new()
	_lb_sel.custom_minimum_size = Vector2(190, 0)
	_lb_sel.add_theme_font_size_override("font_size", 20)
	f1.add_child(_lb_sel)
	_slider = HSlider.new()
	_slider.min_value = 0.5; _slider.max_value = 1.8; _slider.step = 0.05
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.custom_minimum_size = Vector2(0, 44)
	_slider.value_changed.connect(_al_escala)
	f1.add_child(_slider)
	var f2 := HBoxContainer.new()
	f2.add_theme_constant_override("separation", 8)
	v.add_child(f2)
	_preajustes = OptionButton.new()
	_preajustes.add_theme_font_size_override("font_size", 20)
	_preajustes.custom_minimum_size = Vector2(0, 52)
	for n in PREAJUSTES:
		_preajustes.add_item(n)
	_preajustes.item_selected.connect(func(i): _aplicar_preajuste(PREAJUSTES[i]))
	_preajustes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f2.add_child(_preajustes)
	_bt_joy = _boton("", _cambiar_joystick)
	f2.add_child(_bt_joy)
	f2.add_child(_boton("Listo", _cerrar))
	# la barra se puede mover a la otra mitad si tapa un bloque
	var mover := _boton("Subir/bajar este panel", func():
		var arriba := p.offset_top < -get_viewport().get_visible_rect().size.y * 0.25
		var h := get_viewport().get_visible_rect().size.y
		if arriba:
			p.offset_top = -120; p.offset_bottom = 120
		else:
			p.offset_top = -h * 0.5 + 20; p.offset_bottom = -h * 0.5 + 260)
	v.add_child(mover)

func _boton(s: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(140, 52)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(func():
		Sonido.efecto("clic", -6)
		f.call())
	return b

func _refrescar() -> void:
	hud.aplicar_perfil()
	for k in _marcos:
		var b: Control = hud.bloques[k]
		var t: Vector2 = hud.tam_bloque(k) * b.scale
		var m: Panel = _marcos[k]
		m.position = b.position - Vector2(4, 4)
		m.size = t + Vector2(8, 8)
		(m.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Color(1.0, 0.85, 0.3) if k == _sel else Color(1.0, 0.8, 0.5, 0.9)
	_bt_joy.text = "Joystick: %s" % {"libre": "toda la pantalla", "izquierda": "izquierda", "derecha": "derecha"}.get(str(hud.perfil().get("joystick", "libre")), "toda la pantalla")

func _seleccionar(k: String) -> void:
	_sel = k
	_lb_sel.text = hud.NOMBRES.get(k, k)
	_slider.set_value_no_signal(float(hud.perfil()[k][2]))
	_refrescar()

func _al_escala(x: float) -> void:
	if _sel == "":
		return
	var d: Array = hud.perfil()[_sel]
	d[2] = x
	_refrescar()

func _cambiar_joystick() -> void:
	var pf: Dictionary = hud.perfil()
	var orden := ["libre", "izquierda", "derecha"]
	pf["joystick"] = orden[(orden.find(str(pf.get("joystick", "libre"))) + 1) % orden.size()]
	_refrescar()

func _aplicar_preajuste(n: String) -> void:
	var o: String = hud.orientacion()
	var base: Dictionary = hud.POR_DEFECTO[o].duplicate(true)
	match n:
		"Compacto":
			for k in base:
				if base[k] is Array:
					base[k][2] = 0.8
		"Grande":
			for k in base:
				if base[k] is Array:
					base[k][2] = 1.25
		"Zurdo":
			# tambor a la izquierda y joystick a la derecha
			base["tambor"][0] = 1.0 - float(base["tambor"][0])
			base["estado"][0] = 1.0 - float(base["estado"][0])
			base["datos"][0] = 1.0 - float(base["datos"][0])
			base["joystick"] = "derecha"
		"Mínimo":
			for k in base:
				if base[k] is Array:
					base[k][2] = 0.7
			base["tambor"][2] = 0.75
	hud.perfiles[o] = base
	_seleccionar(_sel)

func _gui_input(ev: InputEvent) -> void:
	var pos := Vector2.ZERO
	var pulsado := false
	var suelto := false
	var mueve := false
	var dedo := 0
	if ev is InputEventScreenTouch:
		pos = ev.position; dedo = ev.index
		pulsado = ev.pressed; suelto = not ev.pressed
	elif ev is InputEventScreenDrag:
		pos = ev.position; dedo = ev.index; mueve = true
	else:
		return
	if pulsado:
		for k in _marcos:
			if (_marcos[k] as Panel).get_global_rect().has_point(pos):
				_seleccionar(k)
				_arrastre = dedo
				_ultimo = pos
				break
	elif mueve and _arrastre != -1 and _sel != "":
		var vp := get_viewport().get_visible_rect().size
		var d: Array = hud.perfil()[_sel]
		d[0] = clampf(float(d[0]) + (pos.x - _ultimo.x) / vp.x, 0.0, 1.0)
		d[1] = clampf(float(d[1]) + (pos.y - _ultimo.y) / vp.y, 0.0, 1.0)
		_ultimo = pos
		_refrescar()
	elif suelto:
		_arrastre = -1

func _cerrar() -> void:
	hud.guardar_perfiles()
	hud._jefe_box.visible = hud._jefe != null
	queue_free()
