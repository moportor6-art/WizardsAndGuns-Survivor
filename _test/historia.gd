extends SceneTree
## 0.20: NPC e historia: datos, etapas y conversaciones, la viñeta de cómic (cabe en pantalla), el NPC del mapa,
## el encanto de un Jinete, las piezas del Batel, las misiones, el final del Dios exiliado y la Torre.
var fallos := 0
func _ok(c: bool, t: String) -> void:
	if not c:
		fallos += 1
		print("FALLO ", t)

func _initialize() -> void:
	await process_frame
	var D = root.get_node("Datos")
	var O = root.get_node("Opciones")
	D.sin_guardar = true
	Engine.set_meta("torre_prueba", true)
	O.v["buscar_al_iniciar"] = false
	O.v["reloj_caos"] = true
	var H = load("res://scripts/core/historia.gd")
	var J = load("res://scripts/juego/jefes.gd")
	var T = load("res://scripts/core/torre.gd")
	var Dlg = load("res://scripts/ui/dialogo.gd")
	var real: Dictionary = D.progreso.duplicate(true)
	D.progreso = D.PROGRESO_NUEVO.duplicate(true)
	T.t()["historia"] = {}
	# datos
	_ok(H.D().conversaciones.size() >= 120, "conversaciones (%d)" % H.D().conversaciones.size())
	_ok(H.misiones().size() == 16, "16 misiones")
	for k in H.D().npcs:
		_ok(ResourceLoader.exists(str(H.D().npcs[k].retrato)), "retrato de " + k)
	# etapas y conversaciones de Hilda
	_ok(H.etapa() == 0, "etapa 0")
	_ok(H.siguiente("hilda") == "Hilda-0", "Hilda empieza con Hilda-0 (%s)" % H.siguiente("hilda"))
	H.marcar("Hilda-0")
	_ok(H.siguiente("hilda") == "Hilda-1", "luego el bucle (%s)" % H.siguiente("hilda"))
	H.marcar("Hilda-1")
	J.vencidos()["isa"] = 1
	_ok(H.etapa() == 1 and H.siguiente("hilda") == "Hilda-2", "Isa vencida: Hilda-2 (%s)" % H.siguiente("hilda"))
	_ok(H.siguiente("criptomante") == "Cryptomancer-0", "criptomante empieza por el principio")
	# viñeta: cabe en pantalla en horizontal y en vertical, avanza y llama al terminar
	var largo := "Esta es una línea muy larga del original. ".repeat(30)
	for tam in [Vector2i(1280, 720), Vector2i(720, 1280)]:
		root.get_window().size = tam
		root.content_scale_size = tam
		await process_frame
		var raiz := Control.new()
		raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(raiz)
		var hecho := [false]
		var d = Dlg.abrir(raiz, [["hilda", largo], ["criptomante", "Corta."]], func(): hecho[0] = true)
		for i in 3: await process_frame
		var vp: Vector2 = d.get_viewport_rect().size
		var r := Rect2(d._vineta.position, d._vineta.size)
		_ok(r.position.y >= 0 and r.end.y <= vp.y and r.position.x >= 0 and r.end.x <= vp.x + 1, "viñeta dentro de la pantalla %s (%s en %s)" % [tam, r, vp])
		_ok(d._vineta.position.y + d._vineta.size.y <= d._retrato.position.y + 5 or tam.x > tam.y, "viñeta encima del retrato en vertical")
		d.avanzar()
		d.avanzar()
		await process_frame
		_ok(d.i == 1 and d._nombre.text == "Criptomante", "pasa a la siguiente línea con su NPC (%s)" % d._nombre.text)
		d.avanzar()
		d.avanzar()
		await process_frame
		_ok(hecho[0], "al terminar llama a su función")
		raiz.queue_free()
	root.get_window().size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	# NPC del mapa
	D.region = "imperium"
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.jugador.vida_max = 1e9
	p.jugador.vida = 1e9
	p.npc_mapa.id = "bardo"
	p.npc_mapa.t_aparece = 0.0
	p.npc_mapa.paso(0.1)
	_ok(p.npc_mapa.activo() and not p.obj.senales().is_empty(), "el Bardo aparece con su flecha")
	p.jugador.position = p.npc_mapa.pos
	p.npc_mapa.paso(0.1)
	await process_frame
	_ok(p.en_pausa, "hablar pausa la partida")
	var dl = p.hud.get_children().filter(func(n): return n.get_script() == Dlg)
	_ok(dl.size() == 1, "viñeta abierta en el HUD")
	if dl.size() == 1:
		dl[0].terminar()
	await process_frame
	_ok(not p.en_pausa and p.ev_mapa.arcana >= 25, "al terminar: sigue la partida y da arcana")
	_ok(bool(H.t().vecinos.get("bardo", false)) and "bardo" in H.vecinos(), "el Bardo se muda a la Torre")
	# encanto de un Jinete
	var e = J.aparecer_jefe(p, "isa", p.jugador.position + Vector2(200, 0))
	e.d["final"] = true
	p.jefe_actual = e
	e.vida = e.vida_max * 0.5
	_ok(not H.intentar_encanto(e), "no se encanta con mucha vida")
	e.vida = e.vida_max * 0.1
	_ok(H.intentar_encanto(e), "se encanta con poca vida")
	p.encantar_jinete(e)
	await process_frame
	dl = p.hud.get_children().filter(func(n): return n.get_script() == Dlg)
	_ok(dl.size() >= 1 and e.vivo, "dice sus líneas antes de irse")
	for x in dl: x.terminar()
	await process_frame
	_ok(not e.vivo and bool(H.t().encantados.get("isa", false)) and p.victoria, "Isa encantada: se une y la partida se gana")
	for x in p.hud.get_children():
		if x.get_script() == Dlg: x.terminar()
	p.queue_free()
	await process_frame
	# piezas del Batel con los jefes de evento
	p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	var ev = J.aparecer_jefe(p, "lanudo", p.jugador.position + Vector2(200, 0))
	ev._aguante = 1e12
	ev.herir(ev.vida_max * 10.0, Vector2.ZERO, "", false)
	_ok(H.piezas() == 1 and bool(H.t().piezas.get("imperium", false)), "pieza del Batel de la región")
	p.queue_free()
	await process_frame
	# misiones
	D.progreso["partidas"] = 1
	H.revisar_misiones()
	_ok(H.misiones_hechas() >= 3, "misiones cumplidas (%d)" % H.misiones_hechas())
	_ok(H.revisar_misiones().is_empty(), "no se cobran dos veces")
	# final: el Dios exiliado
	for k in ["orion", "kolanna", "talia"]:
		H.t().encantados[k] = true
	for r in ["fell", "wastes", "barrenSea"]:
		H.t().piezas[r] = true
	_ok(H.listo_final_bueno(), "listo para el final bueno")
	D.progreso["alma"] = true
	D.progreso["modo_caos"] = "oculus"
	O.v["cinematicas_una_vez"] = false
	p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 4: await process_frame
	dl = p.hud.get_children().filter(func(n): return n.get_script() == Dlg)
	_ok(dl.size() == 1, "cinemática del Oculus al empezar")
	for x in dl: x.terminar()
	await process_frame
	p.jugador.vida_max = 1e9
	p.jugador.vida = 1e9
	var fin: Dictionary = {}
	for j in D.jefes:
		if bool(j.get("final", false)): fin = j
	var dios = p.aparecer(str(fin.base), p.jugador.position + Vector2(300, 0), fin)
	p.jefe_actual = dios
	dios._aguante = 1e12
	dios.herir(dios.vida_max * 10.0, Vector2.ZERO, "", false)
	await process_frame
	_ok(p.final_historia == "bueno", "final bueno (%s)" % p.final_historia)
	dl = p.hud.get_children().filter(func(n): return n.get_script() == Dlg)
	_ok(dl.size() == 1, "cinemática del final")
	for x in dl: x.terminar()
	await process_frame
	var fins = p.hud.get_children().filter(func(n): return n.get_script() == load("res://scripts/ui/fin.gd"))
	_ok(fins.size() == 1, "tras la cinemática, la pantalla final")
	p.queue_free()
	await process_frame
	H.t().encantados.erase("talia")
	_ok(not H.listo_final_bueno(), "sin Talia, final malo")
	# la Torre: habitantes, hablar e historia
	var tu = load("res://scripts/ui/torre_ui.gd").new()
	root.add_child(tu)
	for i in 3: await process_frame
	tu._hablar("hilda")
	await process_frame
	dl = tu.get_children().filter(func(n): return n.get_script() == Dlg)
	_ok(dl.size() == 1, "hablar con Hilda en la Torre")
	for x in dl: x.terminar()
	tu._hablar("voidskimmer")
	tu._hablar("isa")
	tu._ver_historia()
	await process_frame
	if DisplayServer.get_name() != "headless":
		root.get_viewport().get_texture().get_image().save_png("/tmp/historia_torre.png")
	tu.queue_free()
	D.progreso = real
	O.v["reloj_caos"] = true
	Engine.remove_meta("torre_prueba")
	print("HISTORIA OK" if fallos == 0 else "HISTORIA FALLOS=%d" % fallos)
	quit()
