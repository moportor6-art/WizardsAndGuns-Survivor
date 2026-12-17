extends Control
## Pantalla de victoria o derrota con las estadísticas de la partida.

var partida: Node2D
const Estilo := preload("res://scripts/ui/estilo.gd")   # 0.7: ventana del original

func _ready() -> void:
	theme = Estilo.tema()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.04, 0.8)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	var vp := get_viewport().get_visible_rect().size
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Estilo.ventana())
	panel.custom_minimum_size = Vector2(minf(vp.x - 30, 680.0), 0)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	# 0.10.3: el jefe final de la región jugada (antes decía siempre Isa Gladwell)
	var jf := "el jefe final"
	for j in Datos.regiones.get(Datos.region, {}).get("jefes", []):
		if bool(j.get("final", false)):
			jf = str(j.get("nombre", jf))
	var jf_orig: String = load("res://scripts/juego/jefes.gd").nombre_final(Datos.region)   # 0.19: Talia, Heraldo, Dios...
	if jf_orig != "":
		jf = jf_orig
	var t := Estilo.titulo("¡Victoria! Derrotaste a %s" % jf if partida.victoria else ("El Caos devoró el mundo" if partida.fin_caos else "Has caído"), 34 if vp.x > vp.y else 44, Estilo.ORO if partida.victoria else Color(1, 0.45, 0.4))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	v.add_child(Estilo.separador())
	var s := int(partida.tiempo)
	var est := Label.new()
	est.text = "Tiempo %02d:%02d\nNivel %d · Bajas %d · Oro %d\nDaño total %d\nBalas: %s" % [s / 60, s % 60, partida.nivel, partida.bajas, partida.oro, int(partida.dano_total),
		", ".join(partida.jugador.tambor.map(func(id): return str(Datos.balas.get(id, {}).get("nombre", id))))]
	# 0.5: arcana ganada para los árboles de investigación
	for ab in partida.abierto:   # 0.10.3
		est.text += "\n» " + str(ab)
	est.text += "\nArcana +%d (tienes %d) · Investigación en el menú" % [int(partida.arcana), int(Datos.progreso.get("arcana", 0))]
	# 0.14: recursos para la Torre y escaneos; 0.15: logros
	var rec: Array = []
	for rid in partida.recursos_partida:
		rec.append("%d %s" % [int(partida.recursos_partida[rid]), partida.Torre.nombre_recurso(rid)])
	if not rec.is_empty():
		est.text += "\nRecursos: " + ", ".join(rec)
	if not partida.escaneos_partida.is_empty():
		est.text += "\nEscaneados: %d nuevos" % partida.escaneos_partida.size()
	if partida.fin_caos:   # 0.17
		est.text += "\nVuelves a la Torre con todo lo que llevabas."
	if partida.caos.nivel > 0:
		est.text += "\nNivel de Caos %d: premio x%.2f" % [partida.caos.nivel, partida.caos.premio()]
	for ln in partida.lineas_recompensas:   # 0.16
		est.text += "\n" + str(ln)
	if partida.mult_premio > 1.0:
		est.text += "\nDesafíos x%.2f a la arcana y los recursos" % partida.mult_premio
	if not partida.logros_nuevos.is_empty():
		est.text += "\n¡Logros! " + ", ".join(partida.logros_nuevos)
	est.add_theme_font_size_override("font_size", 22)
	est.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	est.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# 0.16: con pruebas, contrato, misiones y logros el texto crece: va en una caja con scroll
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, minf((est.text.count("\n") + 1) * 31.0 * (1.0 if vp.x > vp.y else 1.35) + 10.0, vp.y * (0.36 if vp.x > vp.y else 0.5)))
	preload("res://scripts/ui/arrastre.gd").activar(sc)
	est.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(est)
	v.add_child(sc)
	v.add_child(Estilo.separador())
	# 0.14: lo que sobra: al baúl (hasta su capacidad; el resto se vende) o venderlo todo (barato)
	var T = load("res://scripts/core/torre.gd")
	var npoc := 0
	for pc in partida.jugador.pociones:
		npoc += int(pc.n)
	if npoc > 0 and not Datos.sin_guardar:
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 8)
		var res := Label.new()
		res.add_theme_font_size_override("font_size", 18)
		res.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		for par in [["Guardar pociones en el baúl", true], ["Vender lo que sobra", false]]:
			var bb := Button.new()
			bb.text = par[0]
			bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bb.custom_minimum_size = Vector2(0, 58)
			bb.add_theme_font_size_override("font_size", 20)
			bb.pressed.connect(func():
				if par[1]:
					var r: Array = T.guardar_en_baul(partida)
					res.text = "%d al baúl%s." % [int(r[0]), (" · el resto vendido: +%d arcana" % int(r[1])) if int(r[1]) > 0 else ""]
				else:
					res.text = "Vendido: +%d arcana." % T.vender_todo(partida)
				for h in fila.get_children(): h.queue_free())
			fila.add_child(bb)
		v.add_child(fila)
		v.add_child(res)
	var fila_b: BoxContainer = HBoxContainer.new() if vp.x > vp.y else VBoxContainer.new()   # 0.16: en horizontal, en fila
	fila_b.add_theme_constant_override("separation", 10)
	v.add_child(fila_b)
	for b in [["Otra partida", func(): get_tree().reload_current_scene()], ["La Torre", func():
			Engine.set_meta("abrir_torre", true)
			partida.salir_al_menu()], ["Menú principal", func(): partida.salir_al_menu()]]:
		var bt := Button.new()
		bt.text = b[0]
		if b[0] == "Otra partida":
			Estilo.boton_principal(bt)
		bt.custom_minimum_size = Vector2(0, 62 if vp.x > vp.y else 70)
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bt.add_theme_font_size_override("font_size", 26)
		bt.pressed.connect(b[1])
		fila_b.add_child(bt)
