extends Control
## 0.14 / 0.15: la Torre. Campamento entre partidas con las estaciones del original (sprites del cliente):
## Mesa de carga, Mortero, Máquina de coser, Caldero, Investigación, Baúl y Escáner (0.14),
## y Planos (construir salas), Tienda de la Torre, Logros y 8 huecos de decoración (0.15).

signal cerrado
signal jugar
const Estilo := preload("res://scripts/ui/estilo.gd")
const T := preload("res://scripts/core/torre.gd")
const H := preload("res://scripts/core/historia.gd")   # 0.20
const Dialogo := preload("res://scripts/ui/dialogo.gd")
const ESTACIONES_I := ["carga", "mortero", "costura", "caldero", "investigacion", "baul", "bestiario", "tablon", "mecana", "biblioteca", "grimorio"]
const Lib := preload("res://scripts/core/libros.gd")   # 0.22
const Gri := preload("res://scripts/core/grimorio.gd")   # 0.22.1
const Lector := preload("res://scripts/ui/lector.gd")
const Proc := preload("res://scripts/core/procesado.gd")   # 0.23.1
const R := preload("res://scripts/core/recompensas.gd")   # 0.16
const ESTACIONES_II := ["construir", "armeria", "tienda", "logros"]

var _cuerpo: VBoxContainer
var _recursos: HFlowContainer
var _arcana: Label
var _ventana: Control = null
var _vertical := false

func _ready() -> void:
	theme = Estilo.tema()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	T.t()
	Sonido.musica_torre()   # 1.0: la Balada de Hilda
	var vp := get_viewport().get_visible_rect().size
	_vertical = vp.y > vp.x
	# suelo de tablones de la Torre (ground-texture-floorboards del original)
	var suelo := TextureRect.new()
	suelo.texture = Datos.textura(str(T.D().get("suelo", "")))
	suelo.stretch_mode = TextureRect.STRETCH_TILE
	suelo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	suelo.modulate = Color(0.55, 0.45, 0.42)
	add_child(suelo)
	var sombra := ColorRect.new()
	sombra.color = Color(0.03, 0.02, 0.05, 0.45)
	sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sombra)
	var raiz := VBoxContainer.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.offset_left = 14; raiz.offset_right = -14; raiz.offset_top = 10; raiz.offset_bottom = -10
	raiz.add_theme_constant_override("separation", 6)
	add_child(raiz)
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 14)
	raiz.add_child(cab)
	var ic := TextureRect.new()
	ic.texture = Datos.textura(str(T.D().get("icono_torre", "")))
	ic.custom_minimum_size = Vector2(48, 48)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cab.add_child(ic)
	cab.add_child(Estilo.titulo("La Torre", 36))
	_arcana = Label.new()
	_arcana.add_theme_font_size_override("font_size", 24)
	_arcana.add_theme_color_override("font_color", Color(0.78, 0.62, 1.0))
	_arcana.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(_arcana)
	var x := Button.new()
	x.text = "Volver"
	x.custom_minimum_size = Vector2(120, 54)
	x.pressed.connect(_cerrar)
	cab.add_child(x)
	_recursos = HFlowContainer.new()
	_recursos.add_theme_constant_override("h_separation", 10)
	raiz.add_child(_recursos)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preload("res://scripts/ui/arrastre.gd").activar(sc)
	raiz.add_child(sc)
	_cuerpo = VBoxContainer.new()
	_cuerpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cuerpo.add_theme_constant_override("separation", 10)
	sc.add_child(_cuerpo)
	var abajo := HBoxContainer.new()
	abajo.add_theme_constant_override("separation", 10)
	raiz.add_child(abajo)
	var j := Button.new()
	j.text = "¡A jugar!"
	j.custom_minimum_size = Vector2(0, 62)
	j.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	j.add_theme_font_size_override("font_size", 28)
	Estilo.boton_principal(j)
	j.pressed.connect(func():
		Sonido.efecto("clic", -4)
		jugar.emit()
		_cerrar())
	abajo.add_child(j)
	_pintar()
	var nuevos: Array = T.revisar_logros()
	if not nuevos.is_empty():
		_aviso("¡Logros! " + ", ".join(nuevos))
	preload("res://scripts/core/mando.gd").enfocar(self)

func _cerrar() -> void:
	T.guardar()
	Sonido.musica_titulo()
	cerrado.emit()
	queue_free()

func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel"):
		if _ventana:
			_cerrar_ventana()
		else:
			_cerrar()
		get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- vista principal
