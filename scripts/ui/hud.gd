extends CanvasLayer
## HUD táctil: vida, experiencia, tiempo, tambor de la pistola con las balas cargadas, jefe, pausa y joystick.
## 0.2: cada parte es un bloque que se mueve y escala con el editor de HUD (perfil horizontal y vertical).

const OpcionesUI := preload("res://scripts/ui/opciones_ui.gd")
const EditorHud := preload("res://scripts/ui/editor_hud.gd")
const EditorTambor := preload("res://scripts/ui/editor_tambor.gd")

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

# ---------------------------------------------------------------- bloques editables (editor de HUD)
const ARCHIVO_HUD := "user://hud.json"
const NOMBRES := {"estado": "Vida y nivel", "tiempo": "Tiempo", "datos": "Bajas y oro", "pausa": "Pausa", "tambor": "Tambor", "jefe": "Barra de jefe"}
const POR_DEFECTO := {
	"horizontal": {"estado": [0.17, 0.07, 1.0], "tiempo": [0.5, 0.055, 1.0], "datos": [0.8, 0.045, 1.0], "pausa": [0.965, 0.06, 1.0], "tambor": [0.9, 0.82, 1.0], "jefe": [0.5, 0.15, 1.0], "joystick": "libre"},
	"vertical": {"estado": [0.3, 0.045, 1.0], "tiempo": [0.5, 0.1, 1.0], "datos": [0.72, 0.1, 1.0], "pausa": [0.92, 0.035, 1.0], "tambor": [0.78, 0.88, 1.0], "jefe": [0.5, 0.15, 1.0], "joystick": "libre"},
}
var bloques: Dictionary = {}
var perfiles: Dictionary = {}
var editor: Control = null

func orientacion() -> String:
	var s := get_viewport().get_visible_rect().size
	return "vertical" if s.y > s.x else "horizontal"

func perfil() -> Dictionary:
	var o := orientacion()
	if not perfiles.has(o):
		perfiles[o] = POR_DEFECTO[o].duplicate(true)
	return perfiles[o]

func _cargar_perfiles() -> void:
	perfiles = {}
	if FileAccess.file_exists(ARCHIVO_HUD):
		var d = JSON.parse_string(FileAccess.open(ARCHIVO_HUD, FileAccess.READ).get_as_text())
		if d is Dictionary:
			perfiles = d
	for o in POR_DEFECTO:
		if not perfiles.has(o):
			perfiles[o] = POR_DEFECTO[o].duplicate(true)
		for k in POR_DEFECTO[o]:
			if not perfiles[o].has(k):
				perfiles[o][k] = POR_DEFECTO[o][k]

func guardar_perfiles() -> void:
	var f := FileAccess.open(ARCHIVO_HUD, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(perfiles, " "))

func tam_bloque(k: String) -> Vector2:
	var b: Control = bloques[k]
	var t := b.get_combined_minimum_size().max(b.custom_minimum_size)
	for c in b.get_children():
		if c is Control:
			t = t.max((c as Control).position + (c as Control).get_combined_minimum_size().max((c as Control).size))
	return t

## Coloca cada bloque según el perfil (centro en fracción de pantalla + escala), sin salirse de la pantalla.
func aplicar_perfil() -> void:
	var vp := get_viewport().get_visible_rect().size
	var pf := perfil()
	for k in bloques:
		var d: Array = pf.get(k, POR_DEFECTO[orientacion()][k])
		var b: Control = bloques[k]
		var esc := clampf(float(d[2]), 0.5, 2.0)
		b.scale = Vector2(esc, esc)
		var t := tam_bloque(k) * esc
		var pos := Vector2(float(d[0]) * vp.x, float(d[1]) * vp.y) - t / 2.0
		pos.x = clampf(pos.x, 4.0, maxf(4.0, vp.x - t.x - 4.0))
		pos.y = clampf(pos.y, 4.0, maxf(4.0, vp.y - t.y - 4.0))
		b.position = pos

