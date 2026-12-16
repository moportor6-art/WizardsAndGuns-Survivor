extends RefCounted
## 0.7: estilo de la interfaz original de Wizard with a Gun: fuente Londrina Solid (la del HUD original),
## paleta marrón/naranja y marcos 9-slice sacados del cliente (assets/ui, ui.json con los bordes).

const NARANJA := Color(0.96, 0.46, 0.1)
const ORO := Color(1.0, 0.8, 0.45)
const OSCURO := Color(0.09, 0.06, 0.05)
const MARRON := Color(0.17, 0.11, 0.08)
const TEXTO := Color(0.96, 0.9, 0.8)

static var _tema: Theme
static var _info: Dictionary = {}
static var _fuente: FontFile
static var _fuente_negra: FontFile

static func fuente(negra: bool = false) -> Font:
	if _fuente == null:
		_fuente = load("res://assets/fuentes/LondrinaSolid-Regular.ttf")
		_fuente_negra = load("res://assets/fuentes/LondrinaSolid-Black.ttf")
	return _fuente_negra if negra else _fuente

static func tex(n: String) -> Texture2D:
	return Datos.textura("res://assets/ui/%s.png" % n)

static func info(n: String) -> Dictionary:
	if _info.is_empty():
		var f := FileAccess.open("res://assets/ui/ui.json", FileAccess.READ)
		if f:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_info = d
	return _info.get(n, {})