func _pintar() -> void:
	_arcana.text = "Arcana %d" % T.cantidad("arcana")
	for h in _recursos.get_children():
		h.queue_free()
	for rid in T.D().recursos:
		var n := T.cantidad(rid)
		var f := HBoxContainer.new()
		f.add_theme_constant_override("separation", 3)
		var ir := TextureRect.new()
		ir.texture = T.icono_recurso(rid)
		ir.custom_minimum_size = Vector2(30, 30)
		ir.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ir.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ir.modulate = Color.WHITE if n > 0 else Color(1, 1, 1, 0.35)
		f.add_child(ir)
		var l := Label.new()
		l.text = str(n)
		l.add_theme_font_size_override("font_size", 20)
		l.tooltip_text = T.nombre_recurso(rid)
		f.add_child(l)
		_recursos.add_child(f)
	for h in _cuerpo.get_children():
		h.queue_free()
	# 0.20: los habitantes de la Torre (NPC del original) y la historia
	var hab: Array = []
	for id in H.vecinos():
		var sub := "Hablar"
		if id == "voidskimmer":
			sub = "Piezas %d/%d" % [H.piezas(), H.D().voidskimmer.piezas.size()]
		elif H.D().npcs[id].get("donde", "") == "jinete":
			sub = "Encantada" if id in ["isa", "kolanna", "talia"] else "Encantado"
		elif H.tiene_nuevo(id):
			sub = "¡Tiene algo que contarte!"
		hab.append(_tarjeta(str(H.D().npcs[id].retrato), H.nombre(id).split(",")[0], sub, func(): _hablar(id), 0.9))
	hab.append(_tarjeta("res://assets/historia/pieza-book.png", "Historia", "Misiones %d/%d · %s" % [H.misiones_hechas(), H.misiones().size(), str(H.D().etapas[H.etapa()])], func(): _ver_historia(), 0.9))
	_cuerpo.add_child(_seccion("Habitantes de la Torre"))
	_cuerpo.add_child(_rejilla(hab))
	_cuerpo.add_child(_seccion("Estaciones"))
	_cuerpo.add_child(_rejilla(ESTACIONES_I.map(func(k): return _tarjeta_estacion(k))))
	# 0.23.1: procesado (Horno, Horno de hechicero, Compostador y Evaporador)
	var proc: Array = []
	for k in Proc.estaciones():
		var ed: Dictionary = Proc.estaciones()[k]
		proc.append(_tarjeta(str(ed.sprite), str(ed.nombre), "Procesar" if Proc.abierta(k) else "Cerrada", func(): _ver_procesado(k), 0.9))
	_cuerpo.add_child(_seccion("Procesado"))
	_cuerpo.add_child(_rejilla(proc))
	_cuerpo.add_child(_seccion("La Torre"))
	_cuerpo.add_child(_rejilla(ESTACIONES_II.map(func(k): return _tarjeta_estacion(k))))
	# salas construidas
	var hechas: Array = []
	for id in T.D().edificios:
		if T.nivel_edificio(id) > 0:
			var e: Dictionary = T.D().edificios[id]
			hechas.append(_tarjeta(str(e.sprite), str(e.nombre), "Nivel %d/%d" % [T.nivel_edificio(id), int(e.max)], func(): abrir("construir")))
	if not hechas.is_empty():
		_cuerpo.add_child(_seccion("Salas construidas"))
		_cuerpo.add_child(_rejilla(hechas))
	# decoración
	_cuerpo.add_child(_seccion("Decoración (%d/%d) · +%.1f %% de experiencia y oro" % [T.deco_puestas(), T.t().deco.huecos.size(), T.deco_puestas() * float(T.D().get("deco_bono", 0.005)) * 100.0]))
	var huecos: Array = []
	for i in T.t().deco.huecos.size():
		var did := str(T.t().deco.huecos[i])
		var info := T.deco_info(did)
		huecos.append(_tarjeta(str(info.get("sprite", "")), str(info.get("nombre", "Hueco libre")), "Tocar para cambiar", func(): _elegir_deco(i), 0.8))
	_cuerpo.add_child(_rejilla(huecos))

## 0.20: hablar con un habitante: su siguiente conversación en viñeta de cómic
func _hablar(id: String) -> void:
	var ls: Array = []
	var g := ""
	match id:
		"voidskimmer":
			ls = [["hilda", str(H.D().voidskimmer.get("texto", ""))]]
			var faltan: Array = []
			for r in H.D().voidskimmer.piezas:
				var pz: Array = H.D().voidskimmer.piezas[r]
				if not bool(H.t().piezas.get(r, false)):
					faltan.append("%s (%s)" % [str(pz[1]), str(Datos.regiones.get(r, {}).get("nombre", r))])
			ls.append(["hilda", "Faltan: " + ", ".join(faltan) + ". Las guardan los jefes de evento del Caos de cada región." if not faltan.is_empty() else "¡El Batel del Vacío está reparado!"])
		"isa", "orion", "kolanna", "talia":
			g = H.siguiente_jinete(id)
			ls = H.lineas(g)
		"tablon":
			var reg := str(Datos.progreso.get("region", "imperium"))
			g = {"imperium": "BountyDispenserImperium", "fell": "BountyDispenserFell", "wastes": "BountyDispenserWastes", "barrenSea": "BountyDispenserBarrenSea"}.get(reg, "BountyDispenserNoBounties")
			ls = H.lineas(g)
		_:
			var cv: Dictionary = H.conversar(id)   # 0.20.1: historia, encargos y saludos
			ls = cv.lineas
			if str(cv.aviso) != "":
				_aviso(str(cv.aviso))
			if id == "hilda" and H.etapa() >= 5 and H.vista("Hilda-8-inicio") and H.encargo_de("hilda").is_empty() and ls.size() <= 2:
				var l8: Array = H.lineas("Hilda-8")   # el Jinete que falta por convencer
				if not l8.is_empty():
					ls = l8
	if ls.is_empty():
		ls = [[id, "..."]]
	Dialogo.abrir(self, ls, func():
		H.marcar(g)
		for m in H.revisar_misiones():
			_aviso(m)
		_pintar())

## 0.22: la Biblioteca: los libros encontrados por escuela, con su bono al completarla
func _ver_biblioteca(lista: VBoxContainer) -> void:
	_texto(lista, "Encontrados %d de %d · leídos %d. Los atriles salen en el mapa (dos por partida) y los carteles de «Se busca», al vencer o encantar a un Jinete." % [Lib.cuantos_encontrados(), Lib.total(), Lib.cuantos_leidos()])
	for e in Lib.D().escuelas:
		var ed: Dictionary = Lib.D().escuelas[e]
		var ls: Array = Lib.de_escuela(e)
		var leidos := ls.filter(func(l): return Lib.leido(str(l.id))).size()
		_titulo_lista(lista, "%s · %d/%d leídos%s" % [str(ed.nombre), leidos, ls.size(), " · ✓ " + Lib.texto_bono(str(ed.bono), float(ed.valor)) if Lib.escuela_completa(e) else ""])
		var faltan := 0
		for l in ls:
			var lid := str(l.id)
			if not Lib.encontrado(lid):
				faltan += 1
				continue
			lista.add_child(_fila(Datos.textura(str(l.lomo)), str(l.titulo), str(l.autor) if str(l.autor) != "" else ("Sin leer" if not Lib.leido(lid) else ""),
				"Releer" if Lib.leido(lid) else "Leer", func(): Lector.abrir(self, lid, func(): _rehacer("biblioteca"))))
		if faltan > 0:
			_texto(lista, "%d por encontrar. Completa la escuela: %s." % [faltan, Lib.texto_bono(str(ed.bono), float(ed.valor))], 16, Color(0.7, 0.65, 0.58))

