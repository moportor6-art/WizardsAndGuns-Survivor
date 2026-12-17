extends Control
## Editor de HUD: arrastra cada bloque, cambia su tamaño, elige preajustes y el lado del joystick.
## 0.10: piezas sueltas (vida, nivel, vida en texto, reloj, cronómetro, bajas, oro...): las pegadas siguen a su grupo
## hasta que las arrastras; flechas para mover de píxel en píxel, centrar, imán a guías y "Pegar al grupo".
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
var _bt_pegar: Button
var _guias: Array = []          # líneas del imán [desde, hasta]
const IMAN := 10.0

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
	var alto := 150.0 if vp.x > 820 else 190.0
	p.offset_left = -ancho / 2; p.offset_right = ancho / 2
	p.offset_top = -alto; p.offset_bottom = alto
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var t := Label.new()
	t.text = "Editar HUD (%s) · arrastra cada pieza" % hud.orientacion()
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
	# 0.10: ajuste fino de la pieza elegida
	var f3 := HFlowContainer.new()   # en vertical se parte en dos filas
	f3.add_theme_constant_override("h_separation", 6)
	f3.add_theme_constant_override("v_separation", 6)
	v.add_child(f3)
	for fl in [["◀", Vector2(-2, 0)], ["▲", Vector2(0, -2)], ["▼", Vector2(0, 2)], ["▶", Vector2(2, 0)]]:
		var b := _boton(str(fl[0]), _mover.bind(fl[1]))
		b.custom_minimum_size = Vector2(64, 52)
		f3.add_child(b)
	f3.add_child(_boton("Centrar", _centrar))
	_bt_pegar = _boton("Pegar al grupo", _pegar)
	f3.add_child(_bt_pegar)
	f3.add_child(_boton("Restablecer", _restablecer))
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
			p.offset_top = -150; p.offset_bottom = 150
		else:
			p.offset_top = -h * 0.5 + 20; p.offset_bottom = -h * 0.5 + 320)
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
	_lb_sel.text = hud.NOMBRES.get(k, k) + (" (pegada)" if hud.pegado(k) else "")
	_slider.set_value_no_signal(hud.escala_de(k))
	_bt_pegar.disabled = not hud.PEGADOS.has(k) or hud.pegado(k)
	_refrescar()

func _al_escala(x: float) -> void:
	if _sel == "":
		return
	var d = hud.perfil()[_sel]
	if d is Dictionary:
		d["esc"] = x / maxf(0.1, hud.escala_de(str(d.padre)))
	else:
		d[2] = x
	_refrescar()

## Mueve la pieza unos píxeles (la suelta si estaba pegada)
func _mover(px: Vector2) -> void:
	if _sel == "":
		return
	hud.soltar(_sel)
	var vp := get_viewport().get_visible_rect().size
	var d: Array = hud.perfil()[_sel]
	d[0] = clampf(float(d[0]) + px.x / vp.x, 0.0, 1.0)
	d[1] = clampf(float(d[1]) + px.y / vp.y, 0.0, 1.0)
	_seleccionar(_sel)

## Centra la pieza en horizontal; si está pegada, en su grupo
func _centrar() -> void:
	if _sel == "":
		return
	var d = hud.perfil()[_sel]
	if d is Dictionary:
		var tp: Vector2 = hud.tam_bloque(str(d.padre))
		var t: Vector2 = hud.tam_bloque(_sel) * float(d.get("esc", 1.0))
		d.off[0] = (tp.x - t.x) / 2.0
	else:
		d[0] = 0.5
	_seleccionar(_sel)

func _pegar() -> void:
	if hud.PEGADOS.has(_sel):
		hud.perfil()[_sel] = hud.PEGADOS[_sel].duplicate(true)
		_seleccionar(_sel)

func _restablecer() -> void:
	if _sel == "":
		return
	hud.perfil()[_sel] = hud.defecto(_sel)
	_seleccionar(_sel)

func _draw() -> void:
	for g in _guias:
		draw_line(g[0], g[1], Color(0.3, 1.0, 0.9, 0.9), 2.0)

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
			base["vida"][0] = 1.0 - float(base["vida"][0]) - 0.1
			base["bajas"][0] = 1.0 - float(base["bajas"][0]) - 0.08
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
		if hud.pegado(_sel):
			hud.soltar(_sel)
			_lb_sel.text = hud.NOMBRES.get(_sel, _sel)
			_bt_pegar.disabled = not hud.PEGADOS.has(_sel)
		var d: Array = hud.perfil()[_sel]
		d[0] = clampf(float(d[0]) + (pos.x - _ultimo.x) / vp.x, 0.0, 1.0)
		d[1] = clampf(float(d[1]) + (pos.y - _ultimo.y) / vp.y, 0.0, 1.0)
		_ultimo = pos
		_iman(d, vp)
		_refrescar()
	elif suelto:
		_arrastre = -1
		_guias = []
		queue_redraw()

## Imán: el centro de la pieza se engancha al centro de la pantalla y a los centros de las otras piezas
func _iman(d: Array, vp: Vector2) -> void:
	_guias = []
	var c := Vector2(float(d[0]) * vp.x, float(d[1]) * vp.y)
	var xs := [vp.x / 2.0]
	var ys := [vp.y / 2.0]
	for k in hud.bloques:
		if k == _sel or not hud.bloques[k].visible:
			continue
		var b: Control = hud.bloques[k]
		var cc: Vector2 = b.position + hud.tam_bloque(k) * b.scale / 2.0
		xs.append(cc.x)
		ys.append(cc.y)
	for x in xs:
		if absf(c.x - x) < IMAN:
			d[0] = x / vp.x
			_guias.append([Vector2(x, 0), Vector2(x, vp.y)])
			break
	for y in ys:
		if absf(c.y - y) < IMAN:
			d[1] = y / vp.y
			_guias.append([Vector2(0, y), Vector2(vp.x, y)])
			break
	queue_redraw()

func _cerrar() -> void:
	hud.guardar_perfiles()
	hud._jefe_box.visible = hud._jefe != null
	queue_free()
