extends Control
## 0.5: Investigación. Los 11 árboles del original (SkillTreeData) con sus nodos, iconos y textos.
## Se gasta la arcana que dan las partidas. Un nodo se abre cuando su padre tiene investigada su primera receta;
## en los nodos de bala las recetas van en orden: la bala y después sus «+1..+4».

signal cerrado
const Estilo := preload("res://scripts/ui/estilo.gd")

const TAM := 92.0        # lado de cada nodo
const PASO_X := 150.0    # distancia entre generaciones
const PASO_Y := 112.0    # distancia entre hermanos
const ORO := Color(1.0, 0.82, 0.45)
const LLEGA := {"pocion": "las pociones (0.6)", "construccion": "la Torre (0.11)", "objeto": "la Torre (0.11)"}

var arbol_actual := 0
var nodo_sel: Dictionary = {}
var _lienzo: Control
var _scroll: ScrollContainer
var _pestanas: HBoxContainer
var _arcana: Label
var _progreso: Label
var _det_icono: TextureRect
var _det_nombre: Label
var _det_desc: Label
var _det_lista: Label
var _det_boton: Button
var _pos: Dictionary = {}     # id de nodo -> centro en el lienzo
var _botones: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fondo := ColorRect.new()
	fondo.color = Color(0.05, 0.035, 0.09, 1.0)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var vp := get_viewport().get_visible_rect().size
	var vertical := vp.y > vp.x
	var raiz := VBoxContainer.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.offset_left = 16; raiz.offset_right = -16; raiz.offset_top = 12; raiz.offset_bottom = -12
	raiz.add_theme_constant_override("separation", 8)
	add_child(raiz)
	# cabecera: título, arcana, progreso y cerrar
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 18)
	raiz.add_child(cab)
	var t := Estilo.titulo("Investigación", 36)
	cab.add_child(t)
	_arcana = _label("", 26, Color(0.75, 0.6, 1.0), false)
	cab.add_child(_arcana)
	_progreso = _label("", 20, Color(0.85, 0.82, 0.78), false)
	_progreso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(_progreso)
	var x := Button.new()
	x.text = "Cerrar"
	x.custom_minimum_size = Vector2(130, 56)
	x.add_theme_font_size_override("font_size", 24)
	x.pressed.connect(_cerrar)
	cab.add_child(x)
	# pestañas: una por árbol
	var sp := ScrollContainer.new()
	preload("res://scripts/ui/arrastre.gd").activar(sp)   # 0.10: arrastrar la lista aunque el dedo empiece en un botón
	sp.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sp.custom_minimum_size = Vector2(0, 62)
	raiz.add_child(sp)
	_pestanas = HBoxContainer.new()
	_pestanas.add_theme_constant_override("separation", 6)
	sp.add_child(_pestanas)
	for i in Datos.investigacion.get("arboles", []).size():
		var a: Dictionary = Datos.investigacion.arboles[i]
		var b := Button.new()
		b.text = _corto(str(a.nombre))
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 54)
		b.add_theme_font_size_override("font_size", 19)
		b.pressed.connect(_elegir_arbol.bind(i))
		_pestanas.add_child(b)
	# cuerpo: árbol + detalle (a la derecha en horizontal, abajo en vertical)
	var cuerpo: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 10)
	raiz.add_child(cuerpo)
	_scroll = ScrollContainer.new()
	preload("res://scripts/ui/arrastre.gd").activar(_scroll)   # 0.10: arrastrar la lista aunque el dedo empiece en un botón
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(_scroll)
	_lienzo = Control.new()
	_lienzo.draw.connect(_dibujar_lineas)
	_scroll.add_child(_lienzo)
	var det := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.12, 0.08, 0.16, 0.98)
	st.border_color = ORO
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	st.content_margin_left = 14; st.content_margin_right = 14; st.content_margin_top = 12; st.content_margin_bottom = 12
	det.add_theme_stylebox_override("panel", st)
	if vertical:
		det.custom_minimum_size = Vector2(0, 430)
	else:
		det.custom_minimum_size = Vector2(380, 0)
	cuerpo.add_child(det)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	det.add_child(dv)
	var fila := HBoxContainer.new()
	dv.add_child(fila)
	_det_icono = TextureRect.new()
	_det_icono.custom_minimum_size = Vector2(80, 80)
	_det_icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_det_icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fila.add_child(_det_icono)
	_det_nombre = _label("", 24, ORO)
	_det_nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(_det_nombre)
	var sd := ScrollContainer.new()
	preload("res://scripts/ui/arrastre.gd").activar(sd)   # 0.10: arrastrar la lista aunque el dedo empiece en un botón
	sd.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sd.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dv.add_child(sd)
	var sdv := VBoxContainer.new()
	sdv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sd.add_child(sdv)
	_det_desc = _label("", 18, Color(0.9, 0.87, 0.82))
	sdv.add_child(_det_desc)
	_det_lista = _label("", 17, Color(0.78, 0.74, 0.9))
	sdv.add_child(_det_lista)
	_det_boton = Button.new()
	_det_boton.custom_minimum_size = Vector2(0, 66)
	_det_boton.add_theme_font_size_override("font_size", 24)
	_det_boton.pressed.connect(_investigar)
	dv.add_child(_det_boton)
	_elegir_arbol(0)

