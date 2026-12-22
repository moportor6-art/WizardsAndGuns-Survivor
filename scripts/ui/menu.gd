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
	var Mando = load("res://scripts/core/mando.gd")
	Mando.registrar()   # 0.11: mando y teclado
	(func(): Mando.enfocar(self)).call_deferred()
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
	# 0.10.3: el logo de Wizard with a Gun, y "Survivor" debajo con la fuente del original
	var logo := TextureRect.new()
	logo.texture = Datos.textura("res://assets/ui/logo/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var alto_logo := clampf(vp.y * 0.22, 110.0, 230.0)
	logo.custom_minimum_size = Vector2(alto_logo * 1.32, alto_logo)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	v.add_child(fila)
	fila.add_child(logo)
	var t := Label.new()
	t.text = "Survivor"
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.add_theme_font_override("font", load("res://scripts/ui/estilo.gd").fuente(true))   # 0.7: fuente del original
	t.add_theme_font_size_override("font_size", 52)
	t.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
	t.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.02))
	t.add_theme_constant_override("outline_size", 12)
	fila.add_child(t)
	var sub := Label.new()
	sub.text = "El Imperium · 30 minutos · jefes en los minutos 10, 20 y 30"
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_outline_color", Color.BLACK)
	sub.add_theme_constant_override("outline_size", 5)
	v.add_child(sub)
	# 0.13: continuar la partida guardada y respaldo al abrir el juego
	var G = load("res://scripts/core/guardado.gd")
	if not Engine.has_meta("respaldo_hecho"):
		Engine.set_meta("respaldo_hecho", true)
		G.respaldar("al abrir")
	var cont: Dictionary = G.datos_partida()
	if not cont.is_empty():
		var bc := Button.new()
		bc.text = "Continuar · %s %s · %02d:%02d" % [str(Datos.regiones.get(str(cont.region), {}).get("nombre", cont.region)), "★".repeat(int(cont.dificultad)), int(cont.tiempo) / 60, int(cont.tiempo) % 60]
		bc.custom_minimum_size = Vector2(0, 76)
		bc.add_theme_font_size_override("font_size", 28)
		load("res://scripts/ui/estilo.gd").boton_principal(bc)
		bc.pressed.connect(func():
			Sonido.efecto("clic", -4)
			_continuar(cont))
		v.add_child(bc)
	# 0.14: en horizontal, los botones secundarios van de dos en dos (con la Torre ya no cabían)
	var apaisado := vp.x > vp.y
	var fila_b: HBoxContainer = null
	var nb := 0
	for b in [["Jugar", _jugar], ["La Torre", _torre], ["Investigación", _investigacion], ["Opciones", _opciones], ["Salir", func(): get_tree().quit()]]:
		var bt := Button.new()
		bt.text = b[0]
		bt.custom_minimum_size = Vector2(0, 64 if apaisado else 76)
		bt.add_theme_font_size_override("font_size", 28 if apaisado else 32)
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bt.pressed.connect(func():
			Sonido.efecto("clic", -4)
			b[1].call())
		if apaisado and nb > 0:
			if fila_b == null or fila_b.get_child_count() >= 2:
				fila_b = HBoxContainer.new()
				fila_b.add_theme_constant_override("separation", 10)
				v.add_child(fila_b)
			fila_b.add_child(bt)
		else:
			v.add_child(bt)
		nb += 1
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
	ver.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)   # 0.10: cabe en vertical (baja de línea)
	ver.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ver.offset_left = 20; ver.offset_top = -54; ver.offset_right = -20; ver.offset_bottom = -6
	ver.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(ver)
	Sonido.musica_titulo()   # 0.10: Inheritor, la música de la pantalla de título del original
	if Engine.has_meta("abrir_torre"):   # 0.14: «La Torre» desde la pantalla final
		Engine.remove_meta("abrir_torre")
		_torre.call_deferred()
	Actualizador.confirmar_arranque()
	Datos.capas.confirmar_arranque()   # 0.10.1: la capa nueva arrancó bien
	if Actualizador.aviso_arranque != "":
		_mostrar_aviso(Actualizador.aviso_arranque)
	elif bool(Opciones.v.get("buscar_al_iniciar", true)) and DisplayServer.get_name() != "headless":
		Datos.capas.resultado.connect(_al_buscar)
		Datos.capas.buscar()

