extends CanvasLayer
## HUD táctil: vida, experiencia, tiempo, tambor de la pistola con las balas cargadas, jefe, pausa y joystick.
## 0.2: cada parte es un bloque que se mueve y escala con el editor de HUD (perfil horizontal y vertical).

const OpcionesUI := preload("res://scripts/ui/opciones_ui.gd")
const EditorHud := preload("res://scripts/ui/editor_hud.gd")
const EditorTambor := preload("res://scripts/ui/editor_tambor.gd")
const Piezas := preload("res://scripts/ui/hud_piezas.gd")      # 0.7: HUD con el arte original
const Estilo := preload("res://scripts/ui/estilo.gd")
const Tienda := preload("res://scripts/ui/tienda.gd")
const AutoMod := preload("res://scripts/juego/auto.gd")   # 1.0.2: botón ADAPT           # 0.6: tienda del Armero

var partida: Node2D
var raiz: Control
var _estado: Control
var _nivel: Control
var _vida_texto: Control
var _reloj: Control
var _crono: Control
var _lb_bajas: Label
var _lb_oro: Label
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
var _esquiva: Control       # 0.11
var _arma: Control
var _auto: Button          # 0.12
var _adapt: Button         # 1.0.2: estilo adaptativo (prender y apagar en plena pelea)
var _adapt_t := 0.0
var _adapt_ult := ""
var _guia: Control         # 1.0.4
var _tambor_t := 0.0       # 1.0.3: HUD dinámico, segundos que el tambor sigue a la vista
var _tambor_firma := ""
var _panel_auto: Control
var _caos: Control         # 0.17

const RADIO_JOY := 90.0
var _joy_base: Control
var _joy_punta: Control
var _joy_dedo := -1
var _joy_origen := Vector2.ZERO

# ---------------------------------------------------------------- bloques editables (editor de HUD)
const ARCHIVO_HUD := "user://hud.json"
const NOMBRES := {"vida": "Vida (corazón)", "nivel": "Nivel y experiencia", "vida_texto": "Vida en texto", "reloj": "Reloj", "cronometro": "Cronómetro",
	"bajas": "Bajas", "oro": "Oro", "pausa": "Pausa", "tambor": "Tambor", "jefe": "Barra de jefe", "pociones": "Pociones", "minimapa": "Minimapa",
	"esquiva": "Esquiva", "arma": "Cambio de arma", "auto": "Botón AUTO", "caos": "Reloj del Caos", "adapt": "Botón ADAPT", "guia": "Guía de misión"}
## Cada bloque: [x, y, escala] (centro en fracción de pantalla) o, 0.10, pegado a otro: {"padre", "off": [px, px], "esc"}.
## Los pegados siguen a su padre (encajan en cualquier pantalla); al arrastrarlos en el editor quedan sueltos.
const PEGADOS := {"nivel": {"padre": "vida", "off": [240, 18]}, "vida_texto": {"padre": "vida", "off": [242, 92]},
	"cronometro": {"padre": "reloj", "off": [110, 10]}, "oro": {"padre": "bajas", "off": [150, 0]}}
