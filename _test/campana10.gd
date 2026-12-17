extends SceneTree
## 1.0: la campaña entera en orden: las 4 regiones (cada una abre la siguiente), su Jinete como jefe final,
## el Heraldo invocado al vencer a los cuatro, el alma fracturada abre el Oculus y el Dios exiliado da el final.
## Y la música del final: Oculus, Dios exiliado, fanfarria, final y la Torre.
var fallos := 0
func _ok(c: bool, t: String) -> void:
	if not c:
		fallos += 1
		print("FALLO ", t)

func _partida(region: String) -> Node2D:
	var D = root.get_node("Datos")
	D.region = region
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.en_pausa = true
	return p

func _final(p) -> Dictionary:
	for j in root.get_node("Datos").jefes:
		if bool(j.get("final", false)):
			return j
	return {}

func _initialize() -> void:
	await process_frame
	var D = root.get_node("Datos")
	var O = root.get_node("Opciones")
	var S = root.get_node("Sonido")
	D.sin_guardar = true
	O.v["npc_mapa"] = false
	O.v["cinematicas"] = false
	O.v["modo_libre"] = false
	var Pr = load("res://scripts/core/progresion.gd")
	var J = load("res://scripts/juego/jefes.gd")
	var real: Dictionary = D.progreso.duplicate(true)
	D.progreso = D.PROGRESO_NUEVO.duplicate(true)
	var orden: Array = D.orden_regiones
	_ok(orden == ["imperium", "fell", "wastes", "barrenSea"], "orden de las regiones (%s)" % str(orden))
	var jinetes := {"imperium": "isa", "fell": "orion", "wastes": "kolanna", "barrenSea": "talia"}
	for i in orden.size():
		var r: String = orden[i]
		_ok(Pr.region_abierta(r), "%s abierta" % r)
		if i + 1 < orden.size():
			_ok(not Pr.region_abierta(orden[i + 1]), "%s cerrada antes de ganar %s" % [orden[i + 1], r])
		var p = await _partida(r)
		var f := _final(p)
		_ok(str(f.get("jefe_id", "")) == jinetes[r], "%s: jefe final %s (%s)" % [r, jinetes[r], str(f.get("jefe_id", ""))])
		p.queue_free()
		await process_frame
		var ab: Array = Pr.ganar(r, 1)
		if i + 1 < orden.size():
			_ok(not ab.is_empty() and Pr.region_abierta(orden[i + 1]), "ganar %s abre %s" % [r, orden[i + 1]])
		J.vencidos()[jinetes[r]] = 1
	_ok(J.modo_abierto("heraldo"), "los cuatro Jinetes abren el Heraldo")
	_ok(not J.modo_abierto("oculus"), "el Oculus cerrado sin el alma")
	D.progreso["modo_caos"] = "heraldo"
	var ph = await _partida("imperium")
	_ok(str(_final(ph).get("jefe_id", "")) == "heraldo", "Heraldo invocado como jefe final")
	ph.queue_free()
	await process_frame
	D.progreso["alma"] = true
	_ok(J.modo_abierto("oculus"), "el alma abre el Oculus")
	D.progreso["modo_caos"] = "oculus"
	var po = await _partida("imperium")
	_ok(S._base == "m_oculus", "música del Oculus (%s)" % S._base)
	_ok(str(_final(po).get("jefe_id", "")) == "dios", "el Dios exiliado al final del Oculus")
	po.en_pausa = false
	po.tiempo = float(_final(po).minuto) * 60.0 + 1.0
	po._aparecer(0.1)
	_ok(po.jefe_actual != null and str(po.jefe_actual.d.get("jefe_id", "")) == "dios" and S._base == "m_dios", "pelea con el Dios y su música (%s)" % S._base)
	if po.jefe_actual:
		po.jefe_actual.herir(1e9, Vector2.ZERO, "prueba")
	for i in 5: await process_frame
	_ok(po.terminada and po.victoria and po.final_historia != "", "final de la historia (%s)" % po.final_historia)
	_ok(S._base == "m_final_" + po.final_historia, "música del final (%s)" % S._base)
	po.queue_free()
	await process_frame
	# la Torre entre partidas
	var tu = load("res://scripts/ui/torre_ui.gd").new()
	root.add_child(tu)
	await process_frame
	_ok(S._base == "m_torre", "música de la Torre (%s)" % S._base)
	tu._cerrar()
	await process_frame
	D.progreso = real
	O.v["npc_mapa"] = true
	O.v["cinematicas"] = true
	print("CAMPANA10 OK" if fallos == 0 else "CAMPANA10 FALLOS=%d" % fallos)
	quit()
