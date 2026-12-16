extends SceneTree
## Prueba de estrés: 220 enemigos, tambor de 6 recámaras con balas de nivel V y miles de balas.
## Mide el tiempo medio de un cuadro de la partida (CPU, sin dibujar). Uso: -- [tope_balas]
func _initialize():
	await process_frame
	root.get_node("Datos").sin_guardar = true
	var args := OS.get_cmdline_user_args()
	var tope := int(args[0]) if args.size() > 0 else 900
	root.get_node("Opciones").v["tope_proyectiles"] = tope
	root.get_node("Datos").balance["mundo"]["tope_proyectiles"] = tope
	var p: Node2D = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	await process_frame
	var j = p.jugador
	j.poner_arma(5)
	j.armas[0].recamaras = []
	for id in ["damage-5", "fire-5", "spark-5", "poison-5", "cold-5", "force-5"]:
		j.armas[0].recamaras.append({"bala": id, "polvoras": []})
	j.pasivas["cadencia"] = 5
	p.tiempo = 60 * 12
	var total := 0
	var maximo := 0
	var cuadros := 0
	var max_balas := 0
	for i in 900:
		j.vida = j.vida_max
		if p.en_pausa:
			p.mejoras_pendientes = 0
			p.en_pausa = false
			for c in p.hud.get_children():
				if c.has_signal("elegido"): c.queue_free()
		while p.enemigos.size() < 220:
			p.aparecer(["mecana", "aojato", "saqueador", "cabricornio"][randi() % 4], j.position + Vector2(randf_range(150, 700), 0).rotated(randf() * TAU))
		# ráfaga extra para llenar la pantalla de balas
		for k in 12:
			p.disparar_bala(j.position, Vector2.RIGHT.rotated(randf() * TAU), "damage-5", j.arma)
		p.entrada_tactil = Vector2(cos(i * 0.01), sin(i * 0.01)) * 0.5
		var t0 := Time.get_ticks_usec()
		p._process(1.0 / 60.0)
		var t := Time.get_ticks_usec() - t0
		if i > 100:
			total += t; cuadros += 1; maximo = maxi(maximo, t)
		max_balas = maxi(max_balas, p.balas.size())
		if i % 100 == 0:
			await process_frame
	print("ESTRES tope=%d enemigos=%d balas_max=%d cuadro_medio=%.2fms peor=%.2fms" % [tope, p.enemigos.size(), max_balas, total / 1000.0 / cuadros, maximo / 1000.0])
	quit()