func _bloque(k: String) -> Control:
	var b := Control.new()
	b.name = k
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(b)
	bloques[k] = b
	return b

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cargar_perfiles()
	raiz = Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	_rojo = ColorRect.new()
	_rojo.color = Color(0.8, 0.0, 0.0, 0.0)
	_rojo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rojo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_rojo)
	# vida y experiencia
	var est := VBoxContainer.new()
	est.add_theme_constant_override("separation", 4)
	_bloque("estado").add_child(est)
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
	_lb_nivel.custom_minimum_size = Vector2(110, 0)
	fila2.add_child(_lb_nivel)
	_lb_fps = _texto(14)
	est.add_child(_lb_fps)
	# tiempo
	_lb_tiempo = _texto(34)
	_lb_tiempo.custom_minimum_size = Vector2(130, 46)
	_lb_tiempo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bloque("tiempo").add_child(_lb_tiempo)
	# bajas y oro
	_lb_datos = _texto(20)
	_lb_datos.custom_minimum_size = Vector2(230, 30)
	_lb_datos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bloque("datos").add_child(_lb_datos)
	# pausa
	var pausa := Button.new()
	pausa.text = "II"
	pausa.add_theme_font_size_override("font_size", 28)
	pausa.custom_minimum_size = Vector2(68, 64)
	pausa.size = Vector2(68, 64)
	pausa.pressed.connect(abrir_pausa)
	_bloque("pausa").add_child(pausa)
	# tambor de la pistola
	_tambor = Control.new()
	_tambor.set_script(preload("res://scripts/ui/tambor.gd"))
	_tambor.set("hud", self)
	_tambor.custom_minimum_size = Vector2(230, 270)
	_tambor.size = Vector2(230, 270)
	_tambor.mouse_filter = Control.MOUSE_FILTER_STOP
	_bloque("tambor").add_child(_tambor)
	# jefe
	_jefe_box = VBoxContainer.new()
	_jefe_box.custom_minimum_size = Vector2(600, 0)
	_jefe_box.visible = false
	_bloque("jefe").add_child(_jefe_box)
	_jefe_nombre = _texto(22)
	_jefe_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_jefe_box.add_child(_jefe_nombre)
	_jefe_barra = _barra(Color(0.75, 0.15, 0.55), Color(0.1, 0.03, 0.08, 0.9), Vector2(600, 18))
	_jefe_box.add_child(_jefe_barra)
	# aviso
	_aviso = _texto(40)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso.set_anchors_preset(Control.PRESET_CENTER)
	_aviso.offset_left = -480; _aviso.offset_right = 480; _aviso.offset_top = -190; _aviso.offset_bottom = -110
	_aviso.add_theme_color_override("font_color", Color(1, 0.85, 0.45))
	raiz.add_child(_aviso)
	# joystick
	_joy_base = _circulo(RADIO_JOY * 2, Color(1, 1, 1, 0.12))
	_joy_punta = _circulo(70, Color(0.95, 0.75, 0.4, 0.55))
	_joy_base.visible = false
	_joy_punta.visible = false
	raiz.add_child(_joy_base)
	raiz.add_child(_joy_punta)
	get_viewport().size_changed.connect(aplicar_perfil)
	aplicar_perfil.call_deferred()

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
	elif _jefe_box.visible and editor == null:
		_jefe_box.visible = false
	_aviso_t -= dt
	_aviso.modulate.a = clampf(_aviso_t, 0.0, 1.0)
	_rojo.color.a = maxf(0.0, _rojo.color.a - dt * 1.5)
	if j.vida < j.vida_max * 0.25 and j.vivo:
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

# ---------------------------------------------------------------- joystick (toda la pantalla, o solo una mitad según el perfil)
func _input(ev: InputEvent) -> void:
	if partida == null or partida.en_pausa or partida.terminada or editor != null:
		if _joy_dedo != -1:
			_soltar_joy()
		return
	if ev is InputEventScreenTouch:
		if ev.pressed and _joy_dedo == -1 and _en_zona(ev.position):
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

func _en_zona(p: Vector2) -> bool:
	for k in ["pausa", "tambor"]:
		var b: Control = bloques[k]
		if Rect2(b.position, tam_bloque(k) * b.scale).grow(10).has_point(p):
			return false
	var vp := get_viewport().get_visible_rect().size
	match str(perfil().get("joystick", "libre")):
		"izquierda": return p.x < vp.x * 0.55
		"derecha": return p.x > vp.x * 0.45
	return true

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
	if ev.is_action_pressed("ui_cancel") and partida and not partida.terminada and editor == null:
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
	v.offset_left = -230; v.offset_right = 230; v.offset_top = -320; v.offset_bottom = 320
	v.add_theme_constant_override("separation", 12)
	_pausa_menu.add_child(v)
	var t := _texto(44)
	t.text = "Pausa"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var info := _texto(18)
	var j = partida.jugador
	var pas: Array = []
	for k in j.pasivas:
		pas.append("%s %d" % [str(Datos.mejoras.pasivas[k].nombre), int(j.pasivas[k])])
	info.text = "Tambor: %s\n%s" % [", ".join(j.tambor.map(func(id): return str(Datos.balas.get(id, {}).get("nombre", id)))), " · ".join(pas)]
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(info)
	for b in [["Continuar", cerrar_pausa], ["Tambor y mochila", abrir_editor_tambor], ["Opciones", _opciones], ["Editar HUD", abrir_editor], ["Salir al menú", func(): partida.salir_al_menu()]]:
		var bt := Button.new()
		bt.text = b[0]
		bt.custom_minimum_size = Vector2(0, 64)
		bt.add_theme_font_size_override("font_size", 26)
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
	o.cerrada.connect(aplicar_perfil)
	raiz.add_child(o)

## 0.3: editor de tambor (tocando el tambor del HUD o desde la pausa); la partida se para mientras está abierto
var _ed_tambor: Control = null
func abrir_editor_tambor() -> void:
	if _ed_tambor or editor:
		return
	var desde_pausa := _pausa_menu != null
	if not desde_pausa:
		if partida.en_pausa:
			return
		partida.en_pausa = true
		_soltar_joy()
	else:
		_pausa_menu.visible = false
	_ed_tambor = EditorTambor.new()
	_ed_tambor.jugador = partida.jugador
	_ed_tambor.cerrado.connect(func():
		_ed_tambor = null
		if _pausa_menu:
			_pausa_menu.visible = true
		else:
			partida.en_pausa = false)
	raiz.add_child(_ed_tambor)

## Editor de HUD (desde la pausa o desde Opciones)
func abrir_editor() -> void:
	if editor:
		return
	if _pausa_menu:
		_pausa_menu.visible = false
	editor = EditorHud.new()
	editor.hud = self
	editor.tree_exited.connect(func():
		editor = null
		if _pausa_menu:
			_pausa_menu.visible = true)
	raiz.add_child(editor)
