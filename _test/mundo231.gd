extends SceneTree
## 0.23.1: procesado en la Torre, abismos y puentes, esqueletos, bomba de baba, altar animado y emboscadas del original.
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
	Engine.set_meta("torre_prueba", true)
	O.v["buscar_al_iniciar"] = false
	O.v["npc_mapa"] = false
	var T = load("res://scripts/core/torre.gd")
	var P = load("res://scripts/core/procesado.gd")
	var real: Dictionary = D.progreso.duplicate(true)
	D.progreso = D.PROGRESO_NUEVO.duplicate(true)
	T.t()["recursos"] = {}
	T.t()["edificios"] = {}
	T.t()["conocidas"] = {}
	# procesado
	_ok(not P.abierta("horno"), "Horno cerrado sin construir")
	T.t().edificios["horno"] = 1
	T.sumar({"madera": 6, "hierro": 2})
	_ok(P.procesar("horno", "carbon") != "" and T.cantidad("carbon") == 1 and T.cantidad("madera") == 3, "carbón")
	_ok(P.procesar("horno", "acero") != "" and T.cantidad("acero") >= 1, "acero")
	_ok(P.procesar("horno", "acero") == "", "sin recursos no procesa")
	_ok(not P.abierta("horno_hechicero"), "Horno de hechicero cerrado sin investigar")
	D.progreso["investigado"] = {"building-lightningfurnace": true, "building-composter": true}
	T.sumar({"cobalto": 6, "carbon": 3, "acero": 2, "arcana": 100})
	for i in 3: P.procesar("horno_hechicero", "cobalto_lingote")
	_ok(T.cantidad("cobalto_lingote") == 3, "lingotes de cobalto")
	var an: int = T.conocidas("armas").size()
	_ok(P.procesar("horno_hechicero", "plano_raro").begins_with("Plano") and T.conocidas("armas").size() == an + 1, "forja de plano raro")
	T.sumar({"helecho": 3})
	_ok(P.procesar("compostador", "vitae") != "" and T.cantidad("vitae") >= 1, "compostador: vitae")
	for k in P.estaciones():
		_ok(ResourceLoader.exists(str(P.estaciones()[k].sprite)), "sprite de " + k)
	for k in ["carbon", "cobalto_lingote"]:
		_ok(T.icono_recurso(k) != null, "icono de " + k)
	# partida: abismos
	D.region = "wastes"
	D.mapas.abismos.prob.wastes = 1.0
	D.mapas.esqueletos.prob = 0.0
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.en_pausa = true
	for intento in 6:   # los abismos salen al azar en los trozos sin estructura: si no hay cerca, se busca más lejos
		if p.mapa.abismos.size() > 0:
			break
		p.jugador.position += Vector2(2600, 900)
		p.mapa.paso(0.1)
		for i in 2: await process_frame
	_ok(p.mapa.abismos.size() > 0, "abismos generados (%d)" % p.mapa.abismos.size())
	p.mapa.abismos.clear()
	var ab := {"pos": p.jugador.position + Vector2(400, 0), "rx": 200.0, "ry": 120.0, "puente": Vector2.RIGHT, "ancho": 54.0, "trozo": Vector2i(99, 99)}
	p.mapa.abismos.append(ab)
	var dentro: Vector2 = ab.pos + Vector2(0, 60)
	_ok(p.mapa.resolver(dentro, 16) != dentro, "no se puede entrar al abismo")
	_ok(p.mapa._fuera_abismo(ab.pos + Vector2(30, 5), 16) == ab.pos + Vector2(30, 5), "el puente se cruza")
	p.zonas.append({"pos": dentro, "r": 70.0, "t": 0.0, "dur": 8.0, "tipo": "barro", "cada": 0.25, "acum": 0.0, "color": Color.BROWN})
	_ok(p.mapa._fuera_abismo(dentro, 16) == dentro, "la losa de suelo tapa el abismo")
	p.zonas.pop_back()
	var tipo: String = str(D.oleadas[0].tipos.keys()[0])
	var e = p.aparecer(tipo, ab.pos + Vector2(0, -150))
	e._aguante = 1e12
	e.herir(1.0, Vector2(0, 900), "force", false)
	for i in 30:
		if e.vivo: e.paso(1.0 / 30.0)
	_ok(not e.vivo, "empujado al abismo, cae al vacío")
	var e2 = p.aparecer(tipo, ab.pos + Vector2(0, -180))
	for i in 40:
		e2._mover(Vector2(0, 1), 200.0, 1.0 / 30.0)
	_ok(e2.vivo and not p.mapa._dentro_abismo(ab, e2.position, -10.0), "andando, rodea el abismo")
	# esqueletos
	var ev := {"tipo": "esqueletos", "pos": p.jugador.position + Vector2(100, 0), "clave": "hu_t", "estado": "espera", "guardias": [], "spawns": [], "nombre": "esqueletos", "trozo": Vector2i(0, 0), "r": 80.0}
	for i in 3:
		ev.spawns.append(["@enemigo", ev.pos + Vector2(60, 0).rotated(i), ["esqueleto_rompedor", "esqueleto_constructor"][i % 2], false])
	p.mapa.eventos.append(ev)
	p.ev_mapa.paso(0.1)
	_ok(ev.estado == "activo" and ev.vivos.size() == 3, "los huesos se levantan")
	for x in ev.vivos:
		x._aguante = 1e12
		x.herir(x.vida_max * 10.0, Vector2.ZERO, "", false)
	p.ev_mapa.paso(0.1)
	_ok(ev.estado == "hecho", "esqueletos vencidos")
	# emboscada del original
	D.mapas.emboscadas_originales.prob = 1.0
	D.mapas.emboscadas_originales.barco.prob = 0.0
	var em := {"tipo": "emboscada", "pos": p.jugador.position, "vivos": [], "estado": "activo"}
	p.ev_mapa._emboscada(em)
	var ok_t := true
	for x in em.vivos:
		if not str(x.id) in D.mapas.emboscadas_originales.wastes.tipos: ok_t = false
	_ok(ok_t and em.vivos.size() > 0, "emboscada de vulfs en los Yermos")
	# bomba de baba y altar animado
	var bb = p.aparecer("bomba_baba", p.jugador.position + Vector2(300, 0))
	_ok(bb != null and bb.spr.tiene("atacar"), "bomba de baba")
	_ok(not D.hoja("altar_mapa", "activar").is_empty() and not D.hoja("esqueleto_rompedor", "morir").is_empty(), "altar y esqueletos animados")
	p.queue_free()
	await process_frame
	D.progreso = real
	O.v["npc_mapa"] = true
	Engine.remove_meta("torre_prueba")
	print("MUNDO231 OK" if fallos == 0 else "MUNDO231 FALLOS=%d" % fallos)
	quit()
