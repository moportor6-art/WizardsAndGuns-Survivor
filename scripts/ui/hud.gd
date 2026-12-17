extends CanvasLayer
## HUD táctil: vida, experiencia, tiempo, tambor de la pistola con las balas cargadas, jefe, pausa y joystick.
## 0.2: cada parte es un bloque que se mueve y escala con el editor de HUD (perfil horizontal y vertical).

const OpcionesUI := preload("res://scripts/ui/opciones_ui.gd")
const EditorHud := preload("res://scripts/ui/editor_hud.gd")
const EditorTambor := preload("res://scripts/ui/editor_tambor.gd")
const Piezas := preload("res://scripts/ui/hud_piezas.gd")      # 0.7: HUD con el arte original
const Estilo := preload("res://scripts/ui/estilo.gd")
const Tienda := preload("res://scripts/ui/tienda.gd")           # 0.6: tienda del Armero

var partida: Node2D
var raiz: Control
var _estado: Control
var _reloj: Control
var _lb_datos: Label
var _tambor: Control
var _jefe_box: Control
var _jefe: Node2D
var _cinturon: Control
var _senales: Control
var _vineta: TextureRect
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
const NOMBRES := {"estado": "Vida y nivel", "tiempo": "Tiempo", "datos": "Bajas y oro", "pausa": "Pausa", "tambor": "Tambor", "jefe": "Barra de jefe", "pociones": "Pociones", "minimapa": "Minimapa"}
const POR_DEFECTO := {
	"horizontal": {"estado": [0.16, 0.11, 1.0], "tiempo": [0.5, 0.07, 1.0], "datos": [0.8, 0.045, 1.0], "pausa": [0.965, 0.06, 1.0], "tambor": [0.9, 0.82, 1.0], "jefe": [0.5, 0.2, 1.0], "pociones": [0.16, 0.9, 1.0], "minimapa": [0.92, 0.33, 0.85], "joystick": "libre"},
	"vertical": {"estado": [0.3, 0.06, 1.0], "tiempo": [0.5, 0.17, 1.0], "datos": [0.74, 0.105, 1.0], "pausa": [0.92, 0.035, 1.0], "tambor": [0.78, 0.88, 1.0], "jefe": [0.5, 0.2, 1.0], "pociones": [0.27, 0.92, 1.0], "minimapa": [0.84, 0.27, 0.85], "joystick": "libre"},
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
	raiz.theme = Estilo.tema()   # 0.7: el tema de la ventana no atraviesa el CanvasLayer
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	_rojo = ColorRect.new()
	_rojo.color = Color(0.8, 0.0, 0.0, 0.0)
	_rojo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rojo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_rojo)
	# 0.7: viñeta de poca vida del original
	_vineta = TextureRect.new()
	_vineta.texture = Estilo.tex("vignette-lowhealth-2")
	_vineta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vineta.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vineta.stretch_mode = TextureRect.STRETCH_SCALE
	_vineta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vineta.modulate.a = 0.0
	raiz.add_child(_vineta)
	# 0.6/0.7: flechas en el borde hacia cofres y la forja del Armero
	_senales = Piezas.Senales.new()
	_senales.hud = self
	raiz.add_child(_senales)
	# vida y nivel: figura encapuchada y corazón del original
	_estado = Piezas.Estado.new()
	_estado.hud = self
	_bloque("estado").add_child(_estado)
	_lb_fps = _texto(14)
	_lb_fps.position = Vector2(0, 152)
	bloques["estado"].add_child(_lb_fps)
	# tiempo: el reloj del Caos del original
	_reloj = Piezas.Reloj.new()
	_reloj.hud = self
	_bloque("tiempo").add_child(_reloj)
	# bajas y oro
	_lb_datos = _texto(26)
	_lb_datos.custom_minimum_size = Vector2(260, 34)
	_lb_datos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bloque("datos").add_child(_lb_datos)
	# pausa: botón cuadrado del original
	var pausa := Button.new()
	pausa.text = "II"
	pausa.add_theme_font_override("font", Estilo.fuente(true))
	pausa.add_theme_font_size_override("font_size", 32)
	pausa.custom_minimum_size = Vector2(72, 68)
	pausa.size = Vector2(72, 68)
	var sb := StyleBoxTexture.new()
	sb.texture = Estilo.tex("square-button")
	for st in ["normal", "hover", "pressed"]:
		pausa.add_theme_stylebox_override(st, sb)
	pausa.pressed.connect(abrir_pausa)
	_bloque("pausa").add_child(pausa)
	# 0.6: cinturón de pociones (tocar un hueco = beber)
	_cinturon = Piezas.Cinturon.new()
	_cinturon.hud = self
	_bloque("pociones").add_child(_cinturon)
	# tambor de la pistola
	_tambor = Control.new()
	_tambor.set_script(preload("res://scripts/ui/tambor.gd"))
	_tambor.set("hud", self)
	_tambor.custom_minimum_size = Vector2(230, 300)
	_tambor.size = Vector2(230, 300)
	_tambor.mouse_filter = Control.MOUSE_FILTER_STOP
	_bloque("tambor").add_child(_tambor)
	# 0.9: minimapa
	var mini := Piezas.Minimapa.new()
	mini.hud = self
	mini.position = Vector2(6, 6)
	_bloque("minimapa").add_child(mini)
	# jefe: barra con calavera del original
	_jefe_box = Piezas.Jefe.new()
	_jefe_box.hud = self
	_jefe_box.visible = false
	_bloque("jefe").add_child(_jefe_box)
	# aviso
	_aviso = _texto(40)
	_aviso.add_theme_font_override("font", Estilo.fuente(true))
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
	l.add_theme_font_override("font", Estilo.fuente())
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
	_lb_datos.text = "Bajas %d   Oro %d" % [partida.bajas, partida.oro]
	_lb_fps.text = ("%d FPS · %d enemigos · %d balas" % [Engine.get_frames_per_second(), partida.enemigos.size(), partida.balas.size()]) if bool(Opciones.v.get("mostrar_fps", false)) else ""
	if not (_jefe and is_instance_valid(_jefe) and _jefe.vivo) and _jefe_box.visible and editor == null:
		_jefe_box.visible = false
	_estado.queue_redraw()
	_reloj.queue_redraw()
	_cinturon.queue_redraw()
	_senales.queue_redraw()
	if _jefe_box.visible:
		_jefe_box.queue_redraw()
	_aviso_t -= dt
	_aviso.modulate.a = clampf(_aviso_t, 0.0, 1.0)
	_rojo.color.a = maxf(0.0, _rojo.color.a - dt * 1.5)
	_vineta.modulate.a = (0.55 + 0.25 * sin(partida.tiempo * 6.0)) if (j.vida < j.vida_max * 0.25 and j.vivo) else maxf(0.0, _vineta.modulate.a - dt * 2.0)
	_tambor.queue_redraw()