var _mat_silueta: ShaderMaterial
func _silueta() -> ShaderMaterial:
	if _mat_silueta == null:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nvoid fragment() { vec4 c = texture(TEXTURE, UV); COLOR = vec4(0.3, 0.26, 0.36, c.a * 0.9); }"
		_mat_silueta = ShaderMaterial.new()
		_mat_silueta.shader = sh
	return _mat_silueta

## 0.22.1: el Grimorio: páginas con su porcentaje, su bono y sus entradas (las que no conoces salen en sombra)
var _pagina_grimorio := "enemigos"
func _ver_grimorio(lista: VBoxContainer) -> void:
	_texto(lista, "Total descubierto: %d %%. Cada página da +%d %% de su bono al llegar al 25, 50, 75 y 100 %%." % [int(Gri.total() * 100.0), int(float(Gri.D().bono_tramo) * 100.0)])
	var fila := HFlowContainer.new()
	fila.add_theme_constant_override("h_separation", 6)
	fila.add_theme_constant_override("v_separation", 6)
	lista.add_child(fila)
	for k in Gri.D().orden:
		var b := Button.new()
		b.text = "%s %d %%" % [str(Gri.pagina(k).nombre), int(Gri.porcentaje(k) * 100.0)]
		b.custom_minimum_size = Vector2(0, 48)
		b.add_theme_font_size_override("font_size", 18)
		b.toggle_mode = true
		b.button_pressed = k == _pagina_grimorio
		var kk: String = k
		b.pressed.connect(func():
			_pagina_grimorio = kk
			_rehacer("grimorio"))
		fila.add_child(b)
	var pg: Dictionary = Gri.pagina(_pagina_grimorio)
	var pr: Array = Gri.progreso(_pagina_grimorio)
	var bono: String = {"experiencia": "experiencia", "oro": "oro", "vida_pct": "vida máxima"}.get(str(pg.bono), str(pg.bono))
	_titulo_lista(lista, "%s · %d/%d · +%d %% de %s" % [str(pg.nombre), int(pr[0]), int(pr[1]), Gri.tramos(_pagina_grimorio), bono])
	_texto(lista, str(pg.get("como", "")), 16, Color(0.75, 0.7, 0.62))
	var rej := GridContainer.new()
	var ancho := get_viewport().get_visible_rect().size.x - 80
	rej.columns = clampi(int(ancho / 130.0), 3, 7)
	rej.add_theme_constant_override("h_separation", 6)
	rej.add_theme_constant_override("v_separation", 6)
	lista.add_child(rej)
	for e in Gri.entradas(_pagina_grimorio):
		var sabe: bool = Gri.descubierta(str(e.cond))
		var c := VBoxContainer.new()
		c.custom_minimum_size = Vector2(120, 140)
		var im := TextureRect.new()
		im.texture = Datos.textura(str(e.icono)) if str(e.icono) != "" else null
		im.custom_minimum_size = Vector2(110, 100)
		im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if not sabe:   # en sombra: solo la silueta
			im.material = _silueta()
		c.add_child(im)
		var l := Label.new()
		l.text = str(e.nombre) if sabe else "???"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 15)
		l.custom_minimum_size = Vector2(118, 0)
		c.add_child(l)
		rej.add_child(c)

## 0.23.1: una estación de procesado
func _ver_procesado(k: String) -> void:
	var ed: Dictionary = Proc.estaciones()[k]
	var lista := _abrir_ventana(str(ed.nombre), "" if Proc.abierta(k) else "Cerrada: " + str(ed.get("pide", "")))
	for r in ed.recetas:
		var rid := str(r.id)
		var da: Dictionary = r.get("da", {})
		var ic: Texture2D = T.icono_recurso(str(da.keys()[0])) if not da.has("plano_raro") else Datos.textura("res://assets/iconos/armas/pistol-zodiac-1.png")
		lista.add_child(_fila(ic, Proc.nombre_receta(r), "Cuesta: " + T.texto_coste(r.coste) + (" · " + str(r.desc) if r.has("desc") else ""), "Procesar", func():
			var txt: String = Proc.procesar(k, rid)
			if txt != "":
				_aviso(txt)
				Sonido.efecto({"compostador": "t_compost", "evaporador": "t_evap"}.get(k, "t_horno"), -4)   # 0.23.2
			_ver_procesado(k), Proc.abierta(k) and T.puede_pagar(r.coste)))

## 0.20: las 16 misiones de la historia
func _ver_historia() -> void:
	var lista := _abrir_ventana("Historia", "Etapa: %s. Habla con los habitantes de la Torre y con los NPC del mapa." % str(H.D().etapas[H.etapa()]))
	for m in H.misiones():
		var hecha: bool = bool(H.t().misiones.get(str(m.id), false))
		var n: int = H.pasos_hechos(m)
		var txt := ("✓ " if hecha else "· ") + str(m.nombre) + "\n   " + str(m.desc)
		for j in m.pasos.size():
			txt += "\n   " + ("✓ " if j < n else "  · ") + str(m.pasos[j].texto)
		txt += "\n   Premio: %d arcana" % int(m.premio.get("arcana", 0))
		_texto(lista, txt, 17, Color(0.7, 1.0, 0.7) if hecha else Color(0.9, 0.85, 0.78))

