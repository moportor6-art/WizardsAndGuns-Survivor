extends SceneTree
## 0.25: revisión antes de la 1.0: lo alto que tapa al jugador se vuelve translúcido; la dificultad entra poco a poco;
## las manadas crecen con los minutos; jefes de evento más cortos; el rape veloz; entidades del original apuntadas.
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
	D.region = "fell"
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.en_pausa = true
	# translúcidos
	var alto = null
	for k in p.mapa._cargados:
		for s in p.mapa._cargados[k].get("altos", []):
			if is_instance_valid(s):
				alto = s
				break
		if alto: break
	_ok(alto != null, "hay objetos altos en el mapa")
	if alto:
		var jp: Vector2 = alto.position + Vector2(0, -30)
		p.mapa._tapan_t = 0.0
		p.mapa._translucidos(0.2, jp)
		_ok(alto.modulate.a < 0.9, "lo alto delante del jugador se vuelve translúcido")
		p.mapa._tapan_t = 0.0
		p.mapa._translucidos(0.2, alto.position + Vector2(0, 400))
		_ok(alto.modulate.a > 0.99, "y vuelve a verse al alejarse")
	# rampa de dificultad
	D.dificultad = 5
	var e0 = p.aparecer("tio", p.jugador.position + Vector2(600, 0))
	var v0: float = e0.vida_max
	var d0: float = e0.dano
	p.tiempo = 10 * 60.0
	var e10 = p.aparecer("tio", p.jugador.position + Vector2(650, 0))
	_ok(e10.vida_max > v0 * 1.5 and e10.dano > d0 * 1.6, "★★★★★ entra poco a poco (%.0f→%.0f vida, %.1f→%.1f daño)" % [v0, e10.vida_max, d0, e10.dano])
	D.dificultad = 1
	# rape veloz y entidades
	_ok(D.enemigos.has("rape_veloz") and str(D.enemigos.rape_veloz.entidad) == "barrenSea-landAnglerSpeeder-T16", "rape veloz")
	_ok(str(D.enemigos.esqueleto_rompedor.get("entidad", "")) != "", "esqueletos con su entidad del original")
	_ok(float(D.b("survivor", "vida_jefes_evento", 1.0)) < 1.0, "jefes de evento más cortos")
	p.queue_free()
	await process_frame
	O.v["npc_mapa"] = true
	print("REVISION25 OK" if fallos == 0 else "REVISION25 FALLOS=%d" % fallos)
	quit()