func aviso(t: String) -> void:
	_aviso.text = t
	_aviso_t = 3.0

func golpe() -> void:
	_rojo.color.a = 0.28

func jefe(e: Node2D) -> void:
	_jefe = e
	_jefe_box.jefe = e
	_jefe_box.visible = e != null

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
	for k in ["pausa", "tambor", "pociones"]:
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
	f.color = Color(0.02, 0.01, 0.04, 0.72)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pausa_menu.add_child(f)
	# 0.7: ventana con el marco del original
	var vp := get_viewport().get_visible_rect().size
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Estilo.ventana())
	var ancho := minf(vp.x - 30, 640.0)
	panel.custom_minimum_size = Vector2(ancho, 0)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pausa_menu.add_child(panel)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(ancho - 92, minf(vp.y - 130, 860.0))
	panel.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	sc.add_child(v)
	v.add_child(Estilo.titulo("Pausa", 48))
	v.add_child(Estilo.separador())
	# 0.6: equipo (las 6 ranuras del original) y pociones
	var j = partida.jugador
	var eq := GridContainer.new()
	eq.columns = 3
	eq.add_theme_constant_override("h_separation", 8)
	eq.add_theme_constant_override("v_separation", 8)
	v.add_child(eq)
	var icono_ranura := {"sombrero": "equipment-hat", "tunica": "equipment-robe", "guantes": "equipment-gloves", "botas": "equipment-boots", "amuleto": "equipment-amulet", "mochila": "equipment-backpack"}
	for r in j.RANURAS:
		var fila := HBoxContainer.new()
		fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(48, 48)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var eid := str(j.equipo.get(r, ""))
		ic.texture = Datos.icono_objeto("encantamiento", eid) if eid != "" else Estilo.tex(icono_ranura[r])
		ic.modulate = Color(1, 1, 1) if eid != "" else Color(1, 1, 1, 0.35)
		fila.add_child(ic)
		var lb := _texto(16)
		lb.text = str(Datos.objetos.encantamientos.get(eid, {}).get("nombre", "—")) if eid != "" else "(vacío)"
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.custom_minimum_size = Vector2(110, 0)
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(lb)
		eq.add_child(fila)
	var info := _texto(19)
	var pas: Array = []
	for k in j.pasivas:
		pas.append("%s %d" % [str(Datos.mejoras.pasivas[k].nombre), int(j.pasivas[k])])
	info.text = "Tambor: %s\n%s" % [", ".join(j.tambor.map(func(id): return str(Datos.balas.get(id, {}).get("nombre", id)))), " · ".join(pas)]
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(info)
	v.add_child(Estilo.separador())
	var primero := true
	for b in [["Continuar", cerrar_pausa], ["Tambor y mochila", abrir_editor_tambor], ["Opciones", _opciones], ["Editar HUD", abrir_editor], ["Salir al menú", func(): partida.salir_al_menu()]]:
		var bt := Button.new()
		bt.text = b[0]
		bt.custom_minimum_size = Vector2(0, 66)
		bt.add_theme_font_size_override("font_size", 28)
		bt.pressed.connect(b[1])
		if primero:
			Estilo.boton_principal(bt)
			primero = false
		v.add_child(bt)

## 0.6: tienda del Armero (al tocar su forja); la partida se para mientras está abierta
var _tienda: Control = null
func abrir_tienda() -> void:
	if _tienda or editor or partida.en_pausa or partida.obj.armero.is_empty():
		return
	partida.en_pausa = true
	_soltar_joy()
	_tienda = Tienda.new()
	_tienda.partida = partida
	_tienda.cerrada.connect(func():
		_tienda = null
		partida.en_pausa = false)
	raiz.add_child(_tienda)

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
