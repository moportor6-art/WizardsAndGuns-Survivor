extends SceneTree
const Comun := preload("res://_test/bot_comun.gd")
## Bot de pruebas: juega una partida acelerada (cuadros reales de 1/30 s) moviéndose en círculos y eligiendo mejoras.
## Uso: godot --headless --script res://_test/bot.gd -- [minutos] [inmortal]
func _initialize():
	await process_frame
	root.get_node("Datos").sin_guardar = true
	var args := OS.get_cmdline_user_args()
	for a in args:   # 0.8: region=fell | wastes | barrenSea (por defecto, el Imperium)
		if str(a).begins_with("region="):
			root.get_node("Datos").region = str(a).substr(7)
		if str(a).begins_with("dif="):   # 0.10.3: dificultad 1..5
			root.get_node("Datos").dificultad = int(str(a).substr(4))
	if args.has("sinfin"):   # 0.24: Modo Sin Fin (sin guardar)
		root.get_node("Datos").sin_guardar = true
		root.get_node("Datos").progreso["victorias"] = maxi(1, int(root.get_node("Datos").progreso.get("victorias", 0)))
		root.get_node("Datos").progreso["modo_caos"] = "sinfin"
	if args.has("sin_npc"):   # 0.20: sin NPC del mapa
		root.get_node("Opciones").v["npc_mapa"] = false
	var minutos := float(args[0]) if args.size() > 0 else 31.0
	var inmortal := args.has("inmortal")
	var p: Node2D = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	await process_frame
	var t0 := Time.get_ticks_msec()
	var i := 0
	var ultimo_min := -1
	var jefes := {}
	while p.tiempo < minutos * 60.0 and not p.terminada:
		i += 1
		if inmortal:
			p.jugador.vida = p.jugador.vida_max
		Comun.turno(p)
		# huye de lo más cercano y orbita
		var cerca = p.enemigo_cercano(p.jugador.position, 220)
		var dir := Vector2(cos(i * 0.004), sin(i * 0.004))
		if cerca:
			dir = (dir + (p.jugador.position - cerca.position).normalized() * 1.5).normalized()
		# esquiva un poco las balas que vienen (como un jugador normal, no perfecto)
		for b in p.balas_enemigas:
			if not b.bomba and b.pos.distance_to(p.jugador.position) < 120 and randf() < 0.5:
				dir = (dir + b.vel.normalized().orthogonal()).normalized()
				break
		p.entrada_tactil = Comun.rumbo(p, dir)
		p._process(1.0 / 30.0)
		for e in p.enemigos:
			if e.jefe and not jefes.has(e.id + str(e.d.get("minuto"))):
				jefes[e.id + str(e.d.get("minuto"))] = [p.tiempo, -1.0, str(e.d.get("nombre"))]
		for k in jefes:
			if jefes[k][1] < 0:
				var vivo := false
				for e in p.enemigos:
					if e.jefe and e.id + str(e.d.get("minuto")) == k and e.vivo:
						vivo = true
				if not vivo:
					jefes[k][1] = p.tiempo
		if int(p.minuto()) != ultimo_min:
			ultimo_min = int(p.minuto())
			var armas := ", ".join(p.jugador.armas.map(func(a): return "%s%d:%s" % [a.familia, a.nivel, "/".join(a.recamaras.map(func(c): return str(c.bala) + ("+" + "+".join(c.polvoras) if c.polvoras.size() > 0 else "")))]))
			print("min %d  nivel %d  vida %d/%d  enemigos %d  balas %d  bajas %d  armas [%s] mochila %d" % [ultimo_min, p.nivel, p.jugador.vida, p.jugador.vida_max, p.enemigos.size(), p.balas.size(), p.bajas, armas, p.jugador.mochila.size()])
		if i % 200 == 0:
			await process_frame
	for k in jefes:
		print("JEFE %s aparece %.0fs muere %s" % [jefes[k][2], jefes[k][0], ("%.0fs (dura %.0fs)" % [jefes[k][1], jefes[k][1] - jefes[k][0]]) if jefes[k][1] >= 0 else "no"])
	print("DANO ", p.registro_dano)
	print("FIN tiempo=%.0f victoria=%s muerto=%s nivel=%d bajas=%d oro=%d arcana=%d real=%.1fs%s" % [p.tiempo, p.victoria, not p.jugador.vivo, p.nivel, p.bajas, p.oro, p.arcana, (Time.get_ticks_msec() - t0) / 1000.0, (" oleada=%d" % p.sinfin.oleada) if p.sinfin else ""])
	quit()
