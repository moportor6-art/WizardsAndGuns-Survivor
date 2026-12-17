extends Control
## 0.22: lector de libros. El texto va sobre el pergamino del diario del original (journal-bg); los carteles de
## «Se busca» sobre el cartel del original con el dibujo del Jinete. Flechas para pasar al libro anterior o
## siguiente de los encontrados. La primera lectura da arcana (y el bono de la escuela si se completa).
## Uso: Lector.abrir(padre, id, al_cerrar)

const Estilo := preload("res://scripts/ui/estilo.gd")
const L := preload("res://scripts/core/libros.gd")

var id := ""
var al_cerrar: Callable
var _fondo: TextureRect
var _dibujo: TextureRect
var _titulo: Label
var _autor: Label
var _texto: RichTextLabel
var _premio: Label
var _sc: ScrollContainer
var _caja: Control

static func abrir(padre: Node, libro_id: String, fin: Callable = Callable()) -> Control:
	var x = load("res://scripts/ui/lector.gd").new()
	x.id = libro_id
	x.al_cerrar = fin
	padre.add_child(x)
	return x

func _ready() -> void:
	theme = Estilo.tema()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var sombra := ColorRect.new()
	sombra.color = Color(0, 0, 0, 0.8)
	sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sombra)
	_caja = Control.new()
	add_child(_caja)
	_fondo = TextureRect.new()
	_fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fondo.stretch_mode = TextureRect.STRETCH_SCALE
	_caja.add_child(_fondo)
	_dibujo = TextureRect.new()
	_dibujo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dibujo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dibujo.modulate = Color(0.25, 0.12, 0.06, 0.9)
	_caja.add_child(_dibujo)
	var v := VBoxContainer.new()
	v.name = "v"
	v.add_theme_constant_override("separation", 6)
	_caja.add_child(v)
	_titulo = Label.new()
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_titulo.add_theme_font_override("font", Estilo.fuente(true))
	_titulo.add_theme_color_override("font_color", Color(0.32, 0.15, 0.06))
	_titulo.add_theme_constant_override("outline_size", 0)
	v.add_child(_titulo)
	_autor = Label.new()
	_autor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_autor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_autor.add_theme_color_override("font_color", Color(0.42, 0.25, 0.14))
	_autor.add_theme_constant_override("outline_size", 0)
	v.add_child(_autor)
	_sc = ScrollContainer.new()
	_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preload("res://scripts/ui/arrastre.gd").activar(_sc)
	v.add_child(_sc)
	_texto = RichTextLabel.new()
	_texto.bbcode_enabled = true
	_texto.fit_content = true
	_texto.scroll_active = false
	_texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texto.add_theme_color_override("default_color", Color(0.18, 0.1, 0.06))
	_texto.add_theme_font_override("normal_font", Estilo.fuente())
	_texto.add_theme_font_override("bold_font", Estilo.fuente(true))
	_sc.add_child(_texto)
	_premio = Label.new()
	_premio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_premio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_premio.add_theme_color_override("font_color", Estilo.ORO)
	_premio.add_theme_color_override("font_outline_color", Color.BLACK)
	_premio.add_theme_constant_override("outline_size", 6)
	_premio.add_theme_font_size_override("font_size", 22)
	add_child(_premio)
	var abajo := HBoxContainer.new()
	abajo.name = "abajo"
	abajo.add_theme_constant_override("separation", 10)
	add_child(abajo)
	for par in [["◂", -1], ["Cerrar", 0], ["▸", 1]]:
		var b := Button.new()
		b.text = par[0]
		b.custom_minimum_size = Vector2(90 if par[1] != 0 else 220, 60)
		b.add_theme_font_size_override("font_size", 26)
		var paso: int = par[1]
		b.pressed.connect(func():
			Sonido.efecto("clic", -6)
			if paso == 0:
				cerrar()
			else:
				_mover(paso))
		abajo.add_child(b)
	preload("res://scripts/core/mando.gd").enfocar(self)
	_mostrar()

func _encontrados() -> Array:
	return L.D().get("libros", []).filter(func(l): return L.encontrado(str(l.id))).map(func(l): return str(l.id))

func _mover(paso: int) -> void:
	var ls := _encontrados()
	if ls.is_empty():
		return
	var i := ls.find(id)
	id = str(ls[(i + paso + ls.size()) % ls.size()])
	_mostrar()

func _mostrar() -> void:
	var l: Dictionary = L.libro(id)
	var cartel := str(l.get("escuela", "")) == "se_busca"
	_fondo.texture = load("res://assets/libros/cartel.png" if cartel else "res://assets/libros/pergamino.png")
	var dib := str(L.D().get("carteles", {}).get(id, ""))
	_dibujo.texture = load(dib) if cartel and dib != "" and ResourceLoader.exists(dib) else null
	_titulo.text = str(l.get("titulo", ""))
	_autor.text = str(l.get("autor", ""))
	_autor.visible = _autor.text != ""
	_texto.text = str(l.get("texto", ""))
	_sc.scroll_vertical = 0
	var nuevo: Array = L.leer(id)
	_premio.text = "Leído por primera vez: " + " · ".join(nuevo) if not nuevo.is_empty() else ""
	if not nuevo.is_empty():
		Sonido.efecto("nivel", -6)
	_colocar()

func _colocar() -> void:
	var vp := get_viewport_rect().size
	var cartel := str(L.libro(id).get("escuela", "")) == "se_busca"
	var prop := 386.0 / 512.0 if cartel else 511.0 / 727.0
	var alto := vp.y - 150.0
	var ancho := minf(alto * prop, vp.x - 30.0)
	if vp.x < vp.y:   # en vertical el pergamino ocupa casi todo el ancho
		ancho = vp.x - 30.0
		alto = minf(vp.y - 150.0, ancho / prop * 1.25)
	_caja.position = Vector2((vp.x - ancho) / 2.0, 20.0)
	_caja.size = Vector2(ancho, alto)
	_fondo.position = Vector2.ZERO
	_fondo.size = _caja.size
	_dibujo.position = Vector2(ancho * 0.12, alto * 0.08)
	_dibujo.size = Vector2(ancho * 0.76, alto * 0.42)
	_dibujo.visible = _dibujo.texture != null
	var v: VBoxContainer = _caja.get_node("v")
	var m := Vector2(ancho * 0.1, alto * 0.07)
	v.position = m + (Vector2(0, alto * 0.45) if _dibujo.visible else Vector2.ZERO)
	v.size = Vector2(ancho - m.x * 2.0, alto - m.y * 2.0 - (alto * 0.45 if _dibujo.visible else 0.0))
	var t := clampi(int(ancho / 26.0), 17, 26)
	_texto.add_theme_font_size_override("normal_font_size", t)
	_texto.add_theme_font_size_override("bold_font_size", t)
	_titulo.add_theme_font_size_override("font_size", t + 8)
	_autor.add_theme_font_size_override("font_size", t - 2)
	_premio.position = Vector2(20, _caja.position.y + alto + 6)
	_premio.size = Vector2(vp.x - 40, 30)
	var abajo: HBoxContainer = get_node("abajo")
	abajo.reset_size()
	abajo.position = Vector2((vp.x - abajo.size.x) / 2.0, vp.y - 76)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _caja:
		_colocar()

func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel"):
		cerrar()
		get_viewport().set_input_as_handled()

func cerrar() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	if al_cerrar.is_valid():
		al_cerrar.call()
