extends SceneTree
## 0.9: mapas originales. Comprueba:
## 1) datos: materiales con textura y forma, biomas por tier en las 4 regiones, objetos con sprite, estructuras válidas y eventos;
## 2) generación determinista; la ventana del hilo coincide con el cálculo directo; hay variedad de suelo y de biomas;
## 3) trozos alrededor del jugador con objetos, obstáculos y eventos; los obstáculos empujan; agua profunda lenta y caminos rápidos;
## 4) cada evento (recompensa, campamento, falla, emboscada, altar, recurso, cofre) se activa y da su premio;
## 5) la dificultad multiplica la vida y el daño de los enemigos y el premio.
var p: Node2D
var fallos := 0

func _ok(cond: bool, txt: String) -> void:
	if not cond:
		fallos += 1
		print("FALLA ", txt)

func _paso(seg: float) -> void:
	for i in int(seg * 30):
		p._rehacer_grid()
		for e in p.enemigos:
			if not e.quitado:
				e.paso(1.0 / 30.0)
		p.enemigos = p.enemigos.filter(func(x): return not x.quitado)
		p.ev_mapa.paso(1.0 / 30.0)
		p.mapa.paso(1.0 / 30.0)
		p.obj.paso(1.0 / 30.0)
		p.jugador.invulnerable = 99.0

func _matar_evento(ev: Dictionary) -> void:
	for e in ev.get("vivos", []):
		if is_instance_valid(e) and e.vivo:
			e.herir(1e9, Vector2.ZERO, "prueba", false)

