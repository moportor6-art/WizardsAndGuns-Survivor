extends Control
## Ventana de Opciones con pestañas: Gráficos, Sonido y Actualizador.

signal cerrada

var _lb_estado: Label
var _lb_version: Label
var _bt_descargar: Button
var _bt_completo: Button
var _bt_reiniciar: Button
var _barra: ProgressBar

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.02, 0.06, 0.78)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var vp := get_viewport().get_visible_rect().size
	var ancho := minf(760.0, vp.x - 30.0)
	var alto := minf(600.0, vp.y - 40.0)
	var panel := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.13, 0.1, 0.08, 0.98)
	st.border_color = Color(0.7, 0.55, 0.35)
	st.set_border_width_all(3)
	st.set_corner_radius_all(14)
	st.content_margin_left = 24; st.content_margin_right = 24; st.content_margin_top = 18; st.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", st)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -ancho / 2; panel.offset_right = ancho / 2; panel.offset_top = -alto / 2; panel.offset_bottom = alto / 2
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var cab := HBoxContainer.new()
	v.add_child(cab)
	var t := _texto("Opciones", 32)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(t)
	var cerrar := _boton("Cerrar", _cerrar)
	cerrar.custom_minimum_size = Vector2(140, 56)
	cab.add_child(cerrar)
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 22)
	v.add_child(tabs)
	tabs.add_child(_pestana_graficos())
	tabs.add_child(_pestana_sonido())
	tabs.add_child(_pestana_actualizador())
	if Actualizador.aviso_arranque != "" or get_meta("abrir_actualizador", false):
		tabs.current_tab = 2

func _texto(s: String, t: int = 20) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", t)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _boton(s: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(0, 58)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(func():
		Sonido.efecto("clic", -6)
		f.call())
	return b

func _check(s: String, clave: String) -> CheckButton:
	var c := CheckButton.new()
	c.text = s
	c.button_pressed = bool(Opciones.v.get(clave, false))
	c.add_theme_font_size_override("font_size", 22)
	c.toggled.connect(func(x): Opciones.poner(clave, x))
	return c

func _caja(nombre: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nombre
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_constant_override("separation", 12)
	sc.add_child(c)
	return c

func _pestana_graficos() -> Control:
	var c := _caja("Gráficos")
	c.add_child(_texto("Límite de FPS"))
	var fps := OptionButton.new()
	fps.add_theme_font_size_override("font_size", 22)
	fps.custom_minimum_size = Vector2(0, 54)
	var valores := [0, 144, 120, 90, 60, 30]
	for x in valores:
		fps.add_item("Sin tope" if x == 0 else "%d FPS" % x)
	fps.selected = maxi(0, valores.find(int(Opciones.v.fps_max)))
	fps.item_selected.connect(func(i): Opciones.poner("fps_max", valores[i]))
	c.add_child(fps)
	c.add_child(_check("Números de daño", "numeros"))
	c.add_child(_check("Mostrar FPS", "mostrar_fps"))
	c.add_child(_check("Vibración", "vibracion"))
	return c.get_parent()

func _pestana_sonido() -> Control:
	var c := _caja("Sonido")
	for par in [["Música", "musica"], ["Efectos", "efectos"]]:
		c.add_child(_texto(par[0]))
		var s := HSlider.new()
		s.min_value = 0.0; s.max_value = 1.0; s.step = 0.05
		s.value = float(Opciones.v.get(par[1], 0.8))
		s.custom_minimum_size = Vector2(0, 44)
		var clave: String = par[1]
		s.value_changed.connect(func(x): Opciones.poner(clave, x))
		c.add_child(s)
	return c.get_parent()

func _pestana_actualizador() -> Control:
	var c := _caja("Actualizador")
	_lb_version = _texto("")
	c.add_child(_lb_version)
	c.add_child(_check("Buscar actualización al abrir el juego", "buscar_al_iniciar"))
	_lb_estado = _texto(Actualizador.aviso_arranque)
	_lb_estado.add_theme_color_override("font_color", Color(1, 0.85, 0.5))
	c.add_child(_lb_estado)
	_barra = ProgressBar.new()
	_barra.custom_minimum_size = Vector2(0, 20)
	_barra.visible = false
	c.add_child(_barra)
	c.add_child(_boton("Buscar actualización", _buscar))
	_bt_descargar = _boton("Descargar e instalar", Actualizador.descargar)
	_bt_completo = _boton("Descargar el juego completo (APK)", Actualizador.abrir_descarga_completa)
	_bt_reiniciar = _boton("Reiniciar ahora", Actualizador.reiniciar)
	for b in [_bt_descargar, _bt_completo, _bt_reiniciar]:
		b.visible = false
		c.add_child(b)
	c.add_child(_boton("Volver a la versión de la APK", func():
		Actualizador.volver_a_apk()
		_refrescar_version()))
	Actualizador.estado.connect(_al_estado)
	Actualizador.resultado.connect(_al_resultado)
	Actualizador.progreso.connect(_al_progreso)
	_refrescar_version()
	if not Actualizador.manifiesto.is_empty():
		_al_resultado(Actualizador.evaluar(Actualizador.manifiesto))
	return c.get_parent()

## Si la búsqueda automática del arranque sigue en curso, se cancela antes de buscar otra vez
## (antes salía "No se pudo conectar (44)": ERR_BUSY).
func _buscar() -> void:
	if not Actualizador._descargando:
		Actualizador._http.cancel_request()
	Actualizador.buscar()

func _refrescar_version() -> void:
	var t := "Versión instalada: %s   ·   APK base: %s" % [Actualizador.version_actual, Actualizador.VERSION_APK]
	if Actualizador.parche_cargado != "":
		t += "\nParche activo: " + Actualizador.parche_cargado
	_lb_version.text = t

func _al_estado(t: String) -> void:
	_lb_estado.text = t

func _al_resultado(tipo: String) -> void:
	_bt_descargar.visible = tipo == "disponible"
	_bt_completo.visible = tipo == "apk"
	_bt_reiniciar.visible = tipo == "listo"
	_barra.visible = false
	if tipo == "listo":
		_refrescar_version()

func _al_progreso(rec: int, total: int) -> void:
	if total > 0:
		_barra.visible = true
		_barra.max_value = total
		_barra.value = rec
		_lb_estado.text = "Descargando... %s de %s" % [Actualizador.tam_texto(rec), Actualizador.tam_texto(total)]

func _cerrar() -> void:
	for s in [[Actualizador.estado, _al_estado], [Actualizador.resultado, _al_resultado], [Actualizador.progreso, _al_progreso]]:
		if s[0].is_connected(s[1]):
			s[0].disconnect(s[1])
	cerrada.emit()
	queue_free()