func _process(dt: float) -> void:
	_gm.avanzar(dt)

func _al_buscar(tipo: String) -> void:
	if Datos.capas.resultado.is_connected(_al_buscar):
		Datos.capas.resultado.disconnect(_al_buscar)
	match tipo:
		"disponible": _mostrar_aviso("¡Versión %s disponible (%s)! Toca para actualizar" % [Datos.capas.manifiesto.get("version", "?"), Actualizador.tam_texto(Datos.capas.tam_plan)])
		"apk": _mostrar_aviso("Hay una APK nueva (%s). Toca para descargarla" % Datos.capas.manifiesto.get("version", "?"))

func _mostrar_aviso(t: String) -> void:
	_aviso.text = t
	_aviso.visible = true

## 0.8: elegir región (oleadas, enemigos, jefes y suelo de cada una)
func _jugar() -> void:
	var Estilo = load("res://scripts/ui/estilo.gd")
	var capa := Control.new()
	capa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(capa)
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.04, 0.8)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.add_child(f)
	var vp := get_viewport().get_visible_rect().size
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Estilo.ventana())
	panel.custom_minimum_size = Vector2(minf(vp.x - 30, 760.0), 0)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	capa.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	v.add_child(Estilo.titulo("Elige la región", 34 if vp.x > vp.y else 42))
	v.add_child(Estilo.separador())
	# 0.9: dificultad de la partida (★ a ★★★★★). 0.10.3: progresión por orden: se elige región y dificultad
	# entre las abiertas (ganar una región abre la siguiente; ganar una dificultad abre la siguiente en esa región)
	var P = load("res://scripts/core/progresion.gd")
	var sel := [str(Datos.progreso.get("region", "imperium"))]
	if not P.region_abierta(sel[0]):
		sel[0] = str(Datos.orden_regiones[0])
	Datos.dificultad = clampi(int(Datos.progreso.get("dificultad", 1)), 1, 5)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	var lb := Label.new()
	lb.text = "Dificultad"
	lb.add_theme_font_size_override("font_size", 24)
	fila.add_child(lb)
	var info := Label.new()
	info.add_theme_font_size_override("font_size", 18)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var grupo := ButtonGroup.new()
	var estrellas: Array = []
	var refrescar_extra_ref := [null]
	var refrescar := func():
		var tope: int = P.dificultad_max(sel[0])
		Datos.dificultad = mini(Datos.dificultad, tope)
		for n in 5:
			var bd: Button = estrellas[n]
			bd.disabled = n + 1 > tope
			bd.modulate = Color(0.45, 0.45, 0.45) if bd.disabled else Color.WHITE
			bd.set_pressed_no_signal(n + 1 == Datos.dificultad)
		var d: Dictionary = Datos.dificultad_datos()
		info.text = "vida x%.1f · daño x%.2f · premio x%.2f" % [float(d.vida), float(d.dano), float(d.premio)]
		if tope < 5:
			info.text += "\nGana %s en %s para abrir %s" % ["★".repeat(tope), str(Datos.regiones.get(sel[0], {}).get("nombre", sel[0])), "★".repeat(tope + 1)]
		if refrescar_extra_ref[0]:
			refrescar_extra_ref[0].call()
	for n in range(1, 6):
		var bd := Button.new()
		bd.text = "★".repeat(n)
		bd.toggle_mode = true
		bd.button_group = grupo
		bd.custom_minimum_size = Vector2(0, 52)
		bd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bd.add_theme_font_size_override("font_size", 18)
		bd.pressed.connect(func():
			Sonido.efecto("clic", -6)
			Datos.dificultad = n
			Datos.progreso["dificultad"] = n
			refrescar.call())
		estrellas.append(bd)
		fila.add_child(bd)
	v.add_child(fila)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(info)
	# 0.16: desafíos con multiplicador, misiones de la región y contrato del Tablón
	var R = load("res://scripts/core/recompensas.gd")
	var extra := HBoxContainer.new()
	extra.name = "extra"
	extra.add_theme_constant_override("separation", 8)
	v.add_child(extra)
	var b_des := Button.new()
	var b_mis := Button.new()
	var b_modo := Button.new()   # 0.19: Heraldo del caos invocado y Hacia el Oculus
	var b_pj := Button.new()   # 1.0.12: personaje (Gunmancer o crossover de MagicCraft)
	var Cr = load("res://scripts/core/cruce.gd")
	var J = load("res://scripts/juego/jefes.gd")
	for bb in [b_des, b_mis, b_modo, b_pj]:
		bb.custom_minimum_size = Vector2(0, 52)
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.add_theme_font_size_override("font_size", 20)
		extra.add_child(bb)
	var lb_contrato := Label.new()
	lb_contrato.add_theme_font_size_override("font_size", 16)
	lb_contrato.add_theme_color_override("font_color", Color(1, 0.85, 0.45))
	lb_contrato.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb_contrato.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(lb_contrato)
	var refrescar_extra := func():
		b_des.text = "Desafíos x%.2f" % R.multiplicador(R.elegidos())
		b_mis.text = "Misiones %d/%d" % [R.hechas(sel[0]), R.misiones(sel[0]).size()]
		var mo: String = J.modo_activo()
		b_modo.text = {"normal": "El Caos", "heraldo": "Heraldo", "oculus": "Oculus", "sinfin": "Sin Fin"}.get(mo, "El Caos")
		b_modo.modulate = Color.WHITE if mo == "normal" else Color(1.0, 0.6, 0.9)
		var pj: String = Cr.personaje()
		b_pj.text = str(Cr.datos(pj).get("nombre", "Gunmancer"))
		b_pj.modulate = Color.WHITE if pj == "gunmancer" else Color(0.8, 0.65, 1.0)
		var c: Dictionary = R.contrato()
		lb_contrato.visible = not c.is_empty() and str(c.region) == sel[0]
		if lb_contrato.visible:
			lb_contrato.text = "Contrato: %s (desafíos x%.2f)" % [str(c.texto), R.multiplicador(c.desafios)]
	b_des.pressed.connect(func():
		var l := _ventana_simple(capa, "Desafíos", "Cada desafío multiplica la arcana y los recursos de la partida.", refrescar_extra)
		for x in R.D().desafios:
			var cb := CheckButton.new()
			cb.text = "%s x%.2f · %s" % [str(x.nombre), float(x.mult), str(x.desc)]
			cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cb.add_theme_font_size_override("font_size", 18)
			cb.button_pressed = str(x.id) in R.elegidos()
			cb.toggled.connect(func(_on): R.alternar(str(x.id)))
			l.add_child(cb))
	b_mis.pressed.connect(func():
		var l := _ventana_simple(capa, "Misiones · " + str(Datos.regiones.get(sel[0], {}).get("nombre", sel[0])), "Cada misión se cumple una vez y da su premio.", refrescar_extra)
		for m in R.misiones(sel[0]):
			var hecha: bool = bool(R.t().misiones.get(str(m.id), false))
			var lm := Label.new()
			lm.text = ("✓ " if hecha else "· ") + str(m.texto) + ("" if hecha else " (%d/%d)" % [mini(R.mstat(sel[0], str(m.stat)), int(m.n)), int(m.n)]) + "\n   Premio: " + R.texto_premio(m.premio)
			lm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lm.add_theme_font_size_override("font_size", 18)
			lm.modulate = Color(0.7, 1.0, 0.7) if hecha else Color.WHITE
			l.add_child(lm))
	b_modo.pressed.connect(func():
		var l := _ventana_simple(capa, "El Caos", "Cuando caen los cuatro Jinetes puedes invocar al Heraldo del caos; su alma fracturada abre el Oculus.", refrescar_extra)
		var grupo_m := ButtonGroup.new()
		for mk in ["normal", "heraldo", "oculus", "sinfin"]:
			var md: Dictionary = J.D().get("modos", {}).get(mk, {})
			var bm := Button.new()
			var abierto: bool = J.modo_abierto(mk)
			bm.text = str(md.get("nombre", mk)) + "\n" + (str(md.get("desc", "")) if abierto else "Cerrado: " + str(md.get("pide", "")))
			bm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bm.add_theme_font_size_override("font_size", 18)
			bm.custom_minimum_size = Vector2(0, 72)
			bm.toggle_mode = true
			bm.button_group = grupo_m
			bm.disabled = not abierto
			if md.has("icono") and ResourceLoader.exists(str(md.icono)):
				bm.icon = load(str(md.icono))
				bm.expand_icon = false
				bm.add_theme_constant_override("icon_max_width", 56)
			if not abierto:
				bm.modulate = Color(0.5, 0.5, 0.5)
			bm.set_pressed_no_signal(J.modo_activo() == mk)
			bm.pressed.connect(func():
				Sonido.efecto("clic", -6)
				Datos.progreso["modo_caos"] = mk
				refrescar.call())
			l.add_child(bm)
		var lv := Label.new()
		var ven: Dictionary = J.vencidos()
		var txt: Array = []
		for jk in J.D().get("jinetes", []):
			txt.append(("✓ " if int(ven.get(jk, 0)) > 0 else "· ") + str(J.D().jefes[jk].nombre).split(",")[0])
		lv.text = "Jinetes: " + "   ".join(txt)
		lv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lv.add_theme_font_size_override("font_size", 16)
		l.add_child(lv)
		var lr := Label.new()   # 0.24: ranking local de Sin Fin
		lr.text = "Ranking de Sin Fin\n" + load("res://scripts/juego/sin_fin.gd").texto_ranking()
		lr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lr.add_theme_font_size_override("font_size", 16)
		lr.add_theme_color_override("font_color", Color(1, 0.85, 0.6))
		l.add_child(lr))
	b_pj.pressed.connect(func():
		var l := _ventana_simple(capa, "Personaje", "Crossover con MagicCraft Survivors: personajes del otro juego, con sus habilidades.", refrescar_extra)
		var grupo_p := ButtonGroup.new()
		for pk in Cr.D().get("personajes", {}):
			var pd: Dictionary = Cr.datos(pk)
			var abierto: bool = Cr.desbloqueado(pk)
			var bp := Button.new()
			var linea2: String = str(pd.get("desc", "")) if abierto else "Bloqueada: " + str(pd.get("desbloqueo", {}).get("texto", ""))
			if pd.has("origen"):
				linea2 = "De " + str(pd.origen) + ".\n" + linea2
			bp.text = str(pd.get("nombre", pk)) + "\n" + linea2
			bp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bp.add_theme_font_size_override("font_size", 18)
			bp.custom_minimum_size = Vector2(0, 96)
			bp.toggle_mode = true
			bp.button_group = grupo_p
			bp.disabled = not abierto
			if pd.has("icono") and ResourceLoader.exists(str(pd.icono)):
				bp.icon = load(str(pd.icono))
				bp.expand_icon = false
				bp.add_theme_constant_override("icon_max_width", 72)
			if not abierto:
				bp.modulate = Color(0.5, 0.5, 0.5)
			bp.set_pressed_no_signal(Cr.personaje() == pk)
			bp.pressed.connect(func():
				Sonido.efecto("clic", -6)
				Cr.elegir(pk)
				refrescar.call())
			l.add_child(bp))
	refrescar_extra_ref[0] = refrescar_extra
	var grupo_r := ButtonGroup.new()
	var horizontal := vp.x > vp.y
	for k in Datos.orden_regiones.size():
		var id: String = Datos.orden_regiones[k]
		var r: Dictionary = Datos.regiones.get(id, {})
		var b := Button.new()
		var jefe_final := ""
		for j in r.get("jefes", []):
			if bool(j.get("final", false)):
				jefe_final = str(j.get("nombre", ""))
		var jf_orig: String = J.nombre_final(id)   # 0.18/0.19: el jefe original (o el del modo del Caos)
		if jf_orig != "":
			jefe_final = jf_orig
		var ganada := int(P.ganadas().get(id, 0))
		b.text = "%s (%s)%s\nJefe final: %s" % [str(r.get("nombre", id)), "★".repeat(int(r.get("estrellas", 1))), ("   · ganaste " + "★".repeat(ganada)) if ganada > 0 else "", jefe_final]
		b.custom_minimum_size = Vector2(0, 64 if horizontal else 80)
		b.add_theme_font_size_override("font_size", 22 if horizontal else 26)
		b.toggle_mode = true
		b.button_group = grupo_r
		if not P.region_abierta(id):
			b.disabled = true
			b.modulate = Color(0.45, 0.45, 0.45)
			var prev: String = Datos.orden_regiones[k - 1]
			b.text = "%s   (cerrada)\nGana %s para abrirla" % [str(r.get("nombre", id)), str(Datos.regiones.get(prev, {}).get("nombre", prev))]
		b.set_pressed_no_signal(id == sel[0])
		b.pressed.connect(func():
			Sonido.efecto("clic", -6)
			sel[0] = id
			refrescar.call())
		v.add_child(b)
	refrescar.call()
	var abajo := HBoxContainer.new()
	abajo.add_theme_constant_override("separation", 10)
	v.add_child(abajo)
	(func(): load("res://scripts/core/mando.gd").enfocar(capa)).call_deferred()
	var jugar := Button.new()
	jugar.text = "¡A jugar!"
	jugar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jugar.size_flags_stretch_ratio = 2.0
	jugar.custom_minimum_size = Vector2(0, 64)
	jugar.add_theme_font_size_override("font_size", 30)
	Estilo.boton_principal(jugar)
	jugar.pressed.connect(func():
		Sonido.efecto("clic", -4)
		Datos.region = sel[0]
		Datos.progreso["region"] = sel[0]
		Datos.progreso["dificultad"] = Datos.dificultad
		Datos.guardar_progreso()
		get_tree().change_scene_to_file("res://escenas/partida.tscn"))
	abajo.add_child(jugar)
	var volver := Button.new()
	volver.text = "Volver"
	volver.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volver.custom_minimum_size = Vector2(0, 64)
	volver.add_theme_font_size_override("font_size", 26)
	volver.pressed.connect(func(): capa.queue_free())
	abajo.add_child(volver)

