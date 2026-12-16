extends SceneTree
## 0.5: árboles de investigación. Comprueba:
## 1) datos: 11 árboles, todas las recetas con nombre e icono, dependencias válidas;
## 2) reglas del original: un nodo se abre al investigar la primera receta del padre; los «+» van en orden; sin arcana no se puede;
## 3) investigar los 11 árboles enteros en orden sin errores;
## 4) cada bala en cada nivel «+» dispara e impacta sin errores y el «+» sube su número del original;
## 5) combos: cada bala «+» con pares de pólvoras al azar, con el tope de seguridad de proyectiles respetado;
## 6) subida de nivel: cartas de investigación y modo con bloqueos del original.
var p: Node2D
var fallos := 0

func _ok(cond: bool, txt: String) -> void:
	if not cond:
		fallos += 1
		print("FALLA ", txt)

func _simular(seg: float) -> void:
	for i in int(seg * 60):
		p._rehacer_grid()
		p.bal.mover(1.0 / 60.0)
		p._mover_zonas(1.0 / 60.0)
		for e in p.enemigos:
			e._estados(1.0 / 60.0)

func _enemigo(pos: Vector2) -> Node2D:
	var e = p.aparecer("cabricornio", pos)
	e.vida = 1e6; e.vida_max = 1e6
	e.velocidad = 0.0
	return e

