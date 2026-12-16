extends SceneTree
## Perfil por partes del cuadro de la partida con 220 enemigos y cientos de balas.
func _initialize():
	await process_frame
	root.get_node("Datos").sin_guardar = true
	var p: Node2D = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	await process_frame
	var j = p.jugador
	j.poner_arma(5)
	j.armas[0].recamaras = []
	for id in ["damage-5", "fire-5", "spark-5", "poison-5", "cold-5", "force-5"]:
		j.armas[0].recamaras.append({"bala": id, "polvoras": []})
	p.tiempo = 720
	var t := {}
	for i in 600:
		j.vida = j.vida_max
		p.en_pausa = false; p.mejoras_pendientes = 0
		while p.enemigos.size() < 220:
			p.aparecer(["mecana", "aojato", "saqueador", "cabricornio"][randi() % 4], j.position + Vector2(randf_range(150, 700), 0).rotated(randf() * TAU))
		for k in 12:
			p.disparar_bala(j.position, Vector2.RIGHT.rotated(randf() * TAU), "damage-5", j.arma)
		var pasos := {
			"jugador": func(): j.paso(1.0/60, Vector2(0.3, 0)),
			"grid": func(): p._rehacer_grid(),
			"separar": func(): p._separar(1.0/60),
			"enemigos": func():
				for e in p.enemigos:
					if not e.quitado: e.paso(1.0/60),
			"balas": func(): p._mover_balas(1.0/60),
			"balasE": func(): p._mover_balas_enemigas(1.0/60),
			"zonas": func(): p._mover_zonas(1.0/60),
			"gemas": func(): p._gemas(1.0/60),
			"efimeros": func(): p._efimeros(1.0/60),
		}
		for k in pasos:
			var t0 := Time.get_ticks_usec()
			pasos[k].call()
			t[k] = t.get(k, 0) + Time.get_ticks_usec() - t0
		p.enemigos = p.enemigos.filter(func(x): return not x.quitado)
	for k in t:
		print("%-9s %.3f ms" % [k, t[k] / 600.0 / 1000.0])
	print("gemas ", p.gemas.size(), " zonas ", p.zonas.size(), " numeros ", p.numeros.size(), " balas ", p.balas.size())
	quit()
