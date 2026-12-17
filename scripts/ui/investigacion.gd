extends Control
## 0.5: Investigación (los árboles de habilidad del original). Se gasta la arcana que dan las partidas para
## desbloquear balas, pólvoras y pociones, y para subir el daño de cada familia de bala.

const Arrastre := preload("res://scripts/ui/arrastre.gd")

var _arbol := 0
var _lista: VBoxContainer
var _arcana: Label
var _progreso: Label
var _pestanas: HBoxContainer
var _visibles: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for a in Datos.arboles:
		if Datos.arbol_visible(a):
			_visibles.append(a)
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.02, 0.06, 1.0)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, 16)
	add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	# cabecera
	var cab := HFlowContainer.new()
	cab.add_theme_constant_override("h_separation", 18)
	v.add_child(cab)
	var t := Label.new()
	t.text = "Investigación"
	t.add_theme_font_size_override("font_size", 34)
	t.add_theme_color_override("font_color", Color(0.8, 0.65, 1.0))
	cab.add_child(t)
	_arcana = Label.new()
	_arcana.add_theme_font_size_override("font_size", 26)
	_arcana.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	cab.add_child(_arcana)
	_progreso = Label.new()
	_progreso.add_theme_font_size_override("font_size", 20)
	cab.add_child(_progreso)
	var cerrar := Button.new()
	cerrar.text = "Volver"
	cerrar.custom_minimum_size = Vector2(150, 56)
	cerrar.add_theme_font_size_override("font_size", 24)
	cerrar.pressed.connect(func():
		Sonido.efecto("clic", -4)
		queue_free())
	cab.add_child(cerrar)
	var ayuda := Label.new()
	ayuda.text = "La arcana sale de cada partida (más si duras, matas jefes o ganas; si caes conservas el 75 %). Las estaciones de la Investigación básica abren el árbol de cada escuela."
	ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ayuda.add_theme_font_size_override("font_size", 17)
	ayuda.add_theme_color_override("font_color", Color(0.8, 0.8, 0.85))
	v.add_child(ayuda)
	# pestañas: un árbol por escuela
	var sp := ScrollContainer.new()
	sp.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sp.custom_minimum_size = Vector2(0, 64)
	v.add_child(sp)
	_pestanas = HBoxContainer.new()
	_pestanas.add_theme_constant_override("separation", 8)
	sp.add_child(_pestanas)
	Arrastre.activar(sp)
	# lista de nodos
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 8)
	sc.add_child(_lista)
	Arrastre.activar(sc)
	_rehacer()

func _rehacer() -> void:
	_arcana.text = "Arcana: %d" % int(Datos.progreso.get("arcana", 0))
	var c: Vector2i = Datos.contar_rangos()
	_progreso.text = "%d / %d investigado" % [c.x, c.y]
	for n in _pestanas.get_children():
		n.queue_free()
	for i in _visibles.size():
		var a: Dictionary = _visibles[i]
		var b := Button.new()
		b.text = _corto(str(a.nombre)) + ("" if Datos.arbol_abierto(a) else " (cerrado)")
		b.toggle_mode = true
		b.button_pressed = i == _arbol
		b.custom_minimum_size = Vector2(0, 56)
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func():
			_arbol = i
			Sonido.efecto("clic", -6)
			_rehacer())
		_pestanas.add_child(b)
	for n in _lista.get_children():
		n.queue_free()
	var a: Dictionary = _visibles[_arbol]
	if not Datos.arbol_abierto(a):
		var aviso := Label.new()
		aviso.text = "Este árbol se abre con la %s (en Investigación básica). Su primera bala ya está disponible." % _nombre_receta(Datos.estacion_de(str(a.id)))
		aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		aviso.add_theme_font_size_override("font_size", 19)
		aviso.add_theme_color_override("font_color", Color(1, 0.8, 0.45))
		_lista.add_child(aviso)
	var nodos: Array = a.nodos.filter(func(n): return Datos.nodo_visible(a, n))
	nodos.sort_custom(func(x, y): return [int(x.prof), int(x.orden), int(x.id)] < [int(y.prof), int(y.orden), int(y.id)])
	for n in nodos:
		_lista.add_child(_tarjeta(a, n))