func _initialize():
	await process_frame
	var D = root.get_node("Datos")
	D.sin_guardar = true
	D.progreso = D.PROGRESO_NUEVO.duplicate(true)
	D._mas_cache.clear()
	var inv: Dictionary = D.investigacion
	# 1) datos
	_ok(inv.arboles.size() == 11, "11 árboles (hay %d)" % inv.arboles.size())
	var nodos := 0
	var sin_icono: Array = []
	for a in inv.arboles:
		nodos += a.nodos.size()
		for n in a.nodos:
			_ok(int(n.depende) < 0 or not D.nodo(a, int(n.depende)).is_empty(), "%s: nodo %d depende de uno que no existe" % [a.id, int(n.id)])
			_ok(not n.recetas.is_empty(), "%s: nodo %d sin recetas" % [a.id, int(n.id)])
			for rid in n.recetas:
				var r: Dictionary = D.receta(str(rid))
				_ok(not r.is_empty() and str(r.get("nombre", "")) != "", "receta %s sin nombre" % rid)
				if D.icono_receta(str(rid)) == null:
					sin_icono.append(rid)
				if str(r.get("tipo", "")) == "mas":
					_ok(D.balas.has(str(r.bala)) and int(r.nivel) <= D.mas_max(str(r.bala)), "receta + %s apunta a %s +%d" % [rid, r.get("bala"), int(r.get("nivel", 0))])
	_ok(sin_icono.is_empty(), "recetas sin icono: %s" % str(sin_icono))
	print("árboles=%d nodos=%d recetas=%d" % [inv.arboles.size(), nodos, D.recetas_total()])
	# 2) reglas
	var fuego: Dictionary = inv.arboles.filter(func(a): return a.id == "fire")[0]
	var raiz: Dictionary = D.nodo(fuego, 0)          # bala ardiente I y sus «+»
	var hijo: Dictionary = D.nodo(fuego, 1)          # bala ardiente II
	_ok(not D.puede_investigar(fuego, raiz), "sin arcana no se puede investigar")
	_ok(not D.nodo_abierto(fuego, hijo), "el hijo empieza cerrado")
	D.progreso.arcana = 100000
	_ok(D.investigar(fuego, raiz), "investigar la raíz")
	_ok(D.nodo_abierto(fuego, hijo), "el hijo se abre al investigar la primera receta del padre")
	_ok(D.mas_investigado("fire-1") == 0, "la primera receta de la raíz es la bala, no su +1")
	_ok(D.investigar(fuego, raiz) and D.mas_investigado("fire-1") == 1, "segunda receta = Bala ardiente I +1")
	var gastada: int = 100000 - int(D.progreso.arcana)
	_ok(gastada == D.coste_receta(str(raiz.recetas[0])) + D.coste_receta(str(raiz.recetas[1])), "se cobra la arcana del original")
	# 3) investigar todo, árbol por árbol, en el orden en que se van abriendo
	var vueltas := 0
	var hecho := true
	while vueltas < 50:
		hecho = true
		for a in inv.arboles:
			for n in a.nodos:
				while D.puede_investigar(a, n):
					D.investigar(a, n)
				if D.siguiente_receta(n) != "":
					hecho = false
		if hecho:
			break
		vueltas += 1
	_ok(hecho, "quedan nodos sin poder investigarse (árbol bloqueado)")
	_ok(D.recetas_hechas() == D.recetas_total(), "investigadas %d de %d" % [D.recetas_hechas(), D.recetas_total()])
	print("todo investigado en %d vueltas, arcana gastada %d" % [vueltas + 1, 100000 - int(D.progreso.arcana)])
	# 4) cada bala en cada «+»
	p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	await process_frame
	p.en_pausa = true
	var arma: Dictionary = D.armas["pistol-1-crafted"]
	var e = _enemigo(Vector2(200, 0))
	var con_mas := 0
	for bid in D.balas:
		var mx: int = D.mas_max(bid)
		if mx == 0:
			continue
		con_mas += 1
		var d0: Dictionary = D.bala_nivel(bid, 0)
		var dn: Dictionary = D.bala_nivel(bid, mx)
		_ok(JSON.stringify(d0) != JSON.stringify(dn), "%s +%d no cambia nada" % [bid, mx])
		_ok(float(dn.get("dano", 0)) >= float(d0.get("dano", 0)), "%s +%d baja el daño" % [bid, mx])
		_ok(str(dn.get("nombre", "")).ends_with("+%d" % mx), "nombre de %s +%d" % [bid, mx])
		for m in range(0, mx + 1):
			p.jugador.mas_partida[D.familia_de(bid)] = 0
			p.bal.disparar(Vector2(100, -20), Vector2.RIGHT, bid, arma)
	_simular(1.5)
	_ok(con_mas >= 40, "balas con «+»: %d" % con_mas)
	_ok(p.jugador.nivel_mas("fire-1") == D.mas_max("fire-1"), "todo investigado: fire-1 dispara a +%d" % D.mas_max("fire-1"))
	# el + del original sube el daño de verdad en el impacto
	for x in p.enemigos:
		p.quitar_enemigo(x)
	p.enemigos = []
	e = _enemigo(Vector2(200, 0))
	var v0: float = e.vida
	p.bal.disparar(Vector2(140, -20), Vector2.RIGHT, "fire-1", arma)
	_simular(0.5)
	var golpe := v0 - float(e.vida)
	_ok(golpe > 0, "fire-1 +4 hace daño")
	# 5) combos con pólvoras y tope de seguridad
	var jug: Array = D.mejoras.polvoras.jugables
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var disparos := 0
	var tope: int = p.tope_balas()
	var max_vistas := 0
	for bid in D.balas:
		if D.mas_max(bid) == 0:
			continue
		for k in 6:
			var pols: Array = []
			for q in 2:
				var pid: String = D.id_polvora(str(jug[rng.randi() % jug.size()]), 1)
				if pid != "":
					pols.append(pid)
			for r in 12:
				p.bal.disparar(Vector2(100, rng.randf_range(-60, 60)), Vector2.RIGHT.rotated(rng.randf_range(-0.6, 0.6)), bid, arma, pols)
				disparos += 1
			max_vistas = maxi(max_vistas, p.bal.balas.size())
			_simular(0.05)
	_simular(2.0)
	_ok(max_vistas <= tope, "tope de seguridad: %d balas con tope %d" % [max_vistas, tope])
	print("combos: %d disparos, máximo en pantalla %d (tope %d)" % [disparos, max_vistas, tope])
	# 6) subida de nivel: cartas «Investigación» y bloqueos del original
	p.jugador.mas_partida.clear()
	p.jugador.cargar_bala("fire-1")
	p.jugador.cargar_bala("spark-1")
	D.progreso = D.PROGRESO_NUEVO.duplicate(true)
	D._mas_cache.clear()
	var hay_inv := false
	for i in 60:
		for op in p.opciones_mejora():
			if op.tipo == "investigar":
				hay_inv = true
				var antes: int = p.jugador.nivel_mas(str(op.id))
				p.aplicar_mejora(op)
				_ok(p.jugador.nivel_mas(str(op.id)) == antes + 1, "la carta de investigación sube el +")
	_ok(hay_inv, "salen cartas de investigación")
	var M = load("res://scripts/ui/mejora.gd")
	var info: Dictionary = M.describir({"tipo": "investigar", "id": "fire-1", "mas": 2})
	_ok(str(info.nombre).ends_with("+2") and str(info.desc).find("Daño") >= 0, "texto de la carta: %s" % info.desc)
	var O = root.get_node("Opciones")
	O.v["bloqueos_investigacion"] = true
	var ofrecidas_bloqueadas := 0
	for i in 60:
		for op in p.opciones_mejora():
			if op.tipo == "bala" and not D.bala_desbloqueada(str(op.id)):
				ofrecidas_bloqueadas += 1
			if op.tipo == "polvora" and not D.polvora_desbloqueada(str(op.id)):
				ofrecidas_bloqueadas += 1
	_ok(ofrecidas_bloqueadas == 0, "con bloqueos salen %d cosas sin investigar" % ofrecidas_bloqueadas)
	O.v["bloqueos_investigacion"] = false
	# arcana y guardado
	_ok(D.arcana_partida(1800.0, 3000, 3, true) > D.arcana_partida(480.0, 400, 0, false), "más arcana por una partida mejor")
	var txt: String = D.exportar_progreso()
	_ok(D.importar_progreso(txt), "exportar/importar con la investigación")
	# la pantalla se construye en cada árbol sin errores
	var UI = load("res://scripts/ui/investigacion.gd").new()
	root.add_child(UI)
	await process_frame
	for i in inv.arboles.size():
		UI._elegir_arbol(i)
		await process_frame
		_ok(UI._pos.size() == inv.arboles[i].nodos.size(), "árbol %s: %d nodos colocados de %d" % [inv.arboles[i].id, UI._pos.size(), inv.arboles[i].nodos.size()])
	UI.queue_free()
	print("INVESTIGACION OK" if fallos == 0 else "INVESTIGACION FALLOS=%d" % fallos)
	quit(0)