func _refrescar_records() -> void:
	var p: Dictionary = Datos.progreso
	var mt := int(p.mejor_tiempo)
	_rec.text = "Partidas %d · Victorias %d · Mejor tiempo %02d:%02d · Más bajas %d\nArcana %d · Investigación %d/%d" % [int(p.partidas), int(p.victorias), mt / 60, mt % 60, int(p.mas_bajas),
		int(p.get("arcana", 0)), Datos.recetas_hechas(), Datos.recetas_total()]

## 0.16: ventana sencilla encima de otra (lista con scroll y Cerrar); al cerrar llama a al_cerrar
func _ventana_simple(padre: Control, titulo: String, desc: String, al_cerrar: Callable) -> VBoxContainer:
	var Estilo = load("res://scripts/ui/estilo.gd")
	var capa := Control.new()
	capa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.mouse_filter = Control.MOUSE_FILTER_STOP
	padre.add_child(capa)
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.04, 0.7)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.add_child(f)
	var vp := get_viewport().get_visible_rect().size
	var tam := Vector2(minf(vp.x - 24, 760.0), minf(vp.y - 40, 640.0 if vp.x > vp.y else 1000.0))
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Estilo.ventana())
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -tam.x / 2; panel.offset_right = tam.x / 2; panel.offset_top = -tam.y / 2; panel.offset_bottom = tam.y / 2
	capa.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(Estilo.titulo(titulo, 30))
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
	var l := VBoxContainer.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("separation", 6)
	sc.add_child(l)
	var c := Button.new()
	c.text = "Cerrar"
	c.custom_minimum_size = Vector2(0, 56)
	c.pressed.connect(func():
		capa.queue_free()
		al_cerrar.call())
	v.add_child(c)
	return l

## 0.13: continuar la partida guardada
func _continuar(d: Dictionary) -> void:
	var p: Node = load("res://escenas/partida.tscn").instantiate()
	load("res://scripts/core/guardado.gd").preparar_continuar(p, d)
	var arbol := get_tree()
	var viejo := arbol.current_scene
	arbol.root.add_child(p)
	arbol.current_scene = p
	viejo.queue_free()

## 0.14: la Torre (estaciones, baúl, escáner; 0.15: construir, tienda, logros y decoración)
func _torre() -> void:
	var t = load("res://scripts/ui/torre_ui.gd").new()
	t.cerrado.connect(_refrescar_records)
	t.jugar.connect(func(): _jugar.call_deferred())
	add_child(t)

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
	if Datos.capas.resultado.is_connected(_al_buscar):
		Datos.capas.resultado.disconnect(_al_buscar)
