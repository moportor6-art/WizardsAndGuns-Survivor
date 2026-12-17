extends SceneTree
## 0.24: Modo Sin Fin: grupos del original, oleadas, jefe cada 5, sin reloj del Caos ni jefe final, récord y ranking.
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
	O.v["npc_mapa"] = false
	var J = load("res://scripts/juego/jefes.gd")
	var SF = load("res://scripts/juego/sin_fin.gd")
	var real: Dictionary = D.progreso.duplicate(true)
	D.progreso = D.PROGRESO_NUEVO.duplicate(true)
	var sd: Dictionary = SF.datos()
	_ok(sd.grupos.size() == 15, "15 grupos del original")
	for g in sd.grupos:
		for en in g.enemigos:
			_ok(D.enemigos.has(str(en.id)), "enemigo " + str(en.id))
	for k in sd.jefes:
		_ok(J.D().jefes.has(str(k)), "jefe " + str(k))
	D.progreso["modo_caos"] = "sinfin"
	_ok(J.modo_activo() == "normal", "Sin Fin cerrado sin victorias")
	D.progreso["victorias"] = 1
	_ok(J.modo_activo() == "sinfin", "Sin Fin abierto")
	D.region = "fell"
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.en_pausa = true
	_ok(p.sinfin != null and not p.caos.activo, "Sin Fin sin reloj del Caos")
	_ok(D.jefes.is_empty(), "sin jefes por minuto ni jefe final")
	var sf = p.sinfin
	sf.paso(10.0)
	_ok(sf.oleada == 1 and not sf.en_descanso, "empieza la oleada 1")
	var n0: int = p.enemigos.filter(func(e): return e.id in ["acaro", "ojo_caos", "devorador", "emisario", "testigo"]).size()
	_ok(n0 >= 2, "grupos del Caos (%d)" % n0)
	var ar: int = p.ev_mapa.arcana
	sf.paso(100.0)
	_ok(sf.en_descanso and p.ev_mapa.arcana > ar, "descanso y arcana por oleada")
	for e in p.enemigos: p.quitar_enemigo(e)
	p.enemigos = p.enemigos.filter(func(x): return not x.quitado)
	sf.oleada = 12
	sf.en_descanso = true
	sf.t = 0.0
	sf.paso(0.1)
	_ok(sf.oleada == 13 and sf.escalon() >= 3, "escalón alto en la oleada 13")
	var alto: Array = p.enemigos.filter(func(e): return e.id in ["devorador", "emisario", "testigo"])
	var ref = p.aparecer(alto[0].id if alto.size() > 0 else "testigo", p.jugador.position + Vector2(500, 0))
	_ok(alto.size() > 0 and alto[0].vida_max > ref.vida_max * 1.3, "más fuertes con las oleadas (%.0f / %.0f)" % [alto[0].vida_max if alto.size() > 0 else 0.0, ref.vida_max])
	sf.oleada = 14
	sf.en_descanso = true
	sf.t = 0.0
	sf.paso(0.1)
	_ok(sf.oleada == 15 and p.jefe_actual != null and bool(p.jefe_actual.d.get("sinfin", false)), "jefe en la oleada 15")
	var jf = p.jefe_actual
	jf.vida = 1.0
	var ar2: int = p.ev_mapa.arcana
	jf.herir(1e6, Vector2.ZERO, "prueba")
	for i in 3: await process_frame
	_ok(not p.terminada, "el jefe de Sin Fin no acaba la partida")
	_ok(p.ev_mapa.arcana >= ar2 + int(sd.arcana_jefe), "arcana por jefe")
	var f: Dictionary = load("res://scripts/core/guardado.gd").foto(p) if load("res://scripts/core/guardado.gd").has_method("foto") else {}
	if not f.is_empty():
		_ok(int(f.sinfin.oleada) == 15, "la oleada se guarda")
	# récord y ranking
	var lin: Array = sf.registrar()
	_ok(SF.record("fell") == 15 and SF.ranking().size() == 1 and "récord" in str(lin), "récord y ranking")
	sf.oleada = 3
	sf.registrar()
	_ok(SF.ranking().size() == 2 and int(SF.ranking()[0].oleada) == 15 and SF.record("fell") == 15, "ranking ordenado")
	_ok(SF.texto_ranking().begins_with("1. Oleada 15"), "texto del ranking")
	p.queue_free()
	await process_frame
	D.progreso = real
	O.v["npc_mapa"] = true
	print("SINFIN24 OK" if fallos == 0 else "SINFIN24 FALLOS=%d" % fallos)
	quit()
