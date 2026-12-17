extends Control
## 0.20: diálogo en viñeta de cómic (como MagicCraft 2.1.4).
## - Retrato del NPC abajo; la viñeta (blanca, borde negro, rabito hacia el retrato) crece hacia arriba con el
##   texto y nunca se sale de la pantalla: si no cabe, la letra se hace más pequeña.
## - El texto aparece letra a letra; tocar lo completa o pasa a la siguiente línea. «Saltar» lo cierra.
## - Sirve en el menú, en la Torre y en la partida (pausa la partida mientras está abierto).
## Uso: Dialogo.abrir(padre, [[npc, texto], ...], al_terminar, {"titulo": "", "fondo": "res://..."})

const Estilo := preload("res://scripts/ui/estilo.gd")
const Historia := preload("res://scripts/core/historia.gd")

var lineas: Array = []
var al_terminar: Callable
var i := 0
var _vis := 0.0
var _retrato: TextureRect
var _vineta: PanelContainer
var _texto: RichTextLabel
var _nombre: Label
var _pista: Label
var _saltar: Button
var _fondo: TextureRect
var _titulo: Label
var _partida = null
var _pausaba := false
var _sombra := Color(0, 0, 0, 0.35)
var _cola: Control
var _original := true   # 0.20.1: marco del original (negro con su adorno) o viñeta de cómic blanca
var _tex_cola: Texture2D
var _abajo := 0.0
const VEL := 45.0   # letras por segundo
const MARGEN := 16.0

static func abrir(padre: Node, ls: Array, fin: Callable = Callable(), op: Dictionary = {}) -> Control:
	var d = load("res://scripts/ui/dialogo.gd").new()
	d.lineas = ls
	d.al_terminar = fin
	d.set_meta("op", op)
	padre.add_child(d)
	return d

func _ready() -> void:
	theme = Estilo.tema()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var op: Dictionary = get_meta("op", {})
	_sombra = Color(0, 0, 0, 0.92 if op.has("fondo") else 0.35)   # se pinta en _draw, bajo el rabito
	if op.has("fondo") and ResourceLoader.exists(str(op.fondo)):   # cinemática: imagen de fondo
		_fondo = TextureRect.new()
		_fondo.texture = load(str(op.fondo))
		_fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_fondo.modulate = Color(1, 1, 1, 0.55)
		_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_fondo)
	if str(op.get("titulo", "")) != "":
		_titulo = Estilo.titulo(str(op.titulo), 34)
		_titulo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		_titulo.offset_top = 24
		_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(_titulo)
	_retrato = TextureRect.new()
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_retrato)
	_cola = Control.new()   # rabito de la viñeta: encima del retrato, debajo de la viñeta
	_cola.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cola.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cola.draw.connect(_dibujar_cola)
	add_child(_cola)
	_vineta = PanelContainer.new()
	_original = str(Opciones.v.get("estilo_vineta", "original")) == "original"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.99, 0.97, 0.92)
	sb.border_color = Color(0.05, 0.04, 0.04)
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(22)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	_vineta.add_theme_stylebox_override("panel", sb)
	_vineta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vineta)
	_vineta.resized.connect(_ajustar)
	_texto = RichTextLabel.new()
	_texto.bbcode_enabled = true
	_texto.fit_content = true
	_texto.scroll_active = false
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.add_theme_color_override("default_color", Estilo.TEXTO if _original else Color(0.08, 0.06, 0.06))
	_texto.add_theme_font_override("normal_font", Estilo.fuente())
	_texto.add_theme_font_override("bold_font", Estilo.fuente(true))
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vineta.add_child(_texto)
	_nombre = Label.new()
	_nombre.add_theme_font_size_override("font_size", 26)
	_nombre.add_theme_color_override("font_color", Estilo.ORO)
	_nombre.add_theme_color_override("font_outline_color", Color.BLACK)
	_nombre.add_theme_constant_override("outline_size", 8)
	_nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_nombre)
	_pista = Label.new()
	_pista.text = "Toca para seguir ▸"
	_pista.add_theme_font_size_override("font_size", 18)
	_pista.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	_pista.add_theme_color_override("font_outline_color", Color.BLACK)
	_pista.add_theme_constant_override("outline_size", 6)
	_pista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pista)
	_saltar = Button.new()
	_saltar.text = "Saltar"
	_saltar.add_theme_font_size_override("font_size", 22)
	_saltar.custom_minimum_size = Vector2(120, 52)
	_saltar.pressed.connect(terminar)
	add_child(_saltar)
	# en la partida: pausa mientras se habla
	var n: Node = get_parent()
	while n != null:
		if n.has_method("minuto") and "en_pausa" in n:
			_partida = n
			break
		n = n.get_parent()
	if _partida:
		_pausaba = _partida.en_pausa
		_partida.en_pausa = true
	Sonido.efecto("clic", -8)
	_mostrar()

