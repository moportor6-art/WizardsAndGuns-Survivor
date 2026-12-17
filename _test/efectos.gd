extends SceneTree
## 0.10.2: efectos de partículas del original. Las hojas cargan, cada efecto avanza y se acaba (o hace bucle),
## el tope de la calidad se respeta, "Sin partículas" y el estilo Remaster no lanzan nada, y la partida
## con muchos disparos dibuja sin errores en los dos estilos.
var fallos := 0
func _ok(c: bool, t: String) -> void:
	if not c:
		fallos += 1
		print("FALLO ", t)

func _initialize() -> void:
	await process_frame
	var D = root.get_node("Datos")
	var O = root.get_node("Opciones")
	D.sin_guardar = true
	O.v["buscar_al_iniciar"] = false
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	await process_frame
	var fx = p.efx
	for k in fx.D.efectos:
		var d: Dictionary = fx.D.efectos[k]
		_ok(fx.textura(k) != null, "%s: no carga" % k)
		_ok(int(d.frames) > 0 and int(d.cols) > 0 and int(d.w) > 0, "%s: hoja mal descrita" % k)
	# tope por calidad
	O.v["estilo_efectos"] = "original"
	for cal in fx.TOPE:
		O.v["particulas"] = cal
		fx.vivos.clear()
		for i in 200:
			fx.lanzar("fire", "Hit", 3, Vector2(i, 0), 0.0)
		_ok(fx.vivos.size() == int(fx.TOPE[cal]), "calidad %s: %d vivos" % [cal, fx.vivos.size()])
	# los de un solo disparo se acaban
	O.v["particulas"] = "alta"
	fx.vivos.clear()
	fx.lanzar("damage", "Hit", 1, Vector2.ZERO, 0.0)
	for i in 120:
		fx.paso(1.0 / 20.0)
	_ok(fx.vivos.is_empty(), "el impacto no se acaba")
	# Remaster: nada del original
	O.v["estilo_efectos"] = "remaster"
	fx.lanzar("damage", "Hit", 1, Vector2.ZERO, 0.0)
	_ok(fx.vivos.is_empty(), "Remaster lanza efectos del original")
	# en partida, los dos estilos, con disparos de todas las familias
	for est in ["original", "remaster"]:
		O.v["estilo_efectos"] = est
		for fam in fx.D.familias:
			for k in D.balas:
				if str(D.balas[k].get("familia", k)) == fam:
					p.bal.disparar(p.jugador.position, Vector2.RIGHT.rotated(randf() * TAU), k, p.jugador.armas[0].datos)
					break
		for i in 30:
			await process_frame
		var con_proy := 0
		for b in p.balas:
			if fx.tiene_proyectil(b): con_proy += 1
		_ok((con_proy > 0) == (est == "original"), "%s: %d balas con proyectil del original" % [est, con_proy])
	O.v["estilo_efectos"] = "original"
	print("EFECTOS OK (%d efectos, %d familias)" % [fx.D.efectos.size(), fx.D.familias.size()] if fallos == 0 else "EFECTOS FALLOS=%d" % fallos)
	quit()
