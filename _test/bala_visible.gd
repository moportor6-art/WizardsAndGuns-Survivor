extends SceneTree
## 1.0.1: las balas del jugador deben verse. Dispara balas de varias familias y mide cuántos píxeles cambian donde están.
## xvfb-run godot --rendering-driver opengl3 --resolution 720x1280 --script res://_test/bala_visible.gd -- [estilo] [salida.png]
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var estilo := args[0] if args.size() > 0 else "original"
	var salida := args[1] if args.size() > 1 else ""
	await process_frame
	root.get_node("Datos").sin_guardar = true
	var O = root.get_node("Opciones")
	O.v["buscar_al_iniciar"] = false
	O.v["estilo_efectos"] = estilo
	var p: Node2D = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 20: await process_frame
	for e in p.enemigos.duplicate():
		e.vivo = false
		e.visible = false
	p.set_process(false)   # sin enemigos ni disparos automáticos: solo nuestras balas
	var vp := root.get_viewport()
	var cam_c: Vector2 = vp.get_camera_2d().get_screen_center_position()
	var ok := true
	for fam in ["damage-1", "fire-1", "cold-1", "lightning-1", "poison-1"]:
		p.balas.clear()
		p.capa.queue_redraw(); p.efx.capa_suma.queue_redraw()
		for k in 3: await process_frame
		var antes := vp.get_texture().get_image()
		var pos := cam_c + Vector2(120, -150)
		p.bal.disparar(pos, Vector2.RIGHT, fam if root.get_node("Datos").balas.has(fam) else "damage-1", {})
		for b in p.balas:
			b.vel = Vector2.RIGHT * 0.001   # quieta para la foto
		p.capa.queue_redraw(); p.efx.capa_suma.queue_redraw()
		for k in 3: await process_frame
		var despues := vp.get_texture().get_image()
		var xf := vp.get_canvas_transform()
		var sp: Vector2 = xf * pos
		var n := 0
		for y in range(int(sp.y) - 30, int(sp.y) + 30):
			for x in range(int(sp.x) - 60, int(sp.x) + 30):
				if x < 0 or y < 0 or x >= antes.get_width() or y >= antes.get_height():
					continue
				var a := antes.get_pixel(x, y); var d := despues.get_pixel(x, y)
				if absf(a.r - d.r) + absf(a.g - d.g) + absf(a.b - d.b) > 0.25:
					n += 1
		print("%s %s: %d píxeles" % [estilo, fam, n])
		ok = ok and n >= 40
		if salida != "" and fam == "damage-1":
			despues.get_region(Rect2i(int(sp.x) - 120, int(sp.y) - 80, 240, 160)).save_png(salida)
	print("BALA_VISIBLE OK" if ok else "BALA_VISIBLE FALLO")
	quit()
