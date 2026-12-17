extends SceneTree
## 0.20.1: encargos de los NPC, voces, marcos del original, Snarl, Bill, Jynx y el Constructo de la archimaga.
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
	var H = load("res://scripts/core/historia.gd")
	var T = load("res://scripts/core/torre.gd")
	var J = load("res://scripts/juego/jefes.gd")
	var real: Dictionary = D.progreso.duplicate(true)
	D.progreso = D.PROGRESO_NUEVO.duplicate(true)
	T.t()["historia"] = {}
	T.t()["recursos"] = {}
	T.t()["escaneado"] = {}
	# recursos: voces y marcos
	for v in H.D().voces:
		for i in int(H.D().voces[v]):
			_ok(ResourceLoader.exists("res://assets/audio/vz_%s_%d.ogg" % [v, i + 1]), "voz %s %d" % [v, i + 1])
	for k in H.D().npcs:
		var n: Dictionary = H.D().npcs[k]
		_ok(ResourceLoader.exists(str(n.marco_cuerpo)) and ResourceLoader.exists(str(n.marco_cola)), "marco de " + k)
	# Hilda: chatarra -> arcana -> cañón de mobiliario y Horno
	H.marcar("Hilda-0")
	H.marcar("Hilda-1")
	var c: Dictionary = H.conversar("hilda")
	_ok(H.aceptado("hilda_chatarra") and str(c.aviso).begins_with("Encargo nuevo"), "Hilda pide chatarra")
	_ok(not H.puede_entregar(H.encargo("hilda_chatarra")), "sin hierro no se entrega")
	T.sumar({"hierro": 12})
	_ok(H.tiene_nuevo("hilda"), "con el hierro, Hilda tiene algo")
	c = H.conversar("hilda")
	_ok(H.hecho_encargo("hilda_chatarra") and T.cantidad("hierro") == 2, "entrega la chatarra (%d)" % T.cantidad("hierro"))
	_ok(H.encargo_de("hilda").get("id", "") == "hilda_arcana", "luego el regalo de la arcana")
	H.conversar("hilda")
	D.progreso["arcana"] = 500
	T.sumar({"arcana": 0})
	H.conversar("hilda")
	_ok(H.hecho_encargo("hilda_arcana") and T.nivel_edificio("horno") >= 1 and H.bono("escaneo") > 0.2, "cañón de mobiliario y Horno")
	# Armero: tres cultos escaneados -> descuento
	H.conversar("armero")
	for cu in ["hierro", "plomo", "acero"]:
		T.t().escaneado["enemigo:pistolero_%s_rifle" % cu] = {"tipo": "enemigo", "nombre": "x"}
	H.conversar("armero")
	_ok(H.hecho_encargo("armero_planos") and H.bono("descuento_armero") >= 0.2, "planos del Armero: descuento")
	# Faunaby: escaneos nuevos desde que lo aceptas
	H.conversar("faunaby")
	_ok(not H.puede_entregar(H.encargo("faunaby")), "Faunaby espera escaneos")
	T.sumar_stat("escaneos", 8)
	H.conversar("faunaby")
	_ok(H.hecho_encargo("faunaby") and H.cumple("encargo:faunaby"), "Faunaby cumplido y su misión")
	# Darnaby: se muda al liberarlo
	H.conversar("darnaby")
	T.sumar({"madera": 8, "hierro": 4})
	H.conversar("darnaby")
	_ok(H.hecho_encargo("darnaby") and "darnaby" in H.vecinos(), "Darnaby liberado se muda a la Torre")
	# partida: precio del Armero con descuento, jefes propios
	D.region = "imperium"
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.en_pausa = true
	var op := {"tipo": "pocion", "id": str(D.objetos.pociones.keys()[0])}
	var con: int = p.obj.precio(op)
	H.t().bonos["descuento_armero"] = 0.0
	var sin: int = p.obj.precio(op)
	_ok(con < sin, "descuento del Armero (%d < %d)" % [con, sin])
	H.t().bonos["descuento_armero"] = 0.2
	var propios := {}
	var mini_c := false
	for j in D.jefes:
		if str(j.get("jefe_id", "")) in ["jynx", "bill"]:
			propios[str(j.jefe_id)] = j
		if str(j.get("jefe_id", "")) == "constructo_archimaga" and bool(j.get("minijefe", false)):
			mini_c = true
	_ok(propios.size() == 2 and float(propios.jynx.minuto) == 10.0 and float(propios.bill.minuto) == 20.0, "Jynx y Bill con IA propia en su minuto")
	_ok(mini_c, "Constructo de la archimaga como minijefe")
	p.jugador.vida_max = 1e9
	p.jugador.vida = 1e9
	for k in ["jynx", "bill"]:
		var e = p.aparecer(str(propios[k].base), p.jugador.position + Vector2(250, 0), propios[k])
		_ok(e.ia == "jefe_original" and e.jefe, "%s es jefe con IA propia" % k)
		var at := {}
		for i in 500:
			e.paso(1.0 / 30.0)
			if e._ataque != "": at[e._ataque] = true
			if i == 250: e.vida = e.vida_max * 0.4
		_ok(at.size() >= 2 and e._fase == 2, "%s ataca y cambia de fase (%s)" % [k, at.keys()])
		e._aguante = 1e12
		e.herir(e.vida_max * 10.0, Vector2.ZERO, "", false)
		_ok(int(J.vencidos().get(k, 0)) >= 1, "%s vencido para el Grimorio" % k)
	p.queue_free()
	await process_frame
	D.region = "wastes"
	p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.en_pausa = true
	var sn: Dictionary = {}
	for j in D.jefes:
		if str(j.get("jefe_id", "")) == "snarl": sn = j
	_ok(not sn.is_empty() and float(sn.minuto) == 15.0, "Snarl en los Yermos, minuto 15")
	if not sn.is_empty():
		p.jugador.vida_max = 1e9
		p.jugador.vida = 1e9
		var e = p.aparecer(str(sn.base), p.jugador.position + Vector2(250, 0), sn)
		if sn.get("elite", false): e.hacer_elite("vida")
		var at := {}
		for i in 400:
			e.paso(1.0 / 30.0)
			if e._ataque != "": at[e._ataque] = true
		_ok(at.size() >= 2, "Snarl ataca (%s)" % [at.keys()])
	p.queue_free()
	await process_frame
	D.progreso = real
	O.v["npc_mapa"] = true
	Engine.remove_meta("torre_prueba")
	print("NPC201 OK" if fallos == 0 else "NPC201 FALLOS=%d" % fallos)
	quit()