func _seccion(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", Estilo.fuente(true))
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", Estilo.ORO)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l

func _rejilla(cosas: Array) -> GridContainer:
	var g := GridContainer.new()
	var ancho := get_viewport().get_visible_rect().size.x - 40
	g.columns = clampi(int(ancho / 200.0), 2, 7)
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	for c in cosas:
		g.add_child(c)
	return g

func _datos_estacion(k: String) -> Dictionary:
	match k:
		"biblioteca": return {"nombre": str(Lib.D().nombre), "desc": str(Lib.D().desc), "sprite": "res://assets/libros/estante_general.png"}
		"grimorio": return {"nombre": str(Gri.D().nombre), "desc": str(Gri.D().desc), "sprite": "res://assets/libros/libro.png"}
	return T.D().estaciones.get(k, R.D().get(k, {}))

func _tarjeta_estacion(k: String) -> Control:
	var e: Dictionary = _datos_estacion(k)
	return _tarjeta(str(e.get("sprite", "")), str(e.get("nombre", k)), _sub_estacion(k), func(): abrir(k))

func _sub_estacion(k: String) -> String:
	match k:
		"carga": return "Lista para la próxima"
		"mortero": return "%d pólvoras molidas" % T._cuenta(T.t().almacen.polvoras)
		"costura": return "%d cosidos" % T.t().cosidos.size()
		"caldero": return "%d pociones listas" % T._cuenta(T.t().almacen.pociones)
		"baul": return "%d pociones guardadas" % T.t().baul.size()
		"bestiario": return "%d escaneados" % T.t().escaneado.size()
		"logros": return "%d/%d" % [T.t().logros.size(), T.D().get("logros", []).size()]
		"construir": return "%d salas" % T.t().edificios.size()
		"armeria": return "Entrenar armas"
		"investigacion": return "Arcana %d" % T.cantidad("arcana")
		"tablon": return "Contrato activo" if not R.contrato().is_empty() else "%d contratos" % R.ofertas().size()
		"mecana": return "%d pruebas de caza" % R.total_pruebas()
		"biblioteca": return ("%d sin leer · " % Lib.sin_leer() if Lib.sin_leer() > 0 else "") + "%d/%d leídos" % [Lib.cuantos_leidos(), Lib.total()]
		"grimorio": return "%d %% descubierto" % int(Gri.total() * 100.0)
	return ""

func _tarjeta(sprite: String, nombre: String, sub: String, al_tocar: Callable, alto := 1.0) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(186, 196 * alto)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal", Estilo.plano(Color(0.1, 0.06, 0.05, 0.82), Color(0.45, 0.3, 0.2), 2, 10, 6.0))
	b.add_theme_stylebox_override("hover", Estilo.plano(Color(0.18, 0.1, 0.06, 0.9), Estilo.NARANJA, 2, 10, 6.0))
	b.add_theme_stylebox_override("focus", Estilo.plano(Color(0.18, 0.1, 0.06, 0.9), Estilo.NARANJA, 3, 10, 6.0))
	b.add_theme_stylebox_override("pressed", Estilo.plano(Color(0.24, 0.12, 0.06, 0.9), Estilo.ORO, 2, 10, 6.0))
	b.pressed.connect(func():
		Sonido.efecto("clic", -6)
		al_tocar.call())
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6; v.offset_right = -6; v.offset_top = 6; v.offset_bottom = -6
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var im := TextureRect.new()
	im.texture = Datos.textura(sprite) if sprite != "" else null
	im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	im.size_flags_vertical = Control.SIZE_EXPAND_FILL
	im.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(im)
	for par in [[nombre, 19, Estilo.TEXTO], [sub, 15, Color(0.8, 0.75, 0.68)]]:
		if str(par[0]) == "":
			continue
		var l := Label.new()
		l.text = par[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", par[1])
		l.add_theme_color_override("font_color", par[2])
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	return b

func _aviso(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Estilo.ORO)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	l.offset_left = -320; l.offset_right = 320; l.offset_top = -150; l.offset_bottom = -90
	add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)

# ---------------------------------------------------------------- ventanas de las estaciones
func _cerrar_ventana() -> void:
	if _ventana:
		_ventana.queue_free()
		_ventana = null
	_pintar()

## Ventana con título, descripción y una lista; devuelve la lista
func _abrir_ventana(titulo: String, desc: String) -> VBoxContainer:
	if _ventana:
		_ventana.queue_free()
	_ventana = Control.new()
	_ventana.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ventana.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_ventana)
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.04, 0.75)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ventana.add_child(f)
	var vp := get_viewport().get_visible_rect().size
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Estilo.ventana())
	var tam := Vector2(minf(vp.x - 24, 820.0), minf(vp.y - 40, 680.0 if vp.x > vp.y else 1100.0))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -tam.x / 2; panel.offset_right = tam.x / 2
	panel.offset_top = -tam.y / 2; panel.offset_bottom = tam.y / 2
	_ventana.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(Estilo.titulo(titulo, 32))
	if desc != "":
		var d := Label.new()
		d.text = desc
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.add_theme_font_size_override("font_size", 18)
		v.add_child(d)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preload("res://scripts/ui/arrastre.gd").activar(sc)
	v.add_child(sc)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 6)
	sc.add_child(lista)
	var c := Button.new()
	c.text = "Cerrar"
	c.custom_minimum_size = Vector2(0, 56)
	c.pressed.connect(_cerrar_ventana)
	v.add_child(c)
	preload("res://scripts/core/mando.gd").enfocar(_ventana)
	return lista

## Fila: icono, nombre y detalle, y un botón (vacío: sin botón)
func _fila(icono: Texture2D, nombre: String, detalle: String, boton: String, al_tocar: Callable, activo := true) -> HBoxContainer:
	var f := HBoxContainer.new()
	f.add_theme_constant_override("separation", 10)
	var ir := TextureRect.new()
	ir.texture = icono
	ir.custom_minimum_size = Vector2(52, 52)
	ir.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ir.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	f.add_child(ir)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	f.add_child(v)
	var l := Label.new()
	l.text = nombre
	l.add_theme_font_size_override("font_size", 20)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	if detalle != "":
		var d := Label.new()
		d.text = detalle
		d.add_theme_font_size_override("font_size", 16)
		d.add_theme_color_override("font_color", Color(0.82, 0.76, 0.68))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
	if boton != "":
		var b := Button.new()
		b.text = boton
		b.custom_minimum_size = Vector2(150, 50)
		b.disabled = not activo
		b.pressed.connect(func():
			Sonido.efecto("clic", -6)
			al_tocar.call())
		f.add_child(b)
	return f