const POR_DEFECTO := {
	"horizontal": {"vida": [0.105, 0.11, 1.0], "reloj": [0.5, 0.075, 1.0], "bajas": [0.74, 0.045, 1.0], "pausa": [0.965, 0.06, 1.0], "tambor": [0.9, 0.82, 1.0], "jefe": [0.5, 0.2, 1.0], "pociones": [0.16, 0.9, 1.0], "minimapa": [0.92, 0.33, 0.85], "esquiva": [0.74, 0.86, 1.0], "arma": [0.9, 0.54, 1.0], "auto": [0.955, 0.165, 1.0], "caos": [0.09, 0.26, 1.0], "adapt": [0.86, 0.165, 1.0], "guia": [0.17, 0.5, 1.0], "joystick": "libre"},
	"vertical": {"vida": [0.2, 0.06, 1.0], "reloj": [0.5, 0.17, 1.0], "bajas": [0.62, 0.105, 1.0], "pausa": [0.92, 0.035, 1.0], "tambor": [0.78, 0.88, 1.0], "jefe": [0.5, 0.2, 1.0], "pociones": [0.27, 0.92, 1.0], "minimapa": [0.84, 0.27, 0.85], "esquiva": [0.56, 0.9, 1.0], "arma": [0.92, 0.73, 1.0], "auto": [0.75, 0.035, 1.0], "caos": [0.18, 0.15, 1.0], "adapt": [0.92, 0.155, 1.0], "guia": [0.3, 0.235, 1.0], "joystick": "libre"},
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
		for k in PEGADOS:
			perfiles[o][k] = PEGADOS[k].duplicate(true)
	return perfiles[o]

## 0.10: valores por defecto de un bloque (suelto o pegado)
func defecto(k: String) -> Variant:
	if PEGADOS.has(k):
		return PEGADOS[k].duplicate(true)
	return POR_DEFECTO[orientacion()].get(k, [0.5, 0.5, 1.0]).duplicate()

func pegado(k: String) -> bool:
	return perfil().get(k) is Dictionary

## Escala con la que se dibuja un bloque (los pegados heredan la de su padre)
func escala_de(k: String) -> float:
	var d = perfil().get(k, defecto(k))
	if d is Dictionary:
		return clampf(escala_de(str(d.padre)) * float(d.get("esc", 1.0)), 0.4, 2.5)
	return clampf(float(d[2]), 0.5, 2.0)

func _cargar_perfiles() -> void:
	perfiles = {}
	if FileAccess.file_exists(ARCHIVO_HUD):
		var d = JSON.parse_string(FileAccess.open(ARCHIVO_HUD, FileAccess.READ).get_as_text())
		if d is Dictionary:
			perfiles = d
	for o in POR_DEFECTO:
		if not perfiles.has(o):
			perfiles[o] = POR_DEFECTO[o].duplicate(true)
		var pf: Dictionary = perfiles[o]
		# 0.10: los bloques de la 0.2–0.9 se reparten en piezas (vida/nivel, reloj/cronómetro, bajas/oro)
		if pf.has("estado"):
			var e: Array = pf["estado"]
			pf["vida"] = [float(e[0]) - 77.0 / 1280.0, float(e[1]), float(e[2])]
			pf.erase("estado")
		if pf.has("tiempo"):
			pf["reloj"] = pf["tiempo"]
			pf.erase("tiempo")
		if pf.has("datos"):
			var d: Array = pf["datos"]
			pf["bajas"] = [float(d[0]) - 60.0 / 1280.0, float(d[1]), float(d[2])]
			pf.erase("datos")
		# 1.0.6: la guía de la 1.0.4 tapaba los avisos en horizontal; si sigue donde venía, pasa al sitio nuevo
		if o == "horizontal" and pf.get("guia") is Array and is_equal_approx(float(pf.guia[0]), 0.62) and is_equal_approx(float(pf.guia[1]), 0.2):
			pf.erase("guia")
		for k in POR_DEFECTO[o]:
			if not pf.has(k):
				pf[k] = POR_DEFECTO[o][k]
		for k in PEGADOS:
			if not pf.has(k):
				pf[k] = PEGADOS[k].duplicate(true)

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
	if _aviso:   # 0.10: el aviso cabe en vertical
		var ma := minf(480.0, vp.x / 2.0 - 12.0)
		_aviso.offset_left = -ma; _aviso.offset_right = ma
	var pf := perfil()
	var hechos := {}
	# primero los sueltos, luego los pegados (siguen a su padre ya colocado)
	for vuelta in 3:
		for k in bloques:
			if hechos.has(k):
				continue
			var d = pf.get(k, defecto(k))
			var b: Control = bloques[k]
			var esc := escala_de(k)
			b.scale = Vector2(esc, esc)
			if d is Dictionary:
				var padre := str(d.padre)
				if not hechos.has(padre):
					continue
				var pb: Control = bloques[padre]
				b.position = pb.position + Vector2(float(d.off[0]), float(d.off[1])) * pb.scale.x
			else:
				var t := tam_bloque(k) * esc
				var pos := Vector2(float(d[0]) * vp.x, float(d[1]) * vp.y) - t / 2.0
				pos.x = clampf(pos.x, 4.0, maxf(4.0, vp.x - t.x - 4.0))
				pos.y = clampf(pos.y, 4.0, maxf(4.0, vp.y - t.y - 4.0))
				b.position = pos
			hechos[k] = true

## 0.10: suelta un bloque pegado dejándolo donde está (para moverlo a mano)
func soltar(k: String) -> void:
	var pf := perfil()
	if not (pf.get(k) is Dictionary):
		return
	var vp := get_viewport().get_visible_rect().size
	var b: Control = bloques[k]
	var c := b.position + tam_bloque(k) * b.scale / 2.0
	pf[k] = [c.x / vp.x, c.y / vp.y, escala_de(k)]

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
	# vida y nivel: figura encapuchada y corazón del original (0.10: en piezas)
	_estado = Piezas.Estado.new("vida")
	_estado.hud = self
	_bloque("vida").add_child(_estado)
	_nivel = Piezas.Estado.new("nivel")
	_nivel.hud = self
	_bloque("nivel").add_child(_nivel)
	_vida_texto = Piezas.Estado.new("vida_texto")
	_vida_texto.hud = self
	_bloque("vida_texto").add_child(_vida_texto)
	_lb_fps = _texto(14)
	_lb_fps.position = Vector2(0, 152)
	bloques["vida"].add_child(_lb_fps)
	# tiempo: el reloj del Caos del original y, aparte, los números
	_reloj = Piezas.Reloj.new()
	_reloj.hud = self
	_bloque("reloj").add_child(_reloj)
	_crono = Piezas.Cronometro.new()
	_crono.hud = self
	_bloque("cronometro").add_child(_crono)
	# bajas y oro
	_lb_bajas = _texto(26)
	_lb_bajas.custom_minimum_size = Vector2(140, 34)
	_bloque("bajas").add_child(_lb_bajas)
	_lb_oro = _texto(26)
	_lb_oro.custom_minimum_size = Vector2(130, 34)
	_bloque("oro").add_child(_lb_oro)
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
	# 0.11: esquiva (tocar) y carrera (mantener), y cambio rápido de arma
	_esquiva = Piezas.Esquiva.new()
	_esquiva.hud = self
	_bloque("esquiva").add_child(_esquiva)
	_arma = Piezas.CambioArma.new()
	_arma.hud = self
	_bloque("arma").add_child(_arma)
	# 0.17: reloj del Caos
	_caos = Piezas.RelojCaos.new()
	_caos.hud = self
	_bloque("caos").add_child(_caos)
	# 0.12: botón flotante AUTO (mejoras y pociones automáticas)
	_auto = Button.new()
	_auto.add_theme_font_override("font", Estilo.fuente(true))
	_auto.add_theme_font_size_override("font_size", 24)
	_auto.custom_minimum_size = Vector2(110, 58)
	_auto.size = Vector2(110, 58)
	_auto.focus_mode = Control.FOCUS_NONE
	_auto.pressed.connect(abrir_auto)
	_bloque("auto").add_child(_auto)
	# 1.0.2: botón ADAPT (estilo adaptativo de las mejoras automáticas)
	_adapt = Button.new()
	_adapt.add_theme_font_override("font", Estilo.fuente(true))
	_adapt.add_theme_font_size_override("font_size", 22)
	_adapt.custom_minimum_size = Vector2(120, 58)
	_adapt.size = Vector2(120, 58)
	_adapt.focus_mode = Control.FOCUS_NONE
	_adapt.pressed.connect(alternar_adaptativo)
	_bloque("adapt").add_child(_adapt)
	_guia = Piezas.GuiaPanel.new()   # 1.0.4: panel de la guía de misión y materiales
	_guia.hud = self
	_bloque("guia").add_child(_guia)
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

var _hud_t := 0.0
func _process(dt: float) -> void:
	if partida == null:
		return
	var j = partida.jugador
	_lb_bajas.text = "Bajas %d" % partida.bajas
	_lb_oro.text = "Oro %d" % partida.oro
	_lb_fps.text = ("%d FPS · %d enemigos · %d balas" % [Engine.get_frames_per_second(), partida.enemigos.size(), partida.balas.size()]) if bool(Opciones.v.get("mostrar_fps", false)) else ""
	if not (_jefe and is_instance_valid(_jefe) and _jefe.vivo) and _jefe_box.visible and editor == null:
		_jefe_box.visible = false
	# 1.0.11: las piezas de texto y barras se redibujan 20 veces por segundo (antes cada cuadro: unos 3 ms por cuadro
	# solo en volver a dibujar el HUD); el tambor, la esquiva y el arma siguen cada cuadro por sus animaciones
	_hud_t -= dt
	var lento := _hud_t <= 0.0 or editor != null
	if lento:
		_hud_t = 1.0 / 20.0
		_estado.queue_redraw()
		_nivel.queue_redraw()
		_vida_texto.queue_redraw()
		_reloj.queue_redraw()
		_crono.queue_redraw()
		_cinturon.queue_redraw()
		_senales.queue_redraw()
		if _jefe_box.visible:
			_jefe_box.queue_redraw()
	_aviso_t -= dt
	_aviso.modulate.a = clampf(_aviso_t, 0.0, 1.0)
	_rojo.color.a = maxf(0.0, _rojo.color.a - dt * 1.5)
	_vineta.modulate.a = (0.55 + 0.25 * sin(partida.tiempo * 6.0)) if (j.vida < j.vida_max * 0.25 and j.vivo) else maxf(0.0, _vineta.modulate.a - dt * 2.0)
	_tambor.queue_redraw()
	_tambor_dinamico(dt)
	_guia.visible = (partida.guia != null and partida.guia.activa()) or editor != null
	if lento:
		_guia.queue_redraw()
		_caos.queue_redraw()
	_esquiva.queue_redraw()
	_arma.queue_redraw()
	_auto.visible = bool(Opciones.v.get("boton_auto", true)) or editor != null
	_auto.text = "AUTO ✓" if bool(Opciones.v.get("auto_mejoras", false)) else "AUTO"
	_adapt.visible = _auto.visible
	var on_adapt := AutoMod.adaptativo() and AutoMod.mejoras_activas()
	_adapt.text = "ADAPT ✓" if on_adapt else "ADAPT"
	_adapt_t -= dt
	if on_adapt and _adapt_t <= 0.0 and not partida.en_pausa:
		_adapt_t = 0.5
		var e: String = AutoMod.estilo_actual(partida)
		if _adapt_ult != "" and e != _adapt_ult:
			aviso("Adaptativo: " + str(AutoMod.NOMBRE_ESTILO[e]).split(" (")[0])
		_adapt_ult = e
	elif not on_adapt:
		_adapt_ult = ""
	_dibujar_apuntar()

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
## 0.11: con el segundo joystick (Opciones > Mod Plus) la mitad izquierda mueve y la derecha apunta y dispara;
## al soltarlo, las armas vuelven a apuntar solas.
var _apu_dedo := -1
var _apu_origen := Vector2.ZERO
var _apu_base: Control
var _apu_punta: Control

func dos_sticks() -> bool:
	return bool(Opciones.v.get("joystick_apuntar", false))

func _input(ev: InputEvent) -> void:
	if partida == null or partida.en_pausa or partida.terminada or editor != null:
		if _joy_dedo != -1:
			_soltar_joy()
		if _apu_dedo != -1:
			_soltar_apu()
		if _esquiva:
			_esquiva.soltar()
		return
	if ev is InputEventScreenTouch:
		if ev.pressed and _joy_dedo == -1 and _en_zona(ev.position) and not (dos_sticks() and _zona_apuntar(ev.position)):
			_joy_dedo = ev.index
			_joy_origen = ev.position
			_joy_base.visible = true
			_joy_punta.visible = true
			_joy_base.position = _joy_origen - _joy_base.size / 2
			_mover_joy(ev.position)
		elif ev.pressed and _apu_dedo == -1 and dos_sticks() and _en_zona(ev.position) and _zona_apuntar(ev.position):
			_apu_dedo = ev.index
			_apu_origen = ev.position
			_mover_apu(ev.position)
		elif not ev.pressed and ev.index == _joy_dedo:
			_soltar_joy()
		elif not ev.pressed and ev.index == _apu_dedo:
			_soltar_apu()
	elif ev is InputEventScreenDrag and ev.index == _joy_dedo:
		_mover_joy(ev.position)
	elif ev is InputEventScreenDrag and ev.index == _apu_dedo:
		_mover_apu(ev.position)

func _zona_apuntar(p: Vector2) -> bool:
	return p.x > get_viewport().get_visible_rect().size.x * 0.5

func _en_zona(p: Vector2) -> bool:
	for k in ["pausa", "tambor", "pociones", "esquiva", "arma", "auto", "adapt", "guia"]:
		var b: Control = bloques[k]
		if k == "guia" and not _guia.visible:
			continue
		if bool(Opciones.v.get("hud_dinamico", false)) and editor == null and ((k == "tambor" and _tambor.modulate.a < 0.3) or (k == "arma")):
			continue   # 1.0.3: lo oculto no tapa el joystick
		if Rect2(b.position, tam_bloque(k) * b.scale).grow(10).has_point(p):
			return false
	var vp := get_viewport().get_visible_rect().size
	if dos_sticks():
		return true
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

func _mover_apu(p: Vector2) -> void:
	var d := p - _apu_origen
	if d.length() > RADIO_JOY:
		_apu_origen += d - d.normalized() * RADIO_JOY
		d = p - _apu_origen
	partida.apuntado_tactil = d / RADIO_JOY

func _soltar_apu() -> void:
	_apu_dedo = -1
	if partida:
		partida.apuntado_tactil = Vector2.ZERO

func _dibujar_apuntar() -> void:
	if _apu_base == null:
		_apu_base = _circulo(RADIO_JOY * 2, Color(1, 0.4, 0.2, 0.12))
		_apu_punta = _circulo(64, Color(1, 0.45, 0.25, 0.55))
		raiz.add_child(_apu_base)
		raiz.add_child(_apu_punta)
	var activo := _apu_dedo != -1
	_apu_base.visible = activo
	_apu_punta.visible = activo
	if activo:
		_apu_base.position = _apu_origen - _apu_base.size / 2
		_apu_punta.position = _apu_origen + partida.apuntado_tactil * RADIO_JOY - _apu_punta.size / 2

func _unhandled_input(ev: InputEvent) -> void:
	if (ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("pausa")) and partida and not partida.terminada and editor == null:
		if _panel_auto:
			cerrar_auto()
		elif _pausa_menu:
			cerrar_pausa()
		elif not partida.en_pausa:
			abrir_pausa()

func _notification(what: int) -> void:
	# al salir de la app (Android) se pausa sola
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and partida and not partida.terminada and not partida.en_pausa:
		abrir_pausa()

# ---------------------------------------------------------------- 0.17: «¡El Caos ha despertado!» (Spine chaos-has-awoken)
func caos_despierta() -> void:
	var f := FileAccess.open("res://assets/caos/despierta/meta.json", FileAccess.READ)
	if f == null:
		return
	var m: Dictionary = JSON.parse_string(f.get_as_text()).anims.idle
	var s := Sprite2D.new()
	s.texture = Datos.textura("res://assets/caos/despierta/idle.png")
	s.hframes = int(m.cols)
	s.vframes = int(ceil(float(m.frames) / float(m.cols)))
	s.position = get_viewport().get_visible_rect().size * Vector2(0.5, 0.42)
	s.scale = Vector2.ONE * 0.8
	raiz.add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "frame", int(m.frames) - 1, float(m.frames) / float(m.get("fps", 12)) * 2.0)
	tw.tween_property(s, "modulate:a", 0.0, 0.6)
	tw.tween_callback(s.queue_free)

