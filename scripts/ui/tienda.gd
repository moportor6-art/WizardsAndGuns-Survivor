extends Control
## 0.6: tienda del Armero (el Joven Joshua del original) dentro de la partida.
## Pestañas Comprar, Vender y Recompra; saludo y despedida con sus diálogos originales en español.

signal cerrada

const Estilo := preload("res://scripts/ui/estilo.gd")
const Mejora := preload("res://scripts/ui/mejora.gd")

var partida: Node2D
var pestana := "comprar"
var _lista: VBoxContainer
var _oro: Label
var _frase: Label
var _botones_pestana: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.04, 0.75)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	var vp := get_viewport().get_visible_rect().size
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Estilo.ventana())
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mx := maxf(10.0, (vp.x - 1100.0) / 2.0)
	panel.offset_left = mx; panel.offset_right = -mx; panel.offset_top = 10; panel.offset_bottom = -10
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 12)
	v.add_child(cab)
	var ic := TextureRect.new()
	ic.texture = Estilo.tex("map-icon-young-joshua")
	ic.custom_minimum_size = Vector2(64, 62)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cab.add_child(ic)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(tv)
	var t := Estilo.titulo("%s · El Armero" % Datos.t("Name/NPC/Gunsmith", "Joven Joshua"), 34)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tv.add_child(t)
	_frase = Label.new()
	_frase.text = "«%s»" % _dialogo(["greeting-0", "greeting-1", "greeting-2", "interaction-0"])
	_frase.add_theme_font_size_override("font_size", 20)
	_frase.add_theme_color_override("font_color", Color(0.9, 0.82, 0.7))
	_frase.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(_frase)
	var vertical := vp.y > vp.x
	_oro = Estilo.titulo("", 30, Color(1.0, 0.82, 0.3))
	if vertical:
		_oro.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tv.add_child(_oro)
	else:
		cab.add_child(_oro)
	var pes := HBoxContainer.new()
	pes.add_theme_constant_override("separation", 8)
	v.add_child(pes)
	for k in [["comprar", "Comprar"], ["vender", "Vender"], ["recompra", "Recompra"]]:
		var b := Button.new()
		b.text = k[1]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(118 if vertical else 170, 56)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL if vertical else Control.SIZE_FILL
		b.pressed.connect(func():
			Sonido.efecto("clic", -6)
			pestana = k[0]
			_refrescar())
		pes.add_child(b)
		_botones_pestana[k[0]] = b
	var cerrar := Button.new()
	cerrar.text = "Seguir luchando"
	cerrar.custom_minimum_size = Vector2(0, 56)
	cerrar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cerrar.pressed.connect(cerrar_tienda)
	Estilo.boton_principal(cerrar)
	if vertical:
		v.add_child(cerrar)
	else:
		pes.add_child(cerrar)
	v.add_child(Estilo.separador())
	var sc := ScrollContainer.new()
	preload("res://scripts/ui/arrastre.gd").activar(sc)   # 0.10: arrastrar la lista aunque el dedo empiece en un botón
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 8)
	sc.add_child(_lista)
	Sonido.efecto("menu_abrir", -6)
	_refrescar()

## Diálogo original del Armero (Dialogue/Gunsmith-0-...) por uno de sus términos, al azar
func _dialogo(claves: Array) -> String:
	var k: String = claves[randi() % claves.size()]
	return Datos.t("Dialogue/Gunsmith-0-" + k, "")

func _refrescar() -> void:
	_oro.text = "Oro %d" % int(partida.oro)
	for k in _botones_pestana:
		_botones_pestana[k].button_pressed = k == pestana
	for c in _lista.get_children():
		c.queue_free()
	var o = partida.obj
	var items: Array = []
	match pestana:
		"comprar": items = o.armero.get("stock", [])
		"vender": items = o.vendibles()
		"recompra": items = o.recompra
	if items.is_empty():
		var l := Label.new()
		l.text = {"comprar": "No le queda nada.", "vender": "No llevas nada que venderle.", "recompra": "Aún no le has vendido nada."}[pestana]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lista.add_child(l)
	for op in items:
		_lista.add_child(_fila(op))

func _fila(op: Dictionary) -> Control:
	var info: Dictionary = Mejora.describir(op)
	var panel := PanelContainer.new()
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	panel.add_child(fila)
	var ic := TextureRect.new()
	ic.texture = info.icono
	ic.custom_minimum_size = Vector2(70, 70)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fila.add_child(ic)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(tv)
	var n := Label.new()
	n.text = "%s · %s" % [str(info.nombre), str(info.tipo)]
	n.add_theme_font_size_override("font_size", 22)
	n.add_theme_color_override("font_color", info.color)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(n)
	var d := Label.new()
	d.text = str(info.desc).replace("\n", " · ")
	d.add_theme_font_size_override("font_size", 16)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(d)
	var b := Button.new()
	b.custom_minimum_size = Vector2(150, 64)
	var pr := int(op.get("precio", 0))
	match pestana:
		"comprar":
			b.text = "Vendido" if bool(op.get("vendido", false)) else "Comprar %d" % pr
			b.disabled = bool(op.get("vendido", false)) or partida.oro < pr
			b.pressed.connect(func():
				if partida.obj.comprar(op):
					_frase.text = "«%s»" % _dialogo(["farewell-0", "farewell-3", "farewell-4"])
				_refrescar())
		"vender":
			b.text = "Vender %d" % pr
			b.pressed.connect(func():
				partida.obj.vender(op)
				_refrescar())
		"recompra":
			b.text = "Recomprar %d" % pr
			b.disabled = partida.oro < pr
			b.pressed.connect(func():
				partida.obj.recomprar(op)
				_refrescar())
	if not b.disabled and pestana == "comprar":
		Estilo.boton_principal(b)
	fila.add_child(b)
	return panel

func cerrar_tienda() -> void:
	Sonido.efecto("menu_cerrar", -6)
	partida.hud.aviso("«%s»" % _dialogo(["farewell-0", "farewell-1", "farewell-2", "farewell-3", "farewell-4"]))
	cerrada.emit()
	queue_free()