func _initialize():
	await process_frame
	var D = root.get_node("Datos")
	D.sin_guardar = true
	var M: Dictionary = D.mapas
	# 1) datos
	_ok(M.materiales.size() >= 30, "materiales: %d" % M.materiales.size())
	for t in M.texturas + M.formas:
		_ok(ResourceLoader.exists("res://assets/mapa/suelo/%s.png" % t), "falta suelo %s" % t)
	var sprites := 0
	for k in M.objetos:
		var o: Dictionary = M.objetos[k]
		_ok(o.sprites.size() > 0, "%s sin sprites" % k)
		for s in o.sprites:
			sprites += 1
			_ok(ResourceLoader.exists(str(s.png)), "falta %s" % s.png)
	for k in M.estructuras:
		var e: Dictionary = M.estructuras[k]
		_ok(e.tiles.size() == int(e.ancho) * int(e.alto), "%s: tiles %d != %dx%d" % [k, e.tiles.size(), e.ancho, e.alto])
		for t in e.tiles:
			_ok(int(t) < M.materiales.size(), "%s: material %d" % [k, t])
		for o in e.objetos:
			if str(o[0]) == "@enemigo":
				var id := str(o[3])
				_ok(D.enemigos.has(id) or id.ends_with("*"), "%s: enemigo %s" % [k, id])
			elif not str(o[0]).begins_with("@"):
				_ok(M.objetos.has(str(o[0])), "%s: objeto %s" % [k, o[0]])
	for reg in D.orden_regiones:
		var R: Dictionary = M.regiones[reg]
		var tiers := {}
		for b in R.biomas:
			tiers[int(b.tier)] = true
			_ok(b.suelo.size() > 0 and b.objetos.size() > 0, "%s/%s sin suelo u objetos" % [reg, b.id])
		_ok(tiers.has(1) and tiers.has(3), "%s: tiers %s" % [reg, tiers.keys()])
		for tp in ["recompensa", "fragmento", "falla", "altar", "emboscada"]:
			_ok(R.eventos.get(tp, []).size() > 0, "%s sin eventos %s" % [reg, tp])
	print("materiales %d, objetos %d (sprites %d), estructuras %d" % [M.materiales.size(), M.objetos.size(), sprites, M.estructuras.size()])
	# 2) y 3) por región
	for reg in D.orden_regiones:
		D.region = reg
		D.dificultad = 1
		p = load("res://escenas/partida.tscn").instantiate()
		p.set_meta("semilla_mapa", 4242)
		root.add_child(p)
		await process_frame
		p.en_pausa = true
		var m = p.mapa
		var a: int = m.material_calc(37, -55)
		var b: int = m.material_calc(37, -55, {}, {})
		_ok(a == b, "%s: material no determinista" % reg)
		var res: Array = m._calcular(Vector2i(100, 80))
		var iguales := true
		for i in 40:
			var x: int = (i * 37) % int(m.VW)
			var y: int = (i * 53) % int(m.VH)
			if res[1][y * m.VW + x] != m.material_calc(100 + x, 80 + y):
				iguales = false
		_ok(iguales, "%s: la ventana del hilo no coincide" % reg)
		var suelos := {}
		for v in m.ventana:
			suelos[v] = true
		var bs := {}
		for i in 400:
			bs[m.bioma_en(i * 7 - 1400, (i * 13) % 900 - 450)] = true
		_ok(suelos.size() >= 2, "%s: un solo tipo de suelo" % reg)
		_ok(bs.size() >= 3, "%s: biomas distintos %d" % [reg, bs.size()])
		# trozos alrededor: objetos, obstáculos y eventos
		var nodos := 0
		for k in m._cargados:
			nodos += m._cargados[k].nodos.size()
		_ok(nodos > 60, "%s: objetos cargados %d" % [reg, nodos])
		_ok(not m.obst.is_empty(), "%s: sin obstáculos" % reg)
		var ob: Array = m.obst.values()[0][0]
		var dentro: Vector2 = ob[0] + Vector2(1, 0)
		var fuera: Vector2 = m.resolver(dentro, 12.0)
		_ok(fuera.distance_to(ob[0]) > 10.0, "%s: el obstáculo no empuja" % reg)
		# recorrer el mapa: cargar y descargar trozos sin errores
		for i in 10:
			p.jugador.position = Vector2(i * 700, i * 300)
			m.cargar_todo_cerca()
			m.paso(0.1)
		var mats: Array = m.mats
		var lento := -1
		var rapido := -1
		for i in mats.size():
			if float(mats[i].velocidad) < 0.5 and lento < 0: lento = i
			if float(mats[i].velocidad) > 1.1 and rapido < 0: rapido = i
		_ok(lento >= 0 and rapido >= 0, "agua lenta / camino rápido")
		# 4) eventos: buscar uno de cada tipo en los planes y probarlo
		var hechos := {}
		for tp in ["recompensa", "fragmento", "falla", "emboscada"]:
			var ev := _buscar(m, tp)
			if ev.is_empty():
				_ok(false, "%s: no hay evento %s cerca" % [reg, tp])
				continue
			p.jugador.position = ev.pos + Vector2(60, 0)
			m.cargar_todo_cerca()
			var real := {}
			for e in m.eventos:
				if e.get("clave") == ev.clave:
					real = e
			if real.is_empty():
				_ok(false, "%s: evento %s no cargado" % [reg, tp]); continue
			D.balance.mapa.falla_seg = 2.0
			D.balance.mapa.desde_min = {}
			var arc0: int = p.ev_mapa.arcana
			var cof0: int = p.obj.cofres.size()
			_paso(0.5)
			if real.estado == "hecho":
				print("  %s/%s hecho sin combate: vivos=%s spawns=%s" % [reg, tp, real.get("vivos", []).size(), real.spawns])
			_ok(real.estado in ["activo", "hecho"], "%s: %s no se activa (%s)" % [reg, tp, real.estado])
			if tp != "falla":
				_ok(real.get("vivos", []).size() > 0 or real.estado == "hecho", "%s: %s sin enemigos" % [reg, tp])
				_matar_evento(real)
			_paso(2.5)
			_ok(real.estado == "hecho", "%s: %s no termina" % [reg, tp])
			if tp in ["recompensa", "fragmento", "falla"]:
				_ok(p.ev_mapa.arcana > arc0, "%s: %s sin arcana" % [reg, tp])
			if tp in ["recompensa", "fragmento", "emboscada"]:
				_ok(p.obj.cofres.size() > cof0 or p.obj.cofres.size() >= 6, "%s: %s sin cofre" % [reg, tp])
			hechos[tp] = true
			for e in p.enemigos:
				p.quitar_enemigo(e)
			p.enemigos = []
		# objetos: recurso, cofre y altar
		for tp in ["objeto_recurso", "objeto_cofre", "objeto_altar"]:
			var it := {}
			for i in 30:
				for e in m.eventos:
					if str(e.tipo) == tp and e.estado == "espera":
						it = e
				if not it.is_empty():
					break
				p.jugador.position = Vector2(i * 900 - 9000, (i % 5) * 900 - 1800)
				m.cargar_todo_cerca()
			if it.is_empty():
				if tp == "objeto_cofre" or (tp == "objeto_recurso" and reg in ["imperium", "wastes", "barrenSea"]):
					_ok(false, "%s: sin %s" % [reg, tp])
				continue
			var oro0: int = p.oro
			var cof0: int = p.obj.cofres.size()
			p.jugador.position = it.pos
			_paso(1.2)
			_ok(it.estado == "hecho", "%s: %s no se recoge" % [reg, tp])
			if tp == "objeto_recurso":
				_ok(p.oro > oro0, "%s: el recurso no da oro" % reg)
			if tp == "objeto_cofre":
				_ok(p.obj.cofres.size() > cof0 or cof0 >= 6, "%s: el cofre del mapa no sale" % reg)
			if tp == "objeto_altar":
				_ok(m.revelado and m.vistos.size() > 3, "%s: el altar no revela" % reg)
			hechos[tp] = true
		print("%s: suelos %d, biomas %d, objetos %d, eventos probados %s" % [reg, suelos.size(), bs.size(), nodos, hechos.keys()])
		# 5) dificultad
		D.dificultad = 1
		var e1 = p.aparecer("aojato", p.jugador.position + Vector2(200, 0))
		var v1: float = e1.vida_max
		var d1: float = e1.dano
		D.dificultad = 5
		var e5 = p.aparecer("aojato", p.jugador.position + Vector2(200, 0))
		var dd: Dictionary = D.dificultad_datos()
		# 1.0: la dificultad entra poco a poco (rampa de balance.json "dificultad")
		var bd: Dictionary = D.balance.dificultad
		var f: float = lerpf(float(bd.get("rampa_inicio", 1.0)), 1.0, clampf(p.minuto() / float(bd.get("rampa_min", 1.0)), 0.0, 1.0))
		var ev: float = 1.0 + (float(dd.vida) - 1.0) * f
		var ed: float = 1.0 + (float(dd.dano) - 1.0) * f
		_ok(absf(e5.vida_max / v1 - ev) < 0.01 and absf(e5.dano / d1 - ed) < 0.01, "dificultad: vida ×%.2f daño ×%.2f (se esperaba ×%.2f ×%.2f)" % [e5.vida_max / v1, e5.dano / d1, ev, ed])
		D.dificultad = 1
		p.queue_free()
		await process_frame
	print("MAPAS OK" if fallos == 0 else "MAPAS FALLOS=%d" % fallos)
	quit()

## Un evento del tipo pedido en los trozos de alrededor del origen (por sus planes)
func _buscar(m, tp: String) -> Dictionary:
	for r in range(2, 12):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var k := Vector2i(dx, dy)
				var pl: Dictionary = m.plan(k)
				if not pl.is_empty() and str(pl.tipo) == tp:
					return {"clave": "ev%d_%d" % [k.x, k.y], "pos": m.centro(Vector2i(int(pl.ox) + int(pl.w) / 2, int(pl.oy) + int(pl.h) / 2))}
	return {}