# ---------------------------------------------------------------- 0.12: panel AUTO
## 1.0.3: con el HUD dinámico el tambor solo se ve al recargar, al cambiar de arma o al cargar balas, y luego se desvanece
func _tambor_dinamico(dt: float) -> void:
	var j = partida.jugador
	if not bool(Opciones.v.get("hud_dinamico", false)) or editor != null or j == null or j.armas.is_empty():
		_tambor.modulate.a = 1.0
		_tambor.mouse_filter = Control.MOUSE_FILTER_STOP
		return
	var a = j.armas[0]
	var firma := "%d|%d|%d" % [a.get_instance_id(), a.cargadas(), j.armas.size()]
	if firma != _tambor_firma or a.recargando > 0:
		_tambor_t = 2.0
	_tambor_firma = firma
	_tambor_t -= dt
	var meta := 1.0 if _tambor_t > 0.0 else 0.0
	_tambor.modulate.a = move_toward(_tambor.modulate.a, meta, dt * 2.5)
	_tambor.mouse_filter = Control.MOUSE_FILTER_STOP if _tambor.modulate.a > 0.3 else Control.MOUSE_FILTER_IGNORE

## 1.0.2: ADAPT prende o apaga el estilo adaptativo (al prenderlo, también las mejoras automáticas)
func alternar_adaptativo() -> void:
	if editor or partida.terminada:
		return
	var on := not (AutoMod.adaptativo() and AutoMod.mejoras_activas())
	Opciones.poner("auto_adaptativo", on)
	if on:
		Opciones.poner("auto_mejoras", true)
	Sonido.efecto("menu_abrir" if on else "menu_cerrar", -6)
	aviso("Adaptativo " + ("activado: elige según la situación" if on else "desactivado: estilo %s" % str(AutoMod.NOMBRE_ESTILO[AutoMod.estilo()]).split(" (")[0]))