func _hablante() -> String:
	return str(lineas[i][0]) if i < lineas.size() else ""

func _mostrar() -> void:
	if i >= lineas.size():
		terminar()
		return
	var quien := _hablante()
	var n: Dictionary = Historia.npc(quien)
	if _original:   # 0.20.1: marco del NPC (Hilda, Criptomante, Bardo, mago en ámbar)
		var cu := str(n.get("marco_cuerpo", "res://assets/historia/dialogue-hilda-cuerpo.png"))
		if ResourceLoader.exists(cu):
			var mm: Dictionary = Historia.D().get("marco_margen", {})
			var st := StyleBoxTexture.new()
			st.texture = load(cu)
			st.texture_margin_left = float(mm.get("izq", 60))
			st.texture_margin_right = float(mm.get("der", 60))
			st.texture_margin_top = float(mm.get("arr", 42))
			st.texture_margin_bottom = float(mm.get("aba", 40))
			st.content_margin_left = 34
			st.content_margin_right = 34
			st.content_margin_top = 26
			st.content_margin_bottom = 26
			_vineta.add_theme_stylebox_override("panel", st)
		var co := str(n.get("marco_cola", ""))
		_tex_cola = load(co) if co != "" and ResourceLoader.exists(co) else null
	_voz(str(n.get("voz", "generica")))
	var ruta := str(n.get("retrato", ""))
	_retrato.texture = load(ruta) if ruta != "" and ResourceLoader.exists(ruta) else null
	_nombre.text = str(n.get("nombre", quien)).split(",")[0] if quien != "" else ""
	_texto.text = str(lineas[i][1])
	_vis = 0.0
	_texto.visible_characters = 0
	_colocar()

## Coloca retrato, viñeta y botones: la viñeta crece hacia arriba desde encima del retrato y no se sale
func _colocar() -> void:
	var vp := get_viewport_rect().size
	var horizontal := vp.x > vp.y
	var tr := clampf(minf(vp.x, vp.y) * (0.34 if horizontal else 0.3), 120.0, 260.0)
	_retrato.size = Vector2(tr, tr)
	_retrato.position = Vector2(MARGEN, vp.y - tr - MARGEN - 30)
	var ancho := minf(vp.x - MARGEN * 2, 900.0)
	var x0 := MARGEN
	var abajo: float = _retrato.position.y - 24   # rabito hacia el retrato
	if horizontal:   # en horizontal la viñeta va a la derecha del retrato
		x0 = MARGEN + tr + 30
		ancho = minf(vp.x - x0 - MARGEN, 900.0)
		abajo = vp.y - MARGEN - 40
	var alto_max := abajo - MARGEN - 70 - (60 if _titulo else 0)
	var tam := 30 if horizontal else 32
	_texto.custom_minimum_size = Vector2(ancho - _vineta.get_theme_stylebox("panel").get_minimum_size().x - 2, 0)
	_vineta.custom_minimum_size = Vector2(ancho, 0)
	while tam > 14:
		_texto.add_theme_font_size_override("normal_font_size", tam)
		_texto.add_theme_font_size_override("bold_font_size", tam)
		_vineta.reset_size()
		_texto.reset_size()
		var h := _texto.get_content_height() + 32
		if h <= alto_max:
			break
		tam -= 2
	_vineta.reset_size()
	var alto := minf(_texto.get_content_height() + 32, alto_max)
	_vineta.size = Vector2(ancho, alto)
	_vineta.position = Vector2(x0, abajo - alto)
	_nombre.position = Vector2(x0 + 18, _vineta.position.y - 40)
	_pista.position = Vector2(vp.x - 230, vp.y - 34)
	_saltar.position = Vector2(vp.x - _saltar.custom_minimum_size.x - MARGEN, MARGEN + (60 if _titulo else 0))
	_abajo = abajo
	queue_redraw()
	_ajustar.call_deferred()