func _texto(lista: VBoxContainer, t: String, tam := 18, color := Color(0.85, 0.8, 0.72)) -> void:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	lista.add_child(l)

func _titulo_lista(lista: VBoxContainer, t: String) -> void:
	var s := _seccion(t)
	s.add_theme_font_size_override("font_size", 22)
	lista.add_child(s)

func abrir(k: String) -> void:
	if k == "armeria":
		_arm_sel = ""   # 1.0.9: la Armería abre en la lista
	var e: Dictionary = _datos_estacion(k)
	if k == "tablon":
		e = {"nombre": R.D().tablon.nombre, "desc": "Contratos de caza: una región, un objetivo y unos desafíos. Acepta uno y cúmplelo en esa región para cobrar el premio."}
	elif k == "mecana":
		e = {"nombre": R.D().mecana.nombre, "desc": str(R.D().mecana.desc)}
	match k:
		"investigacion":
			var i = load("res://scripts/ui/investigacion.gd").new()
			i.cerrado.connect(_pintar)
			add_child(i)
			return
	var lista := _abrir_ventana(str(e.get("nombre", k)), str(e.get("desc", "")))
	call("_ver_" + k, lista)

func _rehacer(k: String) -> void:
	if k in ["tablon", "mecana", "biblioteca", "grimorio"]:
		abrir(k)
		_arcana.text = "Arcana %d" % T.cantidad("arcana")
		return
	var lista := _abrir_ventana(str(T.D().estaciones[k].nombre), str(T.D().estaciones[k].desc))
	call("_ver_" + k, lista)
	_arcana.text = "Arcana %d" % T.cantidad("arcana")

func _ver_carga(lista: VBoxContainer) -> void:
	var c := T.carga()
	_titulo_lista(lista, "Arma inicial")
	for fam in ["pistol"] + T.conocidas("armas").filter(func(f): return f != "pistol" and Datos.familias_armas.has(f)):
		var elegida: bool = str(c.arma) == fam
		lista.add_child(_fila(Datos.textura("res://assets/iconos/armas/%s.png" % str(Datos.familias_armas[fam].niveles[0])), str(Datos.familias_armas[fam].nombre), "Elegida" if elegida else "",
			"" if elegida else "Elegir", func():
				c.arma = fam
				_rehacer("carga")))
	if T.conocidas("armas").size() <= 1:
		_texto(lista, "Las armas que consigas en tus partidas aparecerán aquí.")
	_titulo_lista(lista, "Bala inicial")
	var balas: Array = [""] + T.conocidas("balas").filter(func(f): return Datos.balas.has(Datos.id_bala(f, 1)))
	for fam in balas:
		var bid: String = Datos.id_bala(fam, 1) if fam != "" else str(Datos.b("jugador", "bala_inicio", "damage-1"))
		var elegida: bool = str(c.bala) == fam
		lista.add_child(_fila(Datos.icono_bala(bid), str(Datos.balas.get(bid, {}).get("nombre", bid)) + ("" if fam != "" else " (la de siempre)"), "Elegida" if elegida else "",
			"" if elegida else "Elegir", func():
				c.bala = fam
				_rehacer("carga")))
	_titulo_lista(lista, "Encantamientos cosidos (%d de %d)" % [c.encantamientos.size(), T.max_encantamientos_inicio()])
	if T.t().cosidos.is_empty():
		_texto(lista, "Cose encantamientos en la Máquina de coser para empezar con ellos.")
	for eid in T.t().cosidos:
		var en: Dictionary = Datos.objetos.encantamientos.get(eid, {})
		var puesto: bool = eid in c.encantamientos
		lista.add_child(_fila(Datos.icono_objeto("encantamiento", eid), str(en.get("nombre", eid)), str(en.get("desc", "")),
			"Quitar" if puesto else "Llevar", func():
				if puesto:
					c.encantamientos.erase(eid)
				elif c.encantamientos.size() < T.max_encantamientos_inicio():
					c.encantamientos.append(eid)
				_rehacer("carga"), puesto or c.encantamientos.size() < T.max_encantamientos_inicio()))
	_titulo_lista(lista, "Lo que se carga al empezar")
	var pol: Array = []
	for pid in T.t().almacen.polvoras:
		pol.append("%s x%d" % [str(Datos.polvoras.get(pid, {}).get("nombre", pid)), int(T.t().almacen.polvoras[pid])])
	_texto(lista, "Pólvoras del almacén (hasta %d por partida): %s" % [T.max_polvoras_inicio(), ", ".join(pol) if not pol.is_empty() else "ninguna"])
	var poc: Array = []
	for it in T.t().baul:
		poc.append("%s x%d (baúl)" % [str(Datos.objetos.pociones.get(str(it.id), {}).get("nombre", it.id)), int(it.n)])
	for pid in T.t().almacen.pociones:
		poc.append("%s x%d" % [str(Datos.objetos.pociones.get(pid, {}).get("nombre", pid)), int(T.t().almacen.pociones[pid])])
	_texto(lista, "Pociones: todas las del baúl y hasta %d preparadas: %s" % [T.max_pociones_inicio(), ", ".join(poc) if not poc.is_empty() else "ninguna"])
	if T.bono_edificio("recamaras") > 0:
		_texto(lista, "Armería: +%d recámaras en el arma inicial." % int(T.bono_edificio("recamaras")))

