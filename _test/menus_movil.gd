extends SceneTree
## 0.10 (de MagicCraft Survivors 2.1.6): ningún menú se sale de la pantalla del móvil, en vertical, horizontal y PC.
## Revisa el menú, la ventana de región, investigación, opciones (cada pestaña) y en partida: HUD, mejora, pausa,
## tienda, editor del tambor y editor de HUD. También que el cronómetro cae dentro de la ventana del reloj.
var malos: Array = []

func _initialize() -> void:
	await process_frame
	var D = root.get_node("Datos")
	D.sin_guardar = true
	root.get_node("Opciones").v["buscar_al_iniciar"] = false
	for tam in [Vector2i(720, 1560), Vector2i(1560, 720), Vector2i(1280, 720)]:
		root.size = tam
		root.content_scale_size = Vector2i(720, 1280) if tam.y > tam.x else Vector2i(1280, 720)
		for i in 3: await process_frame
		var menu: Node = load("res://escenas/menu.tscn").instantiate()
		root.add_child(menu)
		for i in 4: await process_frame
		_revisar(menu, "menú", tam)
		menu._jugar()
		for i in 3: await process_frame
		_revisar(menu, "región", tam)
		for n in menu.get_children():
			if n is Control and n.mouse_filter == Control.MOUSE_FILTER_STOP and n.get_child_count() > 1:
				n.queue_free()
		await process_frame
		menu._opciones()
		for i in 4: await process_frame
		for tc in menu.find_children("*", "TabContainer", true, false):
			for t in tc.get_tab_count():
				tc.current_tab = t
				for i in 3: await process_frame
				_revisar(menu, "opciones/%s" % tc.get_tab_title(t), tam)
		menu.queue_free()
		await process_frame
		var pt: Node = load("res://escenas/partida.tscn").instantiate()
		root.add_child(pt)
		for i in 6: await process_frame
		_revisar(pt.hud, "hud", tam)
		# cronómetro dentro de la ventana del reloj
		var rel: Control = pt.hud.bloques["reloj"]
		var cro: Control = pt.hud.bloques["cronometro"]
		var r_rel := Rect2(rel.position, pt.hud.tam_bloque("reloj") * rel.scale)
		var r_cro := Rect2(cro.position, pt.hud.tam_bloque("cronometro") * cro.scale)
		if not r_rel.encloses(r_cro):
			malos.append("[%dx%d] el cronómetro se sale del reloj: %s fuera de %s" % [tam.x, tam.y, r_cro, r_rel])
		for paso in ["mejora", "pausa", "tienda", "tambor", "editor_hud"]:
			match paso:
				"mejora": pt._abrir_mejora()
				"pausa": pt.hud.abrir_pausa()
				"tienda": pt.hud.abrir_tienda()
				"tambor": pt.hud.abrir_editor_tambor()
				"editor_hud": pt.hud.abrir_editor()
			for i in 5: await process_frame
			_revisar(pt.hud, "partida/" + paso, tam)
			match paso:
				"editor_hud": pt.hud.editor._cerrar()
				"tambor":
					if pt.hud._ed_tambor: pt.hud._ed_tambor.queue_free(); pt.hud._ed_tambor = null
				"pausa": pt.hud.cerrar_pausa()
				_:
					for n in pt.hud.raiz.get_children() + pt.hud.get_children():
						if n is Control and n != pt.hud.raiz and (n.has_signal("elegido") or n.has_signal("cerrado")):
							n.queue_free()
			pt.en_pausa = false
			paused = false
			for i in 3: await process_frame
		pt.queue_free()
		await process_frame
	for m in malos:
		print("SE SALE ", m)
	print("MENUS MOVIL ", "OK" if malos.is_empty() else "FALLA (%d)" % malos.size())
	quit()

func _revisar(raiz: Node, nombre: String, tam: Vector2i) -> void:
	var vp := root.get_visible_rect().size
	var vistos := {}
	for c in raiz.find_children("*", "Control", true, false):
		var ctl := c as Control
		if not ctl.is_visible_in_tree() or ctl.size.x <= 0:
			continue
		var p := ctl.get_parent()
		var en_scroll_h := false
		while p and p != raiz:
			if p is ScrollContainer and (p as ScrollContainer).horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
				en_scroll_h = true
			p = p.get_parent()
		if en_scroll_h:
			continue
		var r := ctl.get_global_rect()
		if r.end.x > vp.x + 2.0 or r.position.x < -2.0:
			var txt := ""
			if "text" in ctl:
				txt = str(ctl.text).substr(0, 50)
			var clave := "%s %s %s" % [nombre, ctl.get_class(), txt]
			if vistos.has(clave):
				continue
			vistos[clave] = true
			malos.append("[%dx%d] %s: %s «%s» x %d..%d (pantalla %d)" % [tam.x, tam.y, nombre, ctl.get_class(), txt, int(r.position.x), int(r.end.x), int(vp.x)])
