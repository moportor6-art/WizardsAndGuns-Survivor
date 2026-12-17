extends SceneTree
## 0.5: árboles de habilidad: bloqueos, estaciones, investigar, bono de daño con tope y ofertas en la partida
func _initialize() -> void:
	await process_frame
	var D = root.get_node("Datos")
	D.sin_guardar = true
	root.get_node("Opciones").v["buscar_al_iniciar"] = false
	D.progreso.arbol = {}
	D.progreso.arcana = 0
	D._mult_arbol.clear()
	var fallos: Array = []
	if D.desbloqueado("bala", "calm-1"): fallos.append("calm-1 debería estar bloqueada")
	if not D.desbloqueado("bala", "damage-1"): fallos.append("damage-1 debería estar libre")
	if not D.desbloqueado("bala", "spark-1"): fallos.append("spark-1 no sale en árboles: libre")
	var fuego: Dictionary = {}
	for a in D.arboles:
		if a.id == "fire": fuego = a
	if D.arbol_abierto(fuego): fallos.append("fuego abierto sin estación")
	var c: Vector2i = D.contar_rangos()
	print("rangos: %d/%d" % [c.x, c.y])
	# sin arcana no se puede
	if D.investigar("recipe-skilltree-building-fire"): fallos.append("investigó sin arcana")
	D.progreso.arcana = 100000
	# la Bala ardiente I es a la vez la raíz del árbol de fuego (misma receta): viene de inicio, así que su estación ya se puede investigar
	var padre := ""
	for n in D.arboles[0].nodos:
		if int(n.id) == 1: padre = str(n.rangos[0].receta)
	if not D.rango_hecho(padre): fallos.append("Bala ardiente I debería venir de inicio")
	# la estación de electricidad cuelga de la Bala electrificante I, que no es de inicio
	if D.rango_disponible("recipe-skilltree-building-lightning") and not D.rango_hecho(str(D.arboles[0].nodos.filter(func(n): return int(n.id) == 2)[0].rangos[0].receta)):
		fallos.append("estación de electricidad sin su padre")
	if not D.investigar("recipe-skilltree-building-fire"): fallos.append("no investiga la estación de fuego")
	if not D.arbol_abierto(fuego): fallos.append("estación no abre fuego")
	# investigar todo lo posible del árbol de fuego y ver el bono con su tope
	var antes: float = D.mult_arbol("fire")
	for vuelta in 20:
		for n in fuego.nodos:
			for r in n.rangos:
				if D.rango_disponible(str(r.receta)):
					D.investigar(str(r.receta))
	var despues: float = D.mult_arbol("fire")
	print("fuego: rangos de mejora %d, x%.2f -> x%.2f" % [D.rangos_familia("fire"), antes, despues])
	if despues <= antes or despues > D.TOPE_ARBOL + 0.001: fallos.append("bono de fuego mal")
	if D.mult_arbol("fire", 99) > D.TOPE_ARBOL + 0.001: fallos.append("sin tope")
	# ofertas en la partida: nunca balas ni pólvoras bloqueadas
	D.progreso.arbol = {}
	D._mult_arbol.clear()
	var p: Node2D = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	await process_frame
	var vistas := {}
	for i in 400:
		p.nivel = 20
		for o in p.opciones_mejora():
			vistas[o.tipo] = true
			if o.tipo in ["bala", "polvora"] and not D.desbloqueado(o.tipo, str(o.id)):
				fallos.append("ofrece %s bloqueada %s" % [o.tipo, o.id])
			if o.tipo == "rango":
				p.aplicar_mejora(o)
	print("tipos ofrecidos: ", vistas.keys(), " rangos en partida: ", p.rangos_extra)
	for f in p.rangos_extra:
		if int(p.rangos_extra[f]) > p.MAX_RANGOS_PARTIDA: fallos.append("más rangos de la cuenta")
	var arc: int = D.arcana_de(1800.0, 3000, 3, true)
	print("arcana partida ganada de 30 min: ", arc)
	if arc < 300: fallos.append("poca arcana")
	print("ARBOL ", "OK" if fallos.is_empty() else "FALLA " + str(fallos))
	quit()