## Tras maquetar el texto la viñeta puede medir algo más: se vuelve a apoyar sobre su borde de abajo
func _ajustar() -> void:
	if _vineta == null:
		return
	_vineta.position.y = maxf(MARGEN + (60 if _titulo else 0), _abajo - _vineta.size.y)
	_nombre.position.y = _vineta.position.y - 40
	_cola.queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _sombra)

## 0.20.1: sílaba de voz del NPC (bancos FMOD del original)
func _voz(v: String) -> void:
	if not bool(Opciones.v.get("voces_npc", true)):
		return
	var n := int(Historia.D().get("voces", {}).get(v, 0))
	if n > 0:
		Sonido.efecto("vz_%s_%d" % [v, randi_range(1, n)], -6, 0.0)

func _dibujar_cola() -> void:
	if _vineta == null or _retrato == null:
		return
	if _original and _tex_cola:   # rabito del marco del original, bajo la viñeta, hacia el retrato
		var vr := Rect2(_vineta.position, _vineta.size)
		var boca2 := _retrato.position + Vector2(_retrato.size.x * 0.62, _retrato.size.y * 0.18)
		var ts := Vector2(_tex_cola.get_width(), _tex_cola.get_height()) * 1.7
		var cx2 := clampf(boca2.x, vr.position.x + 50, vr.end.x - 80)
		_cola.draw_texture_rect(_tex_cola, Rect2(Vector2(cx2 - ts.x / 2.0, vr.end.y - 22), ts), false)
		return
	# rabito de la viñeta hacia la boca del retrato
	var v := Rect2(_vineta.position, _vineta.size)
	var boca := _retrato.position + Vector2(_retrato.size.x * 0.62, _retrato.size.y * 0.18)
	var a: Vector2
	var b: Vector2
	if boca.y > v.end.y:   # el retrato está debajo
		var cx := clampf(boca.x, v.position.x + 40, v.end.x - 80)
		a = Vector2(cx, v.end.y - 3)
		b = Vector2(cx + 40, v.end.y - 3)
	else:   # el retrato está a la izquierda
		var cy := clampf(boca.y, v.position.y + 30, v.end.y - 60)
		a = Vector2(v.position.x + 3, cy)
		b = Vector2(v.position.x + 3, cy + 36)
	var pts := PackedVector2Array([a, boca.lerp((a + b) / 2.0, 0.35), b])
	_cola.draw_colored_polygon(pts, Color(0.99, 0.97, 0.92))
	_cola.draw_polyline(PackedVector2Array([a, pts[1], b]), Color(0.05, 0.04, 0.04), 5.0, true)

func _process(dt: float) -> void:
	if _texto == null:
		return
	var total := _texto.get_total_character_count()
	if _vis < total:
		_vis += dt * VEL
		_texto.visible_characters = int(_vis)
	_pista.visible = _vis >= total

func _gui_input(ev: InputEvent) -> void:
	if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
		avanzar()
		accept_event()

func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_accept"):
		avanzar()
		get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("ui_cancel"):
		terminar()
		get_viewport().set_input_as_handled()

func avanzar() -> void:
	var total := _texto.get_total_character_count()
	if _vis < total:
		_vis = total
		_texto.visible_characters = -1
		return
	i += 1
	Sonido.efecto("clic", -12)
	_mostrar()

func terminar() -> void:
	if is_queued_for_deletion():
		return
	if _partida and is_instance_valid(_partida):
		_partida.en_pausa = _pausaba
	queue_free()
	if al_terminar.is_valid():
		al_terminar.call()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _vineta:
		_colocar()