func _ver_mortero(lista: VBoxContainer) -> void:
	_texto(lista, "Almacén: %d/%d. Cada pólvora molida va a una recámara del arma inicial en la próxima partida." % [T._cuenta(T.t().almacen.polvoras), T.capacidad_almacen()])
	var fams: Array = T.conocidas("polvoras").filter(func(f): return Datos.id_polvora(f, 1) != "")
	if fams.is_empty():
		_texto(lista, "Aún no conoces ninguna pólvora: las que lleves al acabar una partida aparecerán aquí.")
	for f in fams:
		var pid := Datos.id_polvora(f, 1)
		var coste := T.coste_polvora(f)
		lista.add_child(_fila(Datos.icono_polvora(pid), "%s (tienes %d)" % [str(Datos.polvoras.get(pid, {}).get("nombre", pid)), int(T.t().almacen.polvoras.get(pid, 0))],
			"Coste: " + T.texto_coste(coste), "Moler", func():
				T.moler_polvora(f)
				_rehacer("mortero"), T.puede_pagar(coste) and T._cuenta(T.t().almacen.polvoras) < T.capacidad_almacen()))

func _ver_costura(lista: VBoxContainer) -> void:
	_texto(lista, "Lo cosido se queda para siempre; en la Mesa de carga eliges cuáles llevas (%d por partida)." % T.max_encantamientos_inicio())
	var lst: Array = T.conocidas("encantamientos").filter(func(e): return Datos.objetos.encantamientos.has(e) and not Datos.objetos.encantamientos[e].has("llega"))
	if lst.is_empty():
		_texto(lista, "Aún no conoces encantamientos: los que lleves al acabar una partida (cofres y Armero) aparecerán aquí.")
	for eid in lst:
		var en: Dictionary = Datos.objetos.encantamientos[eid]
		var cosido: bool = eid in T.t().cosidos
		var coste := T.coste_coser(eid)
		lista.add_child(_fila(Datos.icono_objeto("encantamiento", eid), str(en.get("nombre", eid)), str(en.get("desc", "")) + ("" if cosido else "\nCoste: " + T.texto_coste(coste)),
			"Cosido" if cosido else "Coser", func():
				T.coser(eid)
				_rehacer("costura"), not cosido and T.puede_pagar(coste)))

func _ver_caldero(lista: VBoxContainer) -> void:
	_texto(lista, "Almacén: %d/%d. Las pociones preparadas van al cinturón al empezar (hasta %d por partida)." % [T._cuenta(T.t().almacen.pociones), T.capacidad_almacen(), T.max_pociones_inicio()])
	for pid in T.D().pociones:
		var conocida: bool = pid == "healing-01" or pid in T.conocidas("pociones") or (T.D().get("venenos", {}).has(pid) and Datos.investigada(pid))   # 0.23: venenos investigados
		var po: Dictionary = Datos.objetos.pociones.get(pid, {})
		var coste := T.coste_pocion(pid)
		if not conocida:
			lista.add_child(_fila(null, "???", "Encuéntrala en una partida para aprender la receta.", "", func(): pass))
			continue
		lista.add_child(_fila(Datos.icono_objeto("pocion", pid), "%s (tienes %d)" % [str(po.get("nombre", pid)), int(T.t().almacen.pociones.get(pid, 0))],
			str(po.get("desc", "")) + "\nCoste: " + T.texto_coste(coste), "Preparar", func():
				T.preparar_pocion(pid)
				_rehacer("caldero"), T.puede_pagar(coste) and T._cuenta(T.t().almacen.pociones) < T.capacidad_almacen()))

func _ver_baul(lista: VBoxContainer) -> void:
	_titulo_lista(lista, "Pociones guardadas al acabar (%d/%d)" % [T.t().baul.size(), T.capacidad_baul()])
	if T.t().baul.is_empty():
		_texto(lista, "Vacío. Al terminar una partida puedes guardar aquí tus pociones o venderlas.")
	for it in T.t().baul:
		lista.add_child(_fila(Datos.icono_objeto("pocion", str(it.id)), "%s x%d" % [str(Datos.objetos.pociones.get(str(it.id), {}).get("nombre", it.id)), int(it.n)], "Se lleva en la próxima partida.", "", func(): pass))
	_titulo_lista(lista, "Recursos")
	for rid in T.D().recursos:
		var r: Dictionary = T.D().recursos[rid]
		lista.add_child(_fila(T.icono_recurso(rid), "%s x%d" % [str(r.nombre), T.cantidad(rid)], str(r.desc), "", func(): pass))

func _ver_bestiario(lista: VBoxContainer) -> void:
	var esc: Dictionary = T.t().escaneado
	_texto(lista, "Acércate a un enemigo, jefe u objeto que no conozcas y quédate cerca un momento: el escáner lo apunta solo y da arcana al acabar. Llevas %d." % esc.size())
	for tipo in [["jefe", "Jefes"], ["enemigo", "Enemigos"], ["objeto", "Objetos y edificios"]]:
		var nombres: Array = []
		for k in esc:
			if str(esc[k].get("tipo", "")) == tipo[0]:
				nombres.append(str(esc[k].get("nombre", k)))
		nombres.sort()
		_titulo_lista(lista, "%s (%d)" % [tipo[1], nombres.size()])
		_texto(lista, ", ".join(nombres) if not nombres.is_empty() else "Nada aún.")

# ---------------------------------------------------------------- 0.15
func _ver_construir(lista: VBoxContainer) -> void:
	for id in T.D().edificios:
		var e: Dictionary = T.D().edificios[id]
		var n := T.nivel_edificio(id)
		var maximo: bool = n >= int(e.max)
		var coste := T.coste_edificio(id)
		lista.add_child(_fila(Datos.textura(str(e.sprite)), "%s · nivel %d/%d" % [str(e.nombre), n, int(e.max)], str(e.desc) + ("" if maximo else "\nCoste: " + T.texto_coste(coste)),
			"Al máximo" if maximo else ("Construir" if n == 0 else "Mejorar"), func():
				if T.construir(id):
					var nuevos: Array = T.revisar_logros()
					if not nuevos.is_empty(): _aviso("¡Logros! " + ", ".join(nuevos))
				_rehacer("construir"), not maximo and T.puede_pagar(coste)))