func abrir_auto() -> void:
	if _panel_auto or partida.en_pausa or partida.terminada or editor:
		return
	partida.en_pausa = true
	_soltar_joy()
	_soltar_apu()
	_esquiva.soltar()
	_panel_auto = Control.new()
	_panel_auto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel_auto.mouse_filter = Control.MOUSE_FILTER_STOP
	raiz.add_child(_panel_auto)
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.04, 0.72)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel_auto.add_child(f)
	var vp := get_viewport().get_visible_rect().size
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Estilo.ventana())
	panel.custom_minimum_size = Vector2(minf(vp.x - 30, 640.0), 0)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel_auto.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	v.add_child(Estilo.titulo("Automático", 36))
	var chk := CheckButton.new()
	chk.text = "Elegir las mejoras solo"
	chk.add_theme_font_size_override("font_size", 22)
	chk.button_pressed = bool(Opciones.v.get("auto_mejoras", false))
	chk.toggled.connect(func(x): Opciones.poner("auto_mejoras", x))
	v.add_child(chk)
	# 1.0.2: estilo adaptativo y tienda sola
	for par2 in [["Estilo adaptativo (ADAPT)", "auto_adaptativo"], ["Tienda sola (Armero)", "auto_tienda"]]:
		var c2 := CheckButton.new()
		c2.text = par2[0]
		c2.add_theme_font_size_override("font_size", 22)
		c2.button_pressed = bool(Opciones.v.get(par2[1], false))
		var k2: String = par2[1]
		c2.toggled.connect(func(x): Opciones.poner(k2, x))
		v.add_child(c2)
	var Auto = load("res://scripts/juego/auto.gd")
	for par in [["Estilo", "auto_estilo", Auto.ESTILOS, Auto.ESTILOS.map(func(e): return str(Auto.NOMBRE_ESTILO[e]).split(" (")[0])],
			["Pociones", "auto_pociones", ["inteligente", "emergencias", "no"], ["Inteligente", "Solo emergencias", "No"]],
			["Curarse bajo", "auto_umbral", ["0.25", "0.4", "0.55", "0.7"], ["25 %", "40 %", "55 %", "70 %"]]]:
		var fila := HBoxContainer.new()
		var lb := Label.new()
		lb.text = par[0]
		lb.custom_minimum_size = Vector2(170, 0)
		lb.add_theme_font_size_override("font_size", 22)
		fila.add_child(lb)
		var o := OptionButton.new()
		o.add_theme_font_size_override("font_size", 20)
		o.custom_minimum_size = Vector2(0, 52)
		o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for e in par[3]:
			o.add_item(e)
		var clave: String = par[1]
		var vals: Array = par[2]
		o.selected = maxi(0, vals.find(str(Opciones.v.get(clave, vals[0]))))
		o.item_selected.connect(func(i): Opciones.poner(clave, vals[i]))
		fila.add_child(o)
		v.add_child(fila)
	var nota := Label.new()
	nota.text = "La mejora automática se marca un momento antes de aplicarse: si tocas otra, manda la tuya. Puedes beber tú cuando quieras."
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota.add_theme_font_size_override("font_size", 17)
	v.add_child(nota)
	var cerrar := Button.new()
	cerrar.text = "Seguir"
	cerrar.custom_minimum_size = Vector2(0, 60)
	cerrar.pressed.connect(cerrar_auto)
	v.add_child(cerrar)
	preload("res://scripts/core/mando.gd").enfocar(_panel_auto)

