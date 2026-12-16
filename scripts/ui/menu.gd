extends Control
## Menú principal: Jugar, Opciones (con el actualizador) y récords. Busca actualización al abrir.

const OpcionesUI := preload("res://scripts/ui/opciones_ui.gd")
const InvestigacionUI := preload("res://scripts/ui/investigacion.gd")
const Animado := preload("res://scripts/juego/animado.gd")

var _aviso: Button
var _rec: Label
var _gm: Animado

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fondo := TextureRect.new()
	fondo.texture = Datos.textura("res://assets/suelo/cobblestone-01.png")
	fondo.stretch_mode = TextureRect.STRETCH_TILE
	fondo.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fondo.modulate = Color(1.6, 1.45, 1.4)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var velo := ColorRect.new()
	velo.color = Color(0.05, 0.03, 0.08, 0.45)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	var vp := get_viewport().get_visible_rect().size
	# el Gunmancer original, animado
	var nodo := Node2D.new()
	nodo.position = Vector2(vp.x * 0.75, vp.y * 0.78)
	nodo.scale = Vector2.ONE * 2.2
	add_child(nodo)
	_gm = Animado.new()
	nodo.add_child(_gm)
	_gm.poner("gunmancer", "idle")
	_gm.mirar(false)
	var v := VBoxContainer.new()
	v.position = Vector2(60, 40)
	v.custom_minimum_size = Vector2(minf(560.0, vp.x - 120), 0)
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	var t := Label.new()
	t.text = "Wizards and Guns\nSurvivor"
	t.add_theme_font_override("font", load("res://scripts/ui/estilo.gd").fuente(true))   # 0.7: fuente del original
	t.add_theme_font_size_override("font_size", 66)
	t.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
	t.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.02))
	t.add_theme_constant_override("outline_size", 12)
	v.add_child(t)
	var sub := Label.new()
	sub.text = "El Imperium · 30 minutos · jefes en los minutos 10, 20 y 30"
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_outline_color", Color.BLACK)
	sub.add_theme_constant_override("outline_size", 5)
	v.add_child(sub)
	for b in [["Jugar", _jugar], ["Investigación", _investigacion], ["Opciones", _opciones], ["Salir", func(): get_tree().quit()]]:
		var bt := Button.new()
		bt.text = b[0]
		bt.custom_minimum_size = Vector2(0, 76)
		bt.add_theme_font_size_override("font_size", 32)
		bt.pressed.connect(func():
			Sonido.efecto("clic", -4)
			b[1].call())
		v.add_child(bt)
	var rec := Label.new()
	_rec = rec
	_refrescar_records()
	rec.add_theme_font_size_override("font_size", 18)
	rec.add_theme_color_override("font_outline_color", Color.BLACK)
	rec.add_theme_constant_override("outline_size", 5)
	v.add_child(rec)
	_aviso = Button.new()
	_aviso.visible = false
	_aviso.custom_minimum_size = Vector2(0, 60)
	_aviso.add_theme_font_size_override("font_size", 22)
	_aviso.add_theme_color_override("font_color", Color(1, 0.85, 0.45))
	_aviso.pressed.connect(func(): _opciones(true))
	v.add_child(_aviso)
	var ver := Label.new()
	ver.text = "v%s · fangame sin fines de lucro de Wizard with a Gun (Galvanic / Devolver Digital)" % Actualizador.version_actual
	ver.add_theme_font_size_override("font_size", 15)
	ver.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	ver.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver.offset_left = 20; ver.offset_top = -34; ver.offset_right = 1000
	add_child(ver)
	Sonido.musica("menu")
	Actualizador.confirmar_arranque()
	if Actualizador.aviso_arranque != "":
		_mostrar_aviso(Actualizador.aviso_arranque)
	elif bool(Opciones.v.get("buscar_al_iniciar", true)) and DisplayServer.get_name() != "headless":
		Actualizador.resultado.connect(_al_buscar)
		Actualizador.buscar()

func _process(dt: float) -> void:
	_gm.avanzar(dt)

func _al_buscar(tipo: String) -> void:
	if Actualizador.resultado.is_connected(_al_buscar):
		Actualizador.resultado.disconnect(_al_buscar)
	match tipo:
		"disponible": _mostrar_aviso("¡Versión %s disponible! Toca para actualizar" % Actualizador.manifiesto.get("version", "?"))
		"apk": _mostrar_aviso("Hay una APK nueva (%s). Toca para descargarla" % Actualizador.manifiesto.get("version", "?"))

func _mostrar_aviso(t: String) -> void:
	_aviso.text = t
	_aviso.visible = true

func _jugar() -> void:
	get_tree().change_scene_to_file("res://escenas/partida.tscn")

func _refrescar_records() -> void:
	var p: Dictionary = Datos.progreso
	var mt := int(p.mejor_tiempo)
	_rec.text = "Partidas %d · Victorias %d · Mejor tiempo %02d:%02d · Más bajas %d\nArcana %d · Investigación %d/%d" % [int(p.partidas), int(p.victorias), mt / 60, mt % 60, int(p.mas_bajas),
		int(p.get("arcana", 0)), Datos.recetas_hechas(), Datos.recetas_total()]

func _investigacion() -> void:
	var i := InvestigacionUI.new()
	i.cerrado.connect(_refrescar_records)
	add_child(i)

func _opciones(actualizador: bool = false) -> void:
	var o := OpcionesUI.new()
	if actualizador:
		o.set_meta("abrir_actualizador", true)
	add_child(o)

func _exit_tree() -> void:
	if Actualizador.resultado.is_connected(_al_buscar):
		Actualizador.resultado.disconnect(_al_buscar)