## 1.0.5: Armería: entrenamiento permanente por familia de arma (carencias más baratas y con más niveles)
## 1.0.5 / 1.0.9: Armería. Primero eliges qué entrenar (el Gunmancer o una familia de arma) y luego ves sus estadísticas.
var _arm_sel := ""
func _ver_armeria(lista: VBoxContainer) -> void:
	var A = load("res://scripts/core/armeria.gd")
	if _arm_sel == "":
		# 1.0.10: Esencia del Caos y pasivas del Caos
		_titulo_lista(lista, "Esencia del Caos: %d ✦" % A.esencia())
		var expl := Label.new()
		expl.text = "Se gana con los jefes finales y, en lo difícil (★★★★ o más, modos de Caos o Caos alto), con cualquier jefe. Sube 2 niveles por encima del tope y compra estas pasivas; con las tres, aura del Caos."
		expl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		expl.add_theme_font_size_override("font_size", 16)
		expl.add_theme_color_override("font_color", Color(0.85, 0.75, 0.95))
		lista.add_child(expl)
		for k in A.PASIVAS_CAOS:
			var pc: Dictionary = A.PASIVAS_CAOS[k]
			var la_tiene: bool = A.tiene_pasiva(k)
			var kk: String = k
			lista.add_child(_fila(Datos.textura("res://assets/iconos/pasivas/fuerza.png"), str(pc.nombre) + (" ✓" if la_tiene else ""),
				str(pc.desc) + ("" if la_tiene else "\nPrecio: %d de Esencia del Caos" % int(pc.coste)),
				"La tienes" if la_tiene else "Comprar", func():
					if A.comprar_pasiva(kk):
						_aviso("Pasiva del Caos: %s" % str(A.PASIVAS_CAOS[kk].nombre) + (" · ¡aura del Caos!" if A.aura() else ""))
					_rehacer("armeria"), not la_tiene and A.esencia() >= int(pc.coste)))
		_titulo_lista(lista, "Gunmancer (todas las partidas)")
		lista.add_child(_fila(Datos.textura("res://assets/iconos/armas/%s.png" % str(Datos.familias_armas.pistol.niveles[0])), "Gunmancer",
			"Vida, regeneración, armadura, esquiva, dash, velocidad, robo de vida, imán, experiencia y oro.", "Entrenar", func():
				_arm_sel = A.GUNMANCER
				_rehacer("armeria")))
		_titulo_lista(lista, "Armas (cada familia por separado)")
		for fam in Datos.familias_armas:
			if A.base(fam).is_empty():
				continue
			var cr := str(Datos.familias_armas[fam].get("cruce", ""))
			if cr != "" and not load("res://scripts/core/cruce.gd").desbloqueado(cr):   # 1.0.12: el arma de un crossover, cuando lo tienes
				continue
			var car: Array = A.carencias(fam)
			var hechos := 0
			for st in A.STATS:
				hechos += A.nivel(fam, st)
			lista.add_child(_fila(Datos.textura("res://assets/iconos/armas/%s.png" % str(Datos.familias_armas[fam].niveles[0])),
				str(Datos.familias_armas[fam].nombre) + (" · %d niveles" % hechos if hechos > 0 else ""),
				("Carencias: " + ", ".join(car.map(func(x): return str(A.STATS[x].nombre).to_lower()))) if not car.is_empty() else "Equilibrada", "Entrenar", func():
					_arm_sel = fam
					_rehacer("armeria")))
		return
	var fam: String = _arm_sel
	var es_g: bool = fam == A.GUNMANCER
	var tabla: Dictionary = A.STATS_G if es_g else A.STATS
	var car: Array = [] if es_g else A.carencias(fam)
	var nombre: String = "Gunmancer" if es_g else str(Datos.familias_armas[fam].nombre)
	var icono: Texture2D = Datos.textura("res://assets/iconos/armas/%s.png" % str(Datos.familias_armas["pistol" if es_g else fam].niveles[0]))
	lista.add_child(_fila(icono, "← Volver a la lista", "", "Volver", func():
		_arm_sel = ""
		_rehacer("armeria")))
	_titulo_lista(lista, nombre + ("" if es_g else (" · carencias: " + ", ".join(car.map(func(x): return str(A.STATS[x].nombre).to_lower())) if not car.is_empty() else " · equilibrada")))
	for st in tabla:
		var n: int = A.nivel(fam, st)
		var tp: int = A.tope(fam, st)
		var es_car: bool = st in car
		var abis: int = A.niveles_abisales(fam, st)
		var maximo: bool = n >= tp + abis
		var en_abisal: bool = n >= tp and not maximo   # 1.0.10: por encima del tope, con Esencia del Caos
		var c: int = A.abisal_coste(fam, st) if en_abisal else A.coste(fam, st)
		var precio: String = "" if maximo else ("\nPrecio: %d de Esencia del Caos (nivel abisal)" % c if en_abisal else "\nPrecio: %d arcana" % c)
		lista.add_child(_fila(icono,
			"%s%s · nivel %d/%d%s" % [str(tabla[st].nombre), " (CARENCIA)" if es_car else "", n, tp, (" ✦+%d" % (n - tp)) if n > tp else ""],
			"Cada nivel: %s." % str(tabla[st].desc) + precio,
			"Al máximo" if maximo else ("Abisal" if en_abisal else "Entrenar"), func():
				if (A.entrenar_abisal(fam, st) if en_abisal else A.entrenar(fam, st)):
					_aviso("%s: %s nivel %d" % [nombre, str(tabla[st].nombre), A.nivel(fam, st)])
				_rehacer("armeria"), not maximo and ((A.esencia() >= c) if en_abisal else (T.cantidad("arcana") >= c))))

