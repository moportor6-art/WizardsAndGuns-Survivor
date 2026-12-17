extends SceneTree
## Capturas de una partida con el bot. Uso:
## xvfb-run godot --rendering-driver opengl3 --resolution 1280x720 --script res://_test/captura.gd -- <seg> <salida.png> [menu|mejora|pausa|inmortal]
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seg := float(args[0]) if args.size() > 0 else 60.0
	var salida := args[1] if args.size() > 1 else "/tmp/cap.png"
	await process_frame
	root.get_node("Datos").sin_guardar = true
	root.get_node("Opciones").v["buscar_al_iniciar"] = false
	if args.has("menu"):
		change_scene_to_file("res://escenas/menu.tscn")
		for i in 30: await process_frame
		root.get_viewport().get_texture().get_image().save_png(salida)
		quit(); return
	var p: Node2D = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	await process_frame
	var i := 0
	while p.tiempo < seg and not p.terminada:
		i += 1
		if args.has("inmortal"):
			p.jugador.vida = p.jugador.vida_max
		if p.en_pausa and not (args.has("mejora") and p.tiempo > seg - 5):
			for c in p.hud.get_children():
				if c.has_signal("elegido"):
					var mejor = c.opciones[0]
					var orden := ["subir", "arma", "bala", "recamara", "arma_nueva", "subir_polvora", "polvora", "pasiva", "rango", "curar"]
					for o in c.opciones:
						if orden.find(o.tipo) < orden.find(mejor.tipo):
							mejor = o
					c.elegido.emit(mejor); break
		var cerca = p.enemigo_cercano(p.jugador.position, 200)
		var dir := Vector2(cos(i * 0.004), sin(i * 0.004))
		if cerca:
			dir = (dir + (p.jugador.position - cerca.position).normalized() * 1.5).normalized()
		p.entrada_tactil = dir * 0.8
		p._process(1.0 / 30.0)
		if i % 60 == 0:
			await process_frame
	p.entrada_tactil = Vector2.ZERO
	if args.has("pausa"):
		p.hud.abrir_pausa()
	if args.has("editor"):
		p.hud.abrir_pausa()
		p.hud.abrir_editor()
	if args.has("tambor"):
		p.hud.abrir_editor_tambor()
	if args.has("opciones"):
		p.hud.abrir_pausa()
		p.hud._opciones()
	for k in 8:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(salida)
	quit()