func _corto(t: String) -> String:
	if t.length() <= 22:
		return t
	var c := t.replace("Investigación de ", "").replace("Investigación ", "")
	return c.substr(0, 1).to_upper() + c.substr(1)

func _limpiar(t: String) -> String:
	var r := RegEx.new()
	r.compile("<[^>]*>")
	return r.sub(t, "", true).replace(" • ", "\n• ").strip_edges()

func _nombre_receta(receta: String) -> String:
	for a in Datos.arboles:
		for n in a.nodos:
			for r in n.rangos:
				if str(r.receta) == receta:
					return str(r.nombre)
	return receta

func _tarjeta(a: Dictionary, n: Dictionary) -> Control:
	var hechos := 0
	var sig: Dictionary = {}
	for r in n.rangos:
		if Datos.rango_hecho(str(r.receta)):
			hechos += 1
		elif sig.is_empty():
			sig = r
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.12, 0.09, 0.18, 0.95) if not sig.is_empty() else Color(0.08, 0.16, 0.1, 0.95)
	st.set_corner_radius_all(10)
	st.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", st)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	var ic := TextureRect.new()
	ic.custom_minimum_size = Vector2(64, 64)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var obj: Dictionary = (sig if not sig.is_empty() else n.rangos[-1]).objeto
	if str(obj.tipo) == "bala" and Datos.balas.has(str(obj.id)):
		ic.texture = Datos.icono_bala(str(obj.id))
	elif str(n.bala) != "" and Datos.balas.has(str(n.bala)):
		ic.texture = Datos.icono_bala(str(n.bala))
	elif str(obj.tipo) == "pocion":
		ic.texture = Datos.textura("res://assets/iconos/pociones/%s.png" % str(obj.id))
	h.add_child(ic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var r0: Dictionary = sig if not sig.is_empty() else n.rangos[-1]
	var nom := Label.new()
	nom.text = str(r0.nombre) + ("   (%d/%d)" % [hechos, n.rangos.size()] if n.rangos.size() > 1 else "")
	nom.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nom.add_theme_font_size_override("font_size", 22)
	nom.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	v.add_child(nom)
	var d := Label.new()
	d.text = _limpiar(str(r0.desc)) + _extra(obj, str(r0.receta))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_size_override("font_size", 17)
	v.add_child(d)
	var b := Button.new()
	b.custom_minimum_size = Vector2(170, 64)
	b.add_theme_font_size_override("font_size", 20)
	if sig.is_empty():
		b.text = "Hecho"
		b.disabled = true
	elif Datos.rango_disponible(str(sig.receta)):
		var coste := int(sig.coste)
		b.text = "Investigar\n%d arcana" % coste
		b.disabled = int(Datos.progreso.get("arcana", 0)) < coste
		b.pressed.connect(func():
			if Datos.investigar(str(sig.receta)):
				Sonido.efecto("carga_bala", -4)
				_rehacer())
	else:
		b.text = "Bloqueado\n%d arcana" % int(sig.coste)
		b.disabled = true
		var falta := Label.new()
		falta.text = _por_que(a, n)
		falta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		falta.add_theme_font_size_override("font_size", 16)
		falta.add_theme_color_override("font_color", Color(1, 0.7, 0.45))
		v.add_child(falta)
	h.add_child(b)
	return p

func _extra(obj: Dictionary, receta: String) -> String:
	match str(obj.tipo):
		"mejora":
			return "\nEn el survivor: +%d%% de daño a esta bala por rango." % int(Datos.MEJORA_POR_RANGO * 100)
		"torre":
			var ab := str(Datos.ESTACIONES.get(receta, ""))
			return "\nEn el survivor: abre las ramas que dependen de ella." if ab == "" else "\nEn el survivor: abre su árbol de investigación."
	return ""

func _por_que(a: Dictionary, n: Dictionary) -> String:
	if not Datos.arbol_abierto(a):
		return "Necesita la %s." % _nombre_receta(Datos.estacion_de(str(a.id)))
	for q in a.nodos:
		if int(q.id) == int(n.depende):
			return "Necesita: %s." % str(q.rangos[0].nombre)
	return "Necesita el rango anterior."
