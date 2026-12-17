extends SceneTree
## 0.10.2 (de MagicCraft 2.1.1): auditoría de visibilidad. Todo lo que el port enseña tiene imagen con píxeles visibles:
## 1) cada enemigo y jefe, en cada animación que usa (mover, atacar, morir...), cada fotograma no vacío;
## 2) cada objeto del mapa (cada variante), cada efecto de partículas (disparo, impacto, proyectil), cada icono de mapa;
## 3) en la partida de cada región, cada evento tiene algo que se ve en el mapa (cartel, falla, campamento, altar)
##    y cada enemigo aparece visible con su sprite;
## 4) cada familia de bala se dibuja (proyectil del original o círculo del Remaster).
## Con "hojas" guarda hojas de contacto en /tmp/vis_*.png para revisarlas a ojo.
var fallos := 0
var hojas := false

func _ok(c: bool, t: String) -> void:
	if not c:
		fallos += 1
		print("NO SE VE ", t)

func _visibles(img: Image, r: Rect2i, _umbral := 30) -> int:
	# área del rectángulo con píxeles no transparentes (get_used_rect va en C++: rápido)
	var u := img.get_region(r).get_used_rect()
	return u.size.x * u.size.y

func _initialize() -> void:
	await process_frame
	hojas = OS.get_cmdline_user_args().has("hojas")
	var D = root.get_node("Datos")
	D.sin_guardar = true
	root.get_node("Opciones").v["buscar_al_iniciar"] = false
	var muestra: Array = []
	# 1) enemigos: cada animación, cada fotograma
	var sprites := {}
	for id in D.enemigos:
		sprites[str(D.enemigos[id].sprite)] = id
	for sp in ["gunmancer", "gunmancer_smg", "gunmancer_shotgun", "gunmancer_rifle", "gunmancer_mortar", "gunmancer_minigun", "gunmancer_tommy"]:   # 0.11.2
		sprites[sp] = "jugador"
	var n_anim := 0
	for sp in sprites:
		var meta: Dictionary = D._json("res://assets/sprites/%s/meta.json" % sp)
		_ok(meta.get("anims", {}).size() > 0, "%s: sin animaciones" % sp)
		for an in meta.get("anims", {}):
			var h: Dictionary = D.hoja(sp, an)
			if h.is_empty() or h.tex == null:
				_ok(false, "%s/%s: sin textura" % [sp, an]); continue
			var img: Image = h.tex.get_image()
			if img.is_compressed(): img.decompress()
			n_anim += 1
			var vacios := 0
			for f in int(h.frames):
				var r := Rect2i((f % int(h.cols)) * int(h.w), (f / int(h.cols)) * int(h.h), int(h.w), int(h.h))
				if _visibles(img, r) < 40:
					vacios += 1
			# la animación de morir puede acabar desvaneciéndose
			_ok(vacios == 0 or (an == "morir" and _visibles(img, Rect2i(0, 0, int(h.w), int(h.h))) >= 40), "%s/%s: %d de %d fotogramas vacíos" % [sp, an, vacios, h.frames])
			if an in ["mover", "idle"] and muestra.size() < 200:
				muestra.append([sp, img.get_region(Rect2i(0, 0, int(h.w), int(h.h)))])
	print("enemigos: %d sprites, %d animaciones" % [sprites.size(), n_anim])
	# 2) objetos del mapa, efectos e iconos
	var n_obj := 0
	for k in D.mapas.objetos:
		for s in D.mapas.objetos[k].sprites:
			var tx: Texture2D = D.textura(str(s.png))
			_ok(tx != null, "objeto %s: no carga %s" % [k, s.png])
			if tx == null: continue
			var img: Image = tx.get_image()
			if img.is_compressed(): img.decompress()
			_ok(_visibles(img, Rect2i(Vector2i.ZERO, img.get_size())) > 60, "objeto %s (%s)" % [k, s.png])
			n_obj += 1
	var E: Dictionary = D._json("res://data/efectos.json")
	for k in E.get("efectos", {}):
		var d: Dictionary = E.efectos[k]
		var tx: Texture2D = D.textura(str(d.png))
		_ok(tx != null, "efecto %s: no carga %s" % [k, d.png])
		if tx == null: continue
		var img: Image = tx.get_image()
		if img.is_compressed(): img.decompress()
		_ok(_visibles(img, Rect2i(Vector2i.ZERO, img.get_size())) > 30, "efecto %s" % k)
	for ic in ["map-icon-bounty", "map-icon-world-fragment", "map-icon-chaos-rift", "map-icon-star", "map-icon-enemy-hard", "map-icon-chest", "map-icon-metal", "map-icon-chaos-boss", "map-icon-player1", "map-icon-chest-wood", "map-icon-chest-iron", "map-icon-chest-stone", "map-icon-young-joshua"]:
		_ok(load("res://scripts/ui/estilo.gd").tex(ic) != null, "icono " + ic)
	print("objetos: %d sprites · efectos: %d" % [n_obj, E.get("efectos", {}).size()])
	# 3) en la partida: eventos con algo visible y enemigos visibles
	for reg in D.orden_regiones:
		D.region = reg
		var p = load("res://escenas/partida.tscn").instantiate()
		root.add_child(p)
		await process_frame
		p.en_pausa = true
		var m = p.mapa
		for tp in ["recompensa", "fragmento", "falla", "altar"]:
			var ev := _buscar(m, tp)
			if ev.is_empty():
				_ok(tp == "altar", "%s: no hay %s cerca" % [reg, tp]); continue
			p.jugador.position = ev.pos + Vector2(2000, 0)
			m.cargar_todo_cerca()
			p.jugador.position = ev.pos + Vector2(400, 0)
			m.cargar_todo_cerca()
			p.ev_mapa.paso(0.016)
			var visibles := 0
			for n in p.entidades.get_children():
				if n is Sprite2D and n.visible and n.texture != null and (n as Sprite2D).position.distance_to(ev.pos) < 260:
					visibles += 1
			_ok(visibles > 0, "%s: el evento %s no tiene nada visible" % [reg, tp])
		# enemigos de la región visibles con su sprite
		var vistos := 0
		var tipos := {}
		for o in D.oleadas:
			for t in o.tipos: tipos[t] = 1
		for j in D.jefes: tipos[str(j.get("id", j.get("base", "")))] = 1
		for t in tipos:
			if true:
				var e = p.aparecer(str(t), p.jugador.position + Vector2(150, 0))
				_ok(e != null, "%s: %s no aparece" % [reg, t])
				if e:
					e.spr.avanzar(0.1)
					_ok(e.visible and e.spr.visible and e.spr.hoja.size() > 0 and e.spr.texture != null, "%s: %s sin sprite visible" % [reg, t])
					vistos += 1
					p.quitar_enemigo(e)
		print("%s: eventos visibles, %d enemigos con sprite" % [reg, vistos])
		# 4) balas: cada familia del port con efecto original tiene impacto (el proyectil cae al dibujo del Remaster si falta)
		if reg == "imperium":
			var sin := []
			for k in D.balas:
				var fam := str(D.balas[k].get("familia", k))
				# charm y teleport no tienen impacto en el original: siguen con el del Remaster
				if not E.familias.has(fam) or (E.familias[fam].has("Hit") and p.efx.nombre(fam, "Hit", 1) == ""):
					if not fam in sin: sin.append(fam)
			_ok(sin.is_empty(), "familias de bala sin efecto original: %s" % [sin])
		p.queue_free()
		await process_frame
	if hojas:
		_hoja(muestra, "/tmp/vis_enemigos.png")
	print("VISIBILIDAD OK" if fallos == 0 else "VISIBILIDAD FALLOS=%d" % fallos)
	quit()

func _buscar(m, tp: String) -> Dictionary:
	for r in range(2, 12):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var pl: Dictionary = m.plan(Vector2i(dx, dy))
				if not pl.is_empty() and str(pl.tipo) == tp:
					return {"pos": m.centro(Vector2i(int(pl.ox) + int(pl.w) / 2, int(pl.oy) + int(pl.h) / 2))}
	return {}

func _hoja(lista: Array, ruta: String) -> void:
	var cols := 10
	var c := 130
	var img := Image.create(cols * c, int(ceil(lista.size() / float(cols))) * c, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.25, 0.3, 0.25))
	for i in lista.size():
		var im: Image = lista[i][1]
		im.convert(Image.FORMAT_RGBA8)
		var f := minf(1.0, (c - 6.0) / maxf(im.get_width(), im.get_height()))
		im.resize(maxi(1, int(im.get_width() * f)), maxi(1, int(im.get_height() * f)))
		img.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i((i % cols) * c + 3, (i / cols) * c + 3))
	img.save_png(ruta)
