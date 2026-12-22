extends SceneTree
const Comun := preload("res://_test/bot_comun.gd")
## Capturas de una partida con el bot. Uso:
## xvfb-run godot --rendering-driver opengl3 --resolution 1280x720 --script res://_test/captura.gd -- <seg> <salida.png> [menu|mejora|pausa|inmortal]
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:   # 0.8: region=fell | wastes | barrenSea (por defecto, el Imperium)
		if str(a).begins_with("region="):
			root.get_node("Datos").region = str(a).substr(7)
	var seg := float(args[0]) if args.size() > 0 else 60.0
	var salida := args[1] if args.size() > 1 else "/tmp/cap.png"
	await process_frame
	root.get_node("Datos").sin_guardar = true
	root.get_node("Opciones").v["buscar_al_iniciar"] = false
	if args.has("guia"):   # 1.0.4: captura con la guía de misión y materiales
		root.get_node("Opciones").v["guia"] = true
		var Hi = load("res://scripts/core/historia.gd")
		Hi.t().encargos["hilda_chatarra"] = {"aceptado": true}; load("res://scripts/core/torre.gd").t().recursos["hierro"] = 0
	if args.has("investigacion"):
		# 0.5: pantalla de investigación con parte del árbol de fuego investigado
		var D = root.get_node("Datos")
		D.progreso.arcana = 2400
		var fuego: Dictionary = D.investigacion.arboles[1]
		for k in 4:
			D.progreso.arcana += 1000
			D.investigar(fuego, D.nodo(fuego, 0))
		D.investigar(fuego, D.nodo(fuego, 1))
		D.investigar(fuego, D.nodo(fuego, 9))
		change_scene_to_file("res://escenas/menu.tscn")
		for i in 10: await process_frame
		current_scene._investigacion()
		for i in 5: await process_frame
		var ui = current_scene.get_child(current_scene.get_child_count() - 1)
		ui._elegir_arbol(1)
		ui.nodo_sel = D.nodo(fuego, 1)
		ui._refrescar()
		for i in 20: await process_frame
		root.get_viewport().get_texture().get_image().save_png(salida)
		quit(); return
	if args.has("menu"):
		change_scene_to_file("res://escenas/menu.tscn")
		for i in 30: await process_frame
		root.get_viewport().get_texture().get_image().save_png(salida)
		quit(); return
	for a in args:   # 1.0.12: pj=reaper (crossover)
		if str(a).begins_with("pj="):
			var cr: Dictionary = root.get_node("Datos").progreso.get("cruce", {})
			cr[str(a).substr(3)] = true
			root.get_node("Datos").progreso["cruce"] = cr
			root.get_node("Datos").progreso["personaje"] = str(a).substr(3)
	for a in args:   # 0.25: modo=sinfin | heraldo | oculus
		if str(a).begins_with("modo="):
			root.get_node("Datos").progreso["victorias"] = maxi(1, int(root.get_node("Datos").progreso.get("victorias", 0)))
			root.get_node("Datos").progreso["alma"] = true
			root.get_node("Datos").progreso["modo_caos"] = str(a).substr(5)
	var p: Node2D = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	await process_frame
	var i := 0
	while p.tiempo < seg and not p.terminada:
		i += 1
		if args.has("inmortal"):
			p.jugador.vida = p.jugador.vida_max
		if not (args.has("mejora") and p.tiempo > seg - 5):
			Comun.turno(p)
		var cerca = p.enemigo_cercano(p.jugador.position, 200)
		var dir := Vector2(cos(i * 0.004), sin(i * 0.004))
		if cerca:
			dir = (dir + (p.jugador.position - cerca.position).normalized() * 1.5).normalized()
		p.entrada_tactil = dir * 0.8
		p._process(1.0 / 30.0)
		if i % 60 == 0:
			await process_frame
	p.entrada_tactil = Vector2.ZERO
	if args.has("tienda"):
		p.oro = 600
		p.obj.llegar_armero()
		p.obj.armero.fuera = false
		p.en_pausa = false
		p.hud.abrir_tienda()
	if args.has("cofre"):
		p.en_pausa = false
		p.obj.poner_cofre(p.jugador.position, "hierro")
		p.obj.paso(0.0)
	if args.has("jefe"):
		p.hud.jefe(p.enemigos[0] if not p.enemigos.is_empty() else null)
	if args.has("noche"):   # 0.25: la noche (tinte y HUD sin teñir)
		p.tiempo = float(root.get_node("Datos").b("noche", "dia_seg", 240)) + 30.0
		for k in 20:
			p.dia.paso(0.5)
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
