extends CanvasLayer
## HUD táctil: vida, experiencia, tiempo, tambor de la pistola con las balas cargadas, jefe, pausa y joystick libre.

const OpcionesUI := preload("res://scripts/ui/opciones_ui.gd")

var partida: Node2D
var raiz: Control
var _vida: ProgressBar
var _lb_vida: Label
var _exp: ProgressBar
var _lb_nivel: Label
var _lb_tiempo: Label
var _lb_datos: Label
var _tambor: Control
var _jefe_box: Control
var _jefe_barra: ProgressBar
var _jefe_nombre: Label
var _jefe: Node2D
var _aviso: Label
var _aviso_t := 0.0
var _rojo: ColorRect
var _pausa_menu: Control
var _lb_fps: Label

const RADIO_JOY := 90.0
var _joy_base: Control
var _joy_punta: Control
var _joy_dedo := -1
var _joy_origen := Vector2.ZERO

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	raiz = Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	_rojo = ColorRect.new()
	_rojo.color = Color(0.8, 0.0, 0.0, 0.0)
	_rojo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rojo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_rojo)
	# vida y experiencia (arriba a la izquierda)
	var est := VBoxContainer.new()
	est.position = Vector2(20, 14)
	est.add_theme_constant_override("separation", 4)
	raiz.add_child(est)
	var fila := HBoxContainer.new()
	est.add_child(fila)
	_vida = _barra(Color(0.86, 0.22, 0.26), Color(0.15, 0.05, 0.07, 0.85), Vector2(300, 26))
	fila.add_child(_vida)
	_lb_vida = _texto(18)
	_lb_vida.custom_minimum_size = Vector2(110, 0)
	fila.add_child(_lb_vida)
	var fila2 := HBoxContainer.new()
	est.add_child(fila2)
	_exp = _barra(Color(0.5, 0.8, 1.0), Color(0.05, 0.08, 0.15, 0.85), Vector2(300, 12))
	fila2.add_child(_exp)
	_lb_nivel = _texto(18)
	fila2.add_child(_lb_nivel)
	# tiempo (arriba al centro)
	_lb_tiempo = _texto(34)
	_lb_tiempo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lb_tiempo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_lb_tiempo.offset_left = -100; _lb_tiempo.offset_right = 100; _lb_tiempo.offset_top = 10
	raiz.add_child(_lb_tiempo)
	# bajas y oro (arriba a la derecha)
	_lb_datos = _texto(20)
	_lb_datos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lb_datos.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_lb_datos.offset_left = -330; _lb_datos.offset_right = -96; _lb_datos.offset_top = 16
	raiz.add_child(_lb_datos)
	_lb_fps = _texto(14)
	_lb_fps.position = Vector2(20, 76)
	raiz.add_child(_lb_fps)
	# pausa
	var pausa := Button.new()
	pausa.text = "II"
	pausa.add_theme_font_size_override("font_size", 28)
	pausa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pausa.offset_left = -84; pausa.offset_right = -16; pausa.offset_top = 12; pausa.offset_bottom = 76
	pausa.pressed.connect(abrir_pausa)
	raiz.add_child(pausa)
	# tambor de la pistola (abajo a la derecha)
	_tambor = Control.new()
	_tambor.set_script(preload("res://scripts/ui/tambor.gd"))
	_tambor.set("hud", self)
	_tambor.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_tambor.offset_left = -250; _tambor.offset_right = -20; _tambor.offset_top = -250; _tambor.offset_bottom = -20
	_tambor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_tambor)
	# jefe
	_jefe_box = VBoxContainer.new()
	_jefe_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_jefe_box.offset_left = -300; _jefe_box.offset_right = 300; _jefe_box.offset_top = 58
	_jefe_box.visible = false
	raiz.add_child(_jefe_box)
	_jefe_nombre = _texto(22)
	_jefe_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_jefe_box.add_child(_jefe_nombre)
	_jefe_barra = _barra(Color(0.75, 0.15, 0.55), Color(0.1, 0.03, 0.08, 0.9), Vector2(600, 18))
	_jefe_box.add_child(_jefe_barra)
	# aviso
	_aviso = _texto(40)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.set_anchors_preset(Control.PRESET_CENTER)
	_aviso.offset_left = -500; _aviso.offset_right = 500; _aviso.offset_top = -170; _aviso.offset_bottom = -110
	_aviso.add_theme_color_override("font_color", Color(1, 0.85, 0.45))
	raiz.add_child(_aviso)
	# joystick
	_joy_base = _circulo(RADIO_JOY * 2, Color(1, 1, 1, 0.12))
	_joy_punta = _circulo(70, Color(0.95, 0.75, 0.4, 0.55))
	_joy_base.visible = false
	_joy_punta.visible = false
	raiz.add_child(_joy_base)
	raiz.add_child(_joy_punta)