## «Investigación de fuego de hechicero» -> «Fuego de hechicero» (la pestaña ya está en Investigación)
static func _corto(n: String) -> String:
	for pre in ["Investigación de ", "Investigación "]:
		if n.begins_with(pre):
			n = n.substr(pre.length())
			return n.substr(0, 1).to_upper() + n.substr(1)
	return n

func _label(s: String, tam: int, c: Color, partir: bool = true) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", c)
	if partir:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(120, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

func arbol() -> Dictionary:
	return Datos.investigacion.arboles[arbol_actual]

func _elegir_arbol(i: int) -> void:
	arbol_actual = i
	for k in _pestanas.get_child_count():
		(_pestanas.get_child(k) as Button).button_pressed = k == i
	Sonido.efecto("clic", -6)
	nodo_sel = {}
	_construir()

## Coloca el árbol de izquierda a derecha: cada generación en una columna y los hermanos por su orden del original
func _construir() -> void:
	for c in _lienzo.get_children():
		c.queue_free()
	_pos.clear()
	_botones.clear()
	var a := arbol()
	var hijos := {}
	var raices: Array = []
	for n in a.nodos:
		var dep := int(n.depende)
		if dep < 0 or Datos.nodo(a, dep).is_empty():
			raices.append(n)
		else:
			hijos[dep] = hijos.get(dep, []) + [n]
	for k in hijos:
		hijos[k].sort_custom(func(x, y): return int(x.orden) < int(y.orden) if int(x.orden) != int(y.orden) else int(x.id) < int(y.id))
	var cuenta := [0]          # siguiente fila libre (en un Array para que la lambda la comparta)
	var filas := {}            # id -> fila (float)
	var prof := {}             # id -> generación
	var colocar := func(f: Callable, n: Dictionary, p: int) -> void:
		var hs: Array = hijos.get(int(n.id), [])
		for h in hs:
			f.call(f, h, p + 1)
		if hs.is_empty():
			filas[int(n.id)] = float(cuenta[0])
			cuenta[0] += 1
		else:
			filas[int(n.id)] = (float(filas[int(hs[0].id)]) + float(filas[int(hs[-1].id)])) / 2.0
		prof[int(n.id)] = p
	for r in raices:
		colocar.call(colocar, r, 0)
	for id in filas:
		_pos[id] = Vector2(TAM / 2 + 20 + int(prof[id]) * PASO_X, TAM / 2 + 20 + float(filas[id]) * PASO_Y)
	var maxp := Vector2.ZERO
	for id in _pos:
		maxp = maxp.max(_pos[id])
	_lienzo.custom_minimum_size = maxp + Vector2(TAM, TAM)
	for n in a.nodos:
		_boton_nodo(n)
	if nodo_sel.is_empty() and not a.nodos.is_empty():
		nodo_sel = raices[0] if not raices.is_empty() else a.nodos[0]
	_refrescar()

func _boton_nodo(n: Dictionary) -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(TAM, TAM)
	b.size = Vector2(TAM, TAM)
	b.position = _pos[int(n.id)] - Vector2(TAM, TAM) / 2
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rid0: String = str(n.recetas[0]) if not n.recetas.is_empty() else ""
	b.icon = Datos.icono_receta(rid0)
	b.pressed.connect(func():
		Sonido.efecto("clic", -6)
		nodo_sel = n
		_refrescar())
	var et := Label.new()
	et.add_theme_font_size_override("font_size", 17)
	et.add_theme_color_override("font_outline_color", Color.BLACK)
	et.add_theme_constant_override("outline_size", 5)
	et.position = Vector2(4, TAM - 26)
	et.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(et)
	b.set_meta("etiqueta", et)
	_lienzo.add_child(b)
	_botones[int(n.id)] = b

## Estado de un nodo: 2 completo, 1 abierto, 0 cerrado
func _estado(n: Dictionary) -> int:
	if Datos.siguiente_receta(n) == "":
		return 2
	return 1 if Datos.nodo_abierto(arbol(), n) else 0

func _refrescar() -> void:
	_arcana.text = "Arcana %d" % int(Datos.progreso.get("arcana", 0))
	_progreso.text = "%d / %d recetas" % [Datos.recetas_hechas(), Datos.recetas_total()]
	var a := arbol()
	for n in a.nodos:
		var b: Button = _botones[int(n.id)]
		var e := _estado(n)
		# 0.7: cajas de nodo del árbol original (completo, a medias, abierto o cerrado)
		var hechas0 := 0
		for rid0 in n.recetas:
			if Datos.investigada(str(rid0)):
				hechas0 += 1
		var caja: String = "skill-box-container-" + (["locked", "unlearned", "complete"][e] if not (e == 1 and hechas0 > 0) else "partial")
		var st := StyleBoxTexture.new()
		st.texture = Estilo.tex(caja)
		st.content_margin_left = 10; st.content_margin_right = 10; st.content_margin_top = 10; st.content_margin_bottom = 10
		if n == nodo_sel:
			st.modulate_color = Color(1.5, 1.3, 1.0)
		elif e == 1 and Datos.puede_investigar(a, n):
			st.modulate_color = Color(1.0, 1.25, 1.0)
		for s in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(s, st)
		b.modulate = Color(1, 1, 1) if e > 0 else Color(0.45, 0.45, 0.5)
		var hechas := 0
		for rid in n.recetas:
			if Datos.investigada(str(rid)):
				hechas += 1
		var et: Label = b.get_meta("etiqueta")
		et.text = ("%d/%d" % [hechas, n.recetas.size()]) if n.recetas.size() > 1 else ("✓" if e == 2 else "")
		et.add_theme_color_override("font_color", ORO if e == 2 else Color(1, 1, 1))
	_lienzo.queue_redraw()
	_detalle()

func _dibujar_lineas() -> void:
	var a := arbol()
	for n in a.nodos:
		var dep := int(n.depende)
		if dep < 0 or not _pos.has(dep):
			continue
		var desde: Vector2 = _pos[dep] + Vector2(TAM / 2, 0)
		var hasta: Vector2 = _pos[int(n.id)] - Vector2(TAM / 2, 0)
		var medio := (desde.x + hasta.x) / 2.0
		var c := ORO if _estado(n) > 0 else Color(0.35, 0.32, 0.4)
		_lienzo.draw_polyline(PackedVector2Array([desde, Vector2(medio, desde.y), Vector2(medio, hasta.y), hasta]), c, 3.0, true)

func _detalle() -> void:
	if nodo_sel.is_empty():
		return
	var a := arbol()
	var n := nodo_sel
	var sig := Datos.siguiente_receta(n)
	var rid: String = sig if sig != "" else str(n.recetas[-1])
	var r := Datos.receta(rid)
	_det_icono.texture = Datos.icono_receta(rid)
	_det_nombre.text = str(r.get("nombre", rid))
	var desc := str(r.get("desc", ""))
	match str(r.get("tipo", "")):
		"mas":
			var bid := str(r.bala)
			var b0 := Datos.bala_nivel(bid, int(r.nivel) - 1)
			var b1 := Datos.bala_nivel(bid, int(r.nivel))
			desc = "Mejora la %s a su versión +%d del original. Las balas disparan con este nivel en todas las partidas." % [str(Datos.balas.get(bid, {}).get("nombre", bid)), int(r.nivel)]
			if float(b1.get("dano", 0)) != float(b0.get("dano", 0)):
				desc += "\nDaño %d → %d" % [int(b0.get("dano", 0)), int(b1.get("dano", 0))]
		"bala", "polvora":
			if bool(Opciones.v.get("bloqueos_investigacion", false)):
				desc += "\n\nAl investigarla, sale en la subida de nivel."
			else:
				desc += "\n\n(Con los bloqueos del original desactivados ya sale en la subida de nivel.)"
		var tipo:
			if LLEGA.has(tipo):
				desc += "\n\nSu efecto llega con %s; queda investigada para entonces." % LLEGA[tipo]
	_det_desc.text = desc
	var lineas: Array = []
	if n.recetas.size() > 1:
		for x in n.recetas:
			var rx := Datos.receta(str(x))
			lineas.append(("✓ " if Datos.investigada(str(x)) else "· ") + str(rx.get("nombre", x)) + ("" if Datos.investigada(str(x)) else "  (%d)" % Datos.coste_receta(str(x))))
	_det_lista.text = "\n".join(lineas)
	if sig == "":
		_det_boton.text = "Investigado"
		_det_boton.disabled = true
	elif not Datos.nodo_abierto(a, n):
		var padre := Datos.nodo(a, int(n.depende))
		_det_boton.text = "Antes: " + str(Datos.receta(str(padre.recetas[0])).get("nombre", "")) if not padre.is_empty() else "Cerrado"
		_det_boton.disabled = true
	else:
		_det_boton.text = "Investigar (%d arcana)" % Datos.coste_receta(sig)
		_det_boton.disabled = not Datos.puede_investigar(a, n)

func _investigar() -> void:
	var rid: String = Datos.siguiente_receta(nodo_sel)
	var coste: int = Datos.coste_receta(rid) if rid != "" else 0
	if Datos.investigar(arbol(), nodo_sel):
		# 0.15: el Laboratorio de la Torre devuelve parte de la arcana
		var dev := int(floor(coste * load("res://scripts/core/torre.gd").bono_edificio("investigacion")))
		if dev > 0:
			Datos.progreso["arcana"] = int(Datos.progreso.get("arcana", 0)) + dev
			Datos.guardar_progreso()
		Sonido.efecto("t_investigar", -2)   # 0.23.2
		_refrescar()

func _cerrar() -> void:
	Sonido.efecto("clic", -6)
	cerrado.emit()
	queue_free()