func _ver_tienda(lista: VBoxContainer) -> void:
	_titulo_lista(lista, "Mejoras y recursos")
	for it in T.D().get("tienda", []):
		var n := int(T.t().tienda.get(str(it.id), 0))
		var maximo: bool = it.has("max") and n >= int(it.max)
		var det := str(it.get("desc", "")) if it.has("desc") else "Recibes: " + T.texto_coste(it.get("recursos", {}))
		lista.add_child(_fila(T.icono_recurso(str(it.recursos.keys()[0])) if it.has("recursos") else Estilo.tex("arcana"),
			"%s%s" % [str(it.nombre), (" (%d/%d)" % [n, int(it.max)]) if it.has("max") else ""], det + "\nPrecio: %d arcana" % int(it.precio),
			"Comprado" if maximo else "Comprar", func():
				T.comprar(it)
				_rehacer("tienda"), not maximo and T.cantidad("arcana") >= int(it.precio)))
	_titulo_lista(lista, "Decoración")
	for d in T.D().get("deco", []):
		if int(d.precio) <= 0 and not T.tiene_deco(str(d.id)):
			continue
		var tengo := T.tiene_deco(str(d.id))
		lista.add_child(_fila(Datos.textura(str(d.sprite)), str(d.nombre), "Precio: %d arcana" % int(d.precio) if int(d.precio) > 0 else "Premio de un logro",
			"La tienes" if tengo else "Comprar", func():
				T.comprar(d)
				_rehacer("tienda"), not tengo and T.cantidad("arcana") >= int(d.precio)))

func _ver_logros(lista: VBoxContainer) -> void:
	var hechos := 0
	for l in T.D().get("logros", []):
		if T.logro_hecho(str(l.id)): hechos += 1
	_texto(lista, "%d de %d conseguidos." % [hechos, T.D().get("logros", []).size()])
	for l in T.D().get("logros", []):
		var hecho := T.logro_hecho(str(l.id))
		var prog := "" if hecho else " (%d/%d)" % [mini(T.stat(str(l.stat)), int(l.cantidad)), int(l.cantidad)]
		var f := _fila(Estilo.tex("checkmark") if hecho else Estilo.tex("lock"), ("✓ " if hecho else "") + str(l.nombre) + prog, str(l.desc) + "\nPremio: " + T.texto_premio(l.premio), "", func(): pass)
		f.modulate = Color.WHITE if hecho else Color(0.8, 0.8, 0.8, 0.85)
		lista.add_child(f)

func _elegir_deco(hueco: int) -> void:
	var lista := _abrir_ventana("Hueco %d" % (hueco + 1), "Elige qué poner. Cada hueco con decoración da +%.1f %% de experiencia y oro en las partidas." % (float(T.D().get("deco_bono", 0.005)) * 100.0))
	lista.add_child(_fila(null, "Dejarlo vacío", "", "Quitar", func():
		T.poner_deco(hueco, "")
		_cerrar_ventana()))
	if T.t().deco.tengo.is_empty():
		_texto(lista, "No tienes decoración: cómprala en la Tienda de la Torre o gánala con logros.")
	for did in T.t().deco.tengo:
		var d := T.deco_info(str(did))
		lista.add_child(_fila(Datos.textura(str(d.get("sprite", ""))), str(d.get("nombre", did)), "", "Poner", func():
			T.poner_deco(hueco, str(did))
			var nuevos: Array = T.revisar_logros()
			_cerrar_ventana()
			if not nuevos.is_empty(): _aviso("¡Logros! " + ", ".join(nuevos))))

# ---------------------------------------------------------------- 0.16: Tablón de objetivos y Mecana de recompensas
func _ver_tablon(lista: VBoxContainer) -> void:
	var c: Dictionary = R.contrato()
	_titulo_lista(lista, "Contrato activo")
	if c.is_empty():
		_texto(lista, "Ninguno. Acepta uno de abajo; sus desafíos se aplican solos al jugar en su región.")
	else:
		lista.add_child(_fila(Datos.textura(str(R.D().icono_contrato)), R.texto_contrato(c), "", "Abandonar", func():
			R.abandonar()
			_rehacer("tablon")))
	_titulo_lista(lista, "Contratos")
	var ofs: Array = R.ofertas()
	for i in ofs.size():
		lista.add_child(_fila(Datos.textura(str(R.D().icono_cartel)), R.texto_contrato(ofs[i]), "", "Aceptar", func():
			R.aceptar(i)
			_rehacer("tablon"), c.is_empty()))
	lista.add_child(_fila(null, "Renovar los contratos", "Cuesta %d arcana." % int(R.D().get("renovar", 10)), "Renovar", func():
		R.renovar()
		_rehacer("tablon"), T.cantidad("arcana") >= int(R.D().get("renovar", 10))))
	_titulo_lista(lista, "Misiones por región")
	for r in Datos.orden_regiones:
		var pend: Array = R.misiones(r).filter(func(m): return not bool(R.t().misiones.get(str(m.id), false))).map(func(m): return str(m.texto))
		_texto(lista, "%s: %d/%d%s" % [str(Datos.regiones.get(r, {}).get("nombre", r)), R.hechas(r), R.misiones(r).size(), (" · falta: " + "; ".join(pend.slice(0, 3))) if not pend.is_empty() else " ✓"], 17)

func _ver_mecana(lista: VBoxContainer) -> void:
	for l in R.D().get("ayuda", []):
		_texto(lista, str(l), 16)
	var hay := false
	for k in ["imperium", "fell", "wastes", "barrenSea", "dorada", "jefe", "isa", "orion", "kolanna", "talia"]:
		var n := int(R.pruebas().get(k, 0))
		if n <= 0:
			continue
		hay = true
		var prem := ""
		match k:
			"dorada": prem = "Arcana, Caos, vitae y un encantamiento nuevo para coser."
			"jefe": prem = "Un arma especial nueva para la Mesa de carga, arcana y Caos."
			"isa", "orion", "kolanna", "talia": prem = "Su arma para la Mesa de carga, el doble de arcana y Caos."
			_: prem = "Recursos de la región, arcana y, a veces, una receta de poción."
		lista.add_child(_fila(R.icono_prueba(k), "%s x%d" % [R.nombre_prueba(k), n], prem, "Canjear", func():
			var r: Array = R.canjear(k)
			_rehacer("mecana")
			_aviso("«%s»\n%s" % [str(r[1]), str(r[0])])))
	if not hay:
		_texto(lista, "«%s»" % R._frase("nada"))