## Marco 9-slice del original (los bordes salen de ui.json); escala < 1 achica las esquinas
static func marco(n: String, _escala: float = 1.0, margen: float = -1.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex(n)
	var b: Array = info(n).get("borde", [0, 0, 0, 0])
	s.texture_margin_left = b[0]; s.texture_margin_bottom = b[1]; s.texture_margin_right = b[2]; s.texture_margin_top = b[3]
	var m := margen if margen >= 0 else 14.0
	s.content_margin_left = m; s.content_margin_right = m; s.content_margin_top = m; s.content_margin_bottom = m
	return s

static func plano(bg: Color, borde: Color, ancho: int = 2, radio: int = 10, margen: float = 12.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = borde
	s.set_border_width_all(ancho)
	s.set_corner_radius_all(radio)
	s.content_margin_left = margen; s.content_margin_right = margen; s.content_margin_top = margen * 0.6; s.content_margin_bottom = margen * 0.6
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 3
	return s

## Tema global: se pone en la raíz del árbol al arrancar (autoload de Opciones)
static func tema() -> Theme:
	if _tema:
		return _tema
	var t := Theme.new()
	t.default_font = fuente()
	t.default_font_size = 24
	# botones: madera oscura con filo naranja; al tocar, el naranja del original
	var normal := plano(Color(0.15, 0.1, 0.08, 0.96), Color(0.55, 0.32, 0.14), 3, 12)
	var encima := plano(Color(0.24, 0.15, 0.1, 0.98), NARANJA, 3, 12)
	var pulsado := plano(NARANJA, Color(1.0, 0.8, 0.45), 3, 12)
	var apagado := plano(Color(0.1, 0.08, 0.07, 0.85), Color(0.25, 0.2, 0.17), 2, 12)
	for clase in ["Button", "OptionButton", "CheckButton"]:
		t.set_stylebox("normal", clase, normal)
		t.set_stylebox("hover", clase, encima)
		t.set_stylebox("pressed", clase, pulsado)
		t.set_stylebox("hover_pressed", clase, pulsado)
		t.set_stylebox("focus", clase, StyleBoxEmpty.new())
		t.set_stylebox("disabled", clase, apagado)
		t.set_color("font_color", clase, TEXTO)
		t.set_color("font_hover_color", clase, Color(1, 1, 1))
		t.set_color("font_pressed_color", clase, OSCURO)
		t.set_color("font_hover_pressed_color", clase, OSCURO)
		t.set_color("font_disabled_color", clase, Color(0.55, 0.5, 0.45))
		t.set_color("font_outline_color", clase, Color(0, 0, 0, 0.8))
		t.set_constant("outline_size", clase, 4)
	t.set_color("font_color", "Label", TEXTO)
	t.set_color("font_outline_color", "Label", Color(0.05, 0.02, 0.01))
	t.set_constant("outline_size", "Label", 5)
	# paneles y ventanas: el marco con filigrana del original
	t.set_stylebox("panel", "PanelContainer", marco("tooltip-background", 1.0, 22.0))
	t.set_stylebox("panel", "Panel", marco("tooltip-background", 1.0, 22.0))
	t.set_stylebox("panel", "TabContainer", plano(Color(0.08, 0.05, 0.05, 0.96), Color(0.45, 0.27, 0.12), 2, 10))
	t.set_stylebox("tab_selected", "TabContainer", plano(NARANJA, Color(1.0, 0.8, 0.45), 2, 8))
	t.set_stylebox("tab_unselected", "TabContainer", plano(Color(0.15, 0.1, 0.08), Color(0.4, 0.25, 0.12), 2, 8))
	t.set_stylebox("tab_hovered", "TabContainer", plano(Color(0.24, 0.15, 0.1), NARANJA, 2, 8))
	t.set_color("font_selected_color", "TabContainer", OSCURO)
	t.set_color("font_unselected_color", "TabContainer", TEXTO)
	t.set_color("font_hovered_color", "TabContainer", Color(1, 1, 1))
	# barras de desplazamiento con el agarre del original
	var agarre := marco("scrollbar-grabber", 1.0, 0.0)
	for c in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("grabber", c, agarre)
		t.set_stylebox("grabber_highlight", c, agarre)
		t.set_stylebox("grabber_pressed", c, agarre)
		t.set_stylebox("scroll", c, plano(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 0, 6, 4))
	# casillas: la del menú de ajustes del original
	var vacia := tex("ui-settings-checkbox-backing")
	var marcada := tex("ui-settings-checkmark")
	if vacia and marcada:
		t.set_icon("unchecked", "CheckButton", _icono_casilla(vacia, null))
		t.set_icon("checked", "CheckButton", _icono_casilla(vacia, marcada))
	_tema = t
	return t

static func _icono_casilla(fondo: Texture2D, marca: Texture2D) -> Texture2D:
	var im := fondo.get_image()
	im.resize(44, 44, Image.INTERPOLATE_LANCZOS)
	if marca:
		var m := marca.get_image()
		m.resize(44, 44, Image.INTERPOLATE_LANCZOS)
		im.blend_rect(m, Rect2i(0, 0, 44, 44), Vector2i.ZERO)
	return ImageTexture.create_from_image(im)

## Ventana grande (pausa, final, tienda): el marco negro con esquinas doradas del original
static func ventana() -> StyleBoxTexture:
	return marco("container-trimmed", 1.0, 46.0)

static func titulo(txt: String, tam: int = 44, color: Color = ORO) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", fuente(true))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 9)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

static func separador() -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex("separator-filigree-small")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(0, 28)
	r.modulate = Color(1, 0.85, 0.6, 0.9)
	return r

## Botón principal (confirmar) con la textura naranja del original
static func boton_principal(b: Button) -> Button:
	var s := marco("confirm-button", 1.0, 16.0)
	b.add_theme_stylebox_override("normal", s)
	b.add_theme_stylebox_override("hover", s)
	var s2 := s.duplicate()
	s2.modulate_color = Color(1.15, 1.1, 1.0)
	b.add_theme_stylebox_override("pressed", s2)
	b.add_theme_color_override("font_color", OSCURO)
	b.add_theme_color_override("font_hover_color", OSCURO)
	b.add_theme_color_override("font_pressed_color", OSCURO)
	b.add_theme_color_override("font_outline_color", Color(1, 0.8, 0.5, 0.6))
	return b