func cerrar_auto() -> void:
	if _panel_auto:
		_panel_auto.queue_free()
		_panel_auto = null
		partida.en_pausa = false

# ---------------------------------------------------------------- pausa
func abrir_pausa() -> void:
	if partida.en_pausa or partida.terminada or _pausa_menu:
		return
	partida.en_pausa = true
	_soltar_joy()
	_soltar_apu()
	_esquiva.soltar()
	Sonido.efecto("menu_abrir", -6)
	_pausa_menu = Control.new()
	(func(): preload("res://scripts/core/mando.gd").enfocar(_pausa_menu)).call_deferred()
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
	preload("res://scripts/ui/arrastre.gd").activar(sc)   # 0.10: arrastrar la lista aunque el dedo empiece en un botón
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
	for b in [["Continuar", cerrar_pausa], ["Tambor y mochila", abrir_editor_tambor], ["Opciones", _opciones], ["Editar HUD", abrir_editor], ["Guardar y salir", func(): partida.guardar_y_salir()], ["Abandonar la partida", null]]:
		var bt := Button.new()
		bt.text = b[0]
		if b[1] == null:   # 0.13: abandonar pide confirmación y borra la partida guardada
			bt.pressed.connect(func():
				if bt.text != "¿Seguro? Se pierde esta partida":
					bt.text = "¿Seguro? Se pierde esta partida"
				else:
					preload("res://scripts/core/guardado.gd").borrar_partida()
					partida.salir_al_menu())
			bt.custom_minimum_size = Vector2(0, 66)
			bt.add_theme_font_size_override("font_size", 28)
			v.add_child(bt)
			continue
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
	_soltar_apu()
	_esquiva.soltar()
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
		if is_instance_valid(_pausa_menu):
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
		if is_instance_valid(_pausa_menu):
			_pausa_menu.visible = true)
	raiz.add_child(editor)