func _barra(fg: Color, bg: Color, tam: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = tam
	b.show_percentage = false
	var f := StyleBoxFlat.new(); f.bg_color = fg; f.set_corner_radius_all(4)
	var g := StyleBoxFlat.new(); g.bg_color = bg; g.set_corner_radius_all(4); g.border_color = Color(0, 0, 0, 0.8); g.set_border_width_all(2)
	b.add_theme_stylebox_override("fill", f)
	b.add_theme_stylebox_override("background", g)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func _texto(t: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", t)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _circulo(d: float, c: Color) -> Control:
	var p := Panel.new()
	var st := StyleBoxFlat.new()
	st.bg_color = c
	st.set_corner_radius_all(int(d / 2))
	p.add_theme_stylebox_override("panel", st)
	p.size = Vector2(d, d)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _process(dt: float) -> void:
	if partida == null:
		return
	var j = partida.jugador
	_vida.max_value = j.vida_max
	_vida.value = j.vida
	_lb_vida.text = " %d/%d" % [int(j.vida), int(j.vida_max)]
	_exp.max_value = partida.exp_sig
	_exp.value = partida.experiencia
	_lb_nivel.text = "  Nv %d" % partida.nivel
	var t := int(partida.tiempo)
	_lb_tiempo.text = "%02d:%02d" % [t / 60, t % 60]
	_lb_datos.text = "Bajas %d   Oro %d" % [partida.bajas, partida.oro]
	_lb_fps.text = ("%d FPS · %d enemigos · %d balas" % [Engine.get_frames_per_second(), partida.enemigos.size(), partida.balas.size()]) if bool(Opciones.v.get("mostrar_fps", false)) else ""
	if _jefe and is_instance_valid(_jefe) and _jefe.vivo:
		_jefe_barra.max_value = _jefe.vida_max
		_jefe_barra.value = maxf(0.0, _jefe.vida)
	elif _jefe_box.visible:
		_jefe_box.visible = false
	_aviso_t -= dt
	_aviso.modulate.a = clampf(_aviso_t, 0.0, 1.0)
	_rojo.color.a = maxf(0.0, _rojo.color.a - dt * 1.5)
	if j.vida < j.vida_max * 0.25:
		_rojo.color.a = maxf(_rojo.color.a, 0.08 + 0.06 * sin(partida.tiempo * 6.0))
	_tambor.queue_redraw()

func aviso(t: String) -> void:
	_aviso.text = t
	_aviso_t = 3.0

func golpe() -> void:
	_rojo.color.a = 0.28

func jefe(e: Node2D) -> void:
	_jefe = e
	_jefe_box.visible = e != null
	if e:
		_jefe_nombre.text = str(e.d.get("nombre", ""))

# ---------------------------------------------------------------- joystick libre (toda la pantalla salvo los botones)
func _input(ev: InputEvent) -> void:
	if partida == null or partida.en_pausa or partida.terminada:
		if _joy_dedo != -1:
			_soltar_joy()
		return
	if ev is InputEventScreenTouch:
		if ev.pressed and _joy_dedo == -1 and ev.position.y > 90:
			_joy_dedo = ev.index
			_joy_origen = ev.position
			_joy_base.visible = true
			_joy_punta.visible = true
			_joy_base.position = _joy_origen - _joy_base.size / 2
			_mover_joy(ev.position)
		elif not ev.pressed and ev.index == _joy_dedo:
			_soltar_joy()
	elif ev is InputEventScreenDrag and ev.index == _joy_dedo:
		_mover_joy(ev.position)

func _mover_joy(p: Vector2) -> void:
	var d := p - _joy_origen
	if d.length() > RADIO_JOY:
		_joy_origen += d - d.normalized() * RADIO_JOY
		_joy_base.position = _joy_origen - _joy_base.size / 2
		d = p - _joy_origen
	_joy_punta.position = _joy_origen + d - _joy_punta.size / 2
	partida.entrada_tactil = d / RADIO_JOY

func _soltar_joy() -> void:
	_joy_dedo = -1
	_joy_base.visible = false
	_joy_punta.visible = false
	if partida:
		partida.entrada_tactil = Vector2.ZERO

func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel") and partida and not partida.terminada:
		if _pausa_menu:
			cerrar_pausa()
		elif not partida.en_pausa:
			abrir_pausa()

func _notification(what: int) -> void:
	# al salir de la app (Android) se pausa sola
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and partida and not partida.terminada and not partida.en_pausa:
		abrir_pausa()

# ---------------------------------------------------------------- pausa
func abrir_pausa() -> void:
	if partida.en_pausa or partida.terminada or _pausa_menu:
		return
	partida.en_pausa = true
	_soltar_joy()
	Sonido.efecto("menu_abrir", -6)
	_pausa_menu = Control.new()
	_pausa_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(_pausa_menu)
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.04, 0.7)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pausa_menu.add_child(f)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.offset_left = -220; v.offset_right = 220; v.offset_top = -230; v.offset_bottom = 230
	v.add_theme_constant_override("separation", 14)
	_pausa_menu.add_child(v)
	var t := _texto(44)
	t.text = "Pausa"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var info := _texto(18)
	info.text = "Tambor: %s" % ", ".join(partida.jugador.tambor.map(func(id): return str(Datos.balas.get(id, {}).get("nombre", id))))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(info)
	for b in [["Continuar", cerrar_pausa], ["Opciones", _opciones], ["Salir al menú", func(): partida.salir_al_menu()]]:
		var bt := Button.new()
		bt.text = b[0]
		bt.custom_minimum_size = Vector2(0, 70)
		bt.add_theme_font_size_override("font_size", 28)
		bt.pressed.connect(b[1])
		v.add_child(bt)

func cerrar_pausa() -> void:
	if _pausa_menu:
		_pausa_menu.queue_free()
		_pausa_menu = null
	Sonido.efecto("menu_cerrar", -6)
	partida.en_pausa = false

func _opciones() -> void:
	var o := OpcionesUI.new()
	raiz.add_child(o)
