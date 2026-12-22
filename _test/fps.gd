extends SceneTree
const Comun := preload("res://_test/bot_comun.gd")
## Medida de cuadros reales (con dibujo): el bot juega acelerado hasta el minuto M y luego se miden N cuadros
## dejando que el motor procese y dibuje. Muestra el tiempo de cuadro, el de los scripts, las llamadas de dibujo,
## los objetos dibujados y los nodos. Uso (con xvfb): -- [minuto] [cuadros] [region=..] [sin=entidades,hud,decor,...]
func _initialize():
	await process_frame
	var D = root.get_node("Datos")
	D.sin_guardar = true
	root.get_node("Opciones").v["npc_mapa"] = false
	var args := OS.get_cmdline_user_args()
	var minuto := float(args[0]) if args.size() > 0 else 15.0
	var cuadros := int(args[1]) if args.size() > 1 else 300
	var sin: Array = []
	for a in args:
		if str(a).begins_with("region="):
			D.region = str(a).substr(7)
		if str(a).begins_with("sin="):
			sin = str(a).substr(4).split(",")
	var p: Node2D = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	await process_frame
	p.set_process(false)
	var i := 0
	while p.tiempo < minuto * 60.0 and not p.terminada:
		i += 1
		p.jugador.vida = p.jugador.vida_max
		Comun.turno(p)
		var cerca = p.enemigo_cercano(p.jugador.position, 220)
		var dir := Vector2(cos(i * 0.004), sin(i * 0.004))
		if cerca:
			dir = (dir + (p.jugador.position - cerca.position).normalized() * 1.5).normalized()
		p.entrada_tactil = Comun.rumbo(p, dir)
		p._process(1.0 / 30.0)
		if i % 300 == 0:
			await process_frame
	p.set_process(true)
	for k in sin:
		var n = p.get(k) if p.get(k) is Node else p.get_node_or_null(k)
		if n is CanvasItem:
			n.visible = false
		elif n is CanvasLayer:
			n.visible = false
	for k in 30:
		p.jugador.vida = p.jugador.vida_max
		Comun.turno(p)
		await process_frame
	var tot := {"cuadro": 0.0, "proceso": 0.0, "llamadas": 0.0, "objetos": 0.0, "primitivas": 0.0, "partida": 0.0, "hud": 0.0}
	var manual := args.has("partes")
	if manual:
		p.set_process(false)
		p.hud.set_process(false)
	var peor := 0.0
	var t_prev := Time.get_ticks_usec()
	for k in cuadros:
		p.jugador.vida = p.jugador.vida_max
		Comun.turno(p)
		p.entrada_tactil = Comun.rumbo(p, Vector2(cos(k * 0.02), sin(k * 0.02)))
		if manual:
			var a := Time.get_ticks_usec()
			p._process(1.0 / 60.0)
			var b := Time.get_ticks_usec()
			p.hud._process(1.0 / 60.0)
			tot.partida += (b - a) / 1000.0
			tot.hud += (Time.get_ticks_usec() - b) / 1000.0
		await process_frame
		var now := Time.get_ticks_usec()
		var c := (now - t_prev) / 1000.0
		t_prev = now
		peor = maxf(peor, c)
		tot.cuadro += c
		tot.proceso += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		tot.llamadas += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		tot.objetos += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		tot.primitivas += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	for k in tot:
		tot[k] /= cuadros

	print("FPS min=%.0f enemigos=%d balas=%d gemas=%d zonas=%d nodos=%d sin=%s" % [minuto, p.enemigos.size(), p.balas.size(), p.gemas.size(), p.zonas.size(), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), str(sin)])
	print("FPS cuadro=%.2fms (peor %.1f) proceso=%.2fms partida=%.2fms hud=%.2fms llamadas=%.0f objetos=%.0f primitivas=%.0f" % [tot.cuadro, peor, tot.proceso, tot.partida, tot.hud, tot.llamadas, tot.objetos, tot.primitivas])
	quit()
