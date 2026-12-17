extends SceneTree
## 0.10.3: progresión por orden, aguante de los jefes y economía.
## - guardado nuevo: solo el Imperium y ★; ganar abre la región siguiente y la dificultad siguiente;
## - guardados viejos (sin "ganadas") no pierden lo que jugaban; el modo libre lo abre todo;
## - un jefe golpeado sin parar pierde como mucho su vida en balance "jefes.seg" (+ la reserva);
## - el oro sale con los decimales acumulados (sin perder nada).
## Con "captura" guarda la ventana de región en /tmp/region_<ancho>.png (necesita pantalla).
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
	O.v["buscar_al_iniciar"] = false
	O.v["modo_libre"] = false
	var P = load("res://scripts/core/progresion.gd")
	var orden: Array = D.orden_regiones
	var guardado: Dictionary = D.progreso.duplicate(true)
	# guardado nuevo
	D.progreso = D.PROGRESO_NUEVO.duplicate(true)
	_ok(P.region_abierta(orden[0]) and not P.region_abierta(orden[1]), "nuevo: solo la primera región")
	_ok(P.dificultad_max(orden[0]) == 1, "nuevo: solo ★")
	var ab: Array = P.ganar(orden[0], 1)
	_ok(P.region_abierta(orden[1]) and not P.region_abierta(orden[2]), "ganar la 1 abre la 2 (y no la 3)")
	_ok(P.dificultad_max(orden[0]) == 2 and P.dificultad_max(orden[1]) == 1, "ganar ★ abre ★★ solo allí")
	_ok(ab.size() == 2, "aviso de lo abierto: %s" % [ab])
	P.ganar(orden[0], 5)
	_ok(P.dificultad_max(orden[0]) == 5, "★★★★★ es el tope")
	_ok(P.ganar(orden[0], 2).is_empty(), "ganar una dificultad baja no abre nada")
	# guardado viejo
	D.progreso = D.PROGRESO_NUEVO.duplicate(true)
	D.progreso.merge({"victorias": 3, "region": orden[1], "dificultad": 3}, true)
	_ok(P.region_abierta(orden[2]) and not P.region_abierta(orden[3]), "viejo: sigue abierta la región siguiente a la última jugada")
	_ok(P.dificultad_max(orden[1]) == 4 and P.dificultad_max(orden[0]) == 2, "viejo: dificultades %d/%d" % [P.dificultad_max(orden[0]), P.dificultad_max(orden[1])])
	D.progreso = D.PROGRESO_NUEVO.duplicate(true)
	D.progreso.merge({"partidas": 5, "region": orden[2]}, true)
	_ok(not P.region_abierta(orden[1]), "viejo sin victorias: empieza en la primera")
	# modo libre
	O.v["modo_libre"] = true
	_ok(P.region_abierta(orden[3]) and P.dificultad_max(orden[3]) == 5, "modo libre lo abre todo")
	O.v["modo_libre"] = false
	# ventana de región: en un guardado nuevo las demás regiones salen cerradas
	D.progreso = D.PROGRESO_NUEVO.duplicate(true)
	var menu: Node = load("res://escenas/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu._jugar()
	for i in 3: await process_frame
	var cerradas := 0
	var estrellas := 0
	for b in menu.find_children("*", "Button", true, false):
		if b.disabled and "cerrada" in b.text: cerradas += 1
		if b.text.begins_with("★") and not b.disabled: estrellas += 1
	_ok(cerradas == orden.size() - 1, "ventana: %d regiones cerradas" % cerradas)
	_ok(estrellas == 1, "ventana: %d dificultades abiertas" % estrellas)
	if OS.get_cmdline_user_args().has("captura"):
		P.ganar(orden[0], 2)
		menu.queue_free()
		menu = load("res://escenas/menu.tscn").instantiate()
		root.add_child(menu)
		await process_frame
		menu._jugar()
		for i in 4: await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/region_%d.png" % root.get_viewport().get_visible_rect().size.x)
	menu.queue_free()
	await process_frame
	# aguante de los jefes
	var pt: Node = load("res://escenas/partida.tscn").instantiate()
	root.add_child(pt)
	await process_frame
	pt.en_pausa = true
	var jd: Dictionary = {}
	for x in D.jefes:
		if not bool(x.get("minijefe", false)): jd = x; break   # 0.18: los minijefes son élites, no jefes
	var e = pt.aparecer(str(jd.base), pt.jugador.position + Vector2(300, 0), jd)
	_ok(e != null and e.jefe, "aparece el jefe")
	if e:
		var seg := float(D.b("jefes", "seg", 30.0))
		var t := 0.0
		while t < 5.0 and e.vivo:
			e.paso(1.0 / 30.0)
			e.herir(e.vida_max * 0.01, Vector2.ZERO, "", false)
			t += 1.0 / 30.0
		var perdida: float = 1.0 - e.vida / e.vida_max
		var tope := (5.0 + float(D.b("jefes", "reserva", 3.0))) / seg
		var limite := tope + 1.5 * float(D.b("jefes", "exceso", 0.1)) + 0.02   # 150 golpes del 1 %
		_ok(e.vivo and perdida <= limite, "jefe: perdió %.0f %% en 5 s (límite %.0f %%)" % [perdida * 100, limite * 100])
		print("jefe: perdió %.0f %% en 5 s con golpes del 1 %% de su vida en cada cuadro (sin tope moriría en 3,3 s)" % [perdida * 100])
		# un enemigo normal no tiene aguante
		var n = pt.aparecer(str(D.oleadas[0].tipos.keys()[0]), pt.jugador.position + Vector2(-300, 0))
		n.herir(n.vida_max * 2.0, Vector2.ZERO, "", false)
		_ok(not n.vivo, "enemigo normal sin aguante")
	# oro con decimales acumulados
	var previas := 0
	for g in pt.gemas:
		if int(g[2]) == 1: previas += int(g[1])
	pt._oro_resto = 0.0
	var antes := float(D.b("economia", "prob_oro", 0.3))
	D.balance["economia"]["prob_oro"] = 1.0
	var n2 = null
	for i in 10:
		n2 = pt.aparecer(str(D.oleadas[0].tipos.keys()[0]), pt.jugador.position + Vector2(-300, 40))
		pt.al_morir(n2)
	var monedas := 0
	for g in pt.gemas:
		if int(g[2]) == 1: monedas += int(g[1])
	D.balance["economia"]["prob_oro"] = antes
	monedas -= previas
	var esperado := 10.0 * float(D.enemigos[str(D.oleadas[0].tipos.keys()[0])].get("oro", 1)) * float(D.b("economia", "mult_oro", 1.0))
	_ok(absf(monedas + pt._oro_resto - esperado) < 0.01, "oro: %d + %.2f de resto, esperado %.2f" % [monedas, pt._oro_resto, esperado])
	D.progreso = guardado
	print("PROGRESION OK" if fallos == 0 else "PROGRESION FALLOS=%d" % fallos)
	quit()
