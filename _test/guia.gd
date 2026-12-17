extends SceneTree
## 1.0.4: guía de misión y materiales: misión en orden, instrucciones, materiales en orden, objetivo, cambio e «Ir solo».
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
	O.v["guia"] = true
	O.v["guia_ir_solo"] = false
	var H = load("res://scripts/core/historia.gd")
	var T = load("res://scripts/core/torre.gd")
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 5: await process_frame
	var g = p.guia
	# misión: la primera sin cumplir, con su instrucción
	H.t().misiones = {}
	g._t = 0.0
	g.paso(0.0)
	print("misión: ", g.mision_txt, " · ", g.instruccion)
	_ok(g.mision_txt != "" and g.instruccion != "", "misión e instrucción")
	# todas las condiciones tienen explicación
	for m in H.misiones():
		for pz in m.pasos:
			_ok(g.explicar(str(pz.cond)) != "", "explicación de %s" % pz.cond)
	print("ejemplo jinete: ", g.explicar("jinete:isa"))
	print("ejemplo encargo: ", g.explicar("encargo:darnaby"))
	# materiales: encargo aceptado primero
	H.t().encargos["darnaby"] = {"aceptado": true}
	for k in ["madera", "hierro"]:
		T.t().recursos[k] = 0
		p.recursos_partida[k] = 0
	var mats: Array = g.materiales_necesarios()
	print("materiales: ", mats)
	_ok(mats.size() >= 2 and str(mats[0][3]) == "Libera a Darnaby", "primero lo del encargo aceptado")
	# objetivo: un enemigo que suelta el material o un depósito
	g.eleccion = 1
	g._t = 0.0
	g.paso(0.0)
	print("objetivo: ", g.objetivo_txt, " ", g.objetivo)
	_ok(g.objetivo_txt.find("/") > 0, "texto del material con contador")
	# cambiar recorre misión -> materiales -> misión
	var antes: int = g.eleccion
	g.cambiar()
	_ok(g.eleccion == (antes + 1) % (g.materiales.size() + 1), "tocar cambia de objetivo")
	# «Ir solo»
	O.v["guia_ir_solo"] = true
	for e in p.enemigos:
		e.vivo = false
	p.enemigos.clear()
	p._rehacer_grid()
	g.objetivo = p.jugador.position + Vector2(800, 0)
	_ok(g.direccion_sola().x > 0.9, "ir solo camina al objetivo")
	for k in 10:
		p.aparecer(D.enemigos.keys()[0], p.jugador.position + Vector2(90, 0).rotated(k * 0.6))
	p._rehacer_grid()
	_ok(g.direccion_sola() == Vector2.ZERO, "ir solo se para si lo rodean")
	O.v["guia_ir_solo"] = false
	_ok(g.direccion_sola() == Vector2.ZERO, "apagado no camina")
	# HUD: panel visible y toque
	p.hud._process(0.016)
	_ok(p.hud._guia.visible, "panel de la guía visible")
	O.v["guia"] = false
	p.hud._process(0.016)
	_ok(not p.hud._guia.visible, "apagada no se ve")
	print("GUIA OK" if fallos == 0 else "GUIA FALLOS=%d" % fallos)
	quit()
