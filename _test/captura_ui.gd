extends SceneTree
## Captura de una pantalla de interfaz. Uso:
## xvfb-run godot --rendering-driver opengl3 --script res://_test/captura_ui.gd -- <investigacion|armero|partida> <salida.png> <ancho>x<alto>
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	await process_frame
	var tam := a[2].split("x")
	root.size = Vector2i(int(tam[0]), int(tam[1]))
	root.get_node("Datos").sin_guardar = true
	root.get_node("Opciones").v["buscar_al_iniciar"] = false
	var D = root.get_node("Datos")
	D.progreso.arcana = 340
	match a[0]:
		"investigacion":
			change_scene_to_file("res://escenas/menu.tscn")
			for i in 5: await process_frame
			current_scene.add_child(load("res://scripts/ui/investigacion.gd").new())
		"armero", "partida":
			change_scene_to_file("res://escenas/partida.tscn")
			for i in 5: await process_frame
			var p = current_scene
			p.oro = 500
			if a[0] == "armero":
				p.abrir_armero()
			else:
				p.jugador.pociones = ["healing-2", "coffee-1"]
				p.hud.refrescar_pociones()
				p._process(0.016)
	for i in 30: await process_frame
	root.get_viewport().get_texture().get_image().save_png(a[1])
	quit()
