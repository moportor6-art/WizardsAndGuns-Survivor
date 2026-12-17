extends SceneTree
## 0.18: jefes originales. Isa, Orión y Kolanna como jefes finales con fases, ataques, sala y prueba propia;
## los minijefes del original y sus pruebas. 0.19: Talia, el Heraldo del caos (despierto e invocado), el Dios
## exiliado con sus manos, los modos del Caos y los jefes de evento.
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
	O.v["reloj_caos"] = false
	var J = load("res://scripts/juego/jefes.gd")
	var R = load("res://scripts/core/recompensas.gd")
	var T = load("res://scripts/core/torre.gd")
	var real: Dictionary = D.progreso.duplicate(true)
	D.progreso = D.PROGRESO_NUEVO.duplicate(true)
	for k in ["isa", "orion", "kolanna", "talia"]:
		var jd: Dictionary = J.D().jefes[k]
		D.region = str(jd.region)
		var p = load("res://escenas/partida.tscn").instantiate()
		root.add_child(p)
		for i in 3: await process_frame
		p.en_pausa = true
		var fin: Dictionary = {}
		var mins: Array = []
		var n_final := 0
		for j in D.jefes:
			if bool(j.get("final", false)): fin = j; n_final += 1
			if bool(j.get("minijefe", false)): mins.append(float(j.minuto))
		_ok(str(fin.get("jefe_id", "")) == k and n_final == 1, "%s: jefe final" % k)
		_ok(7.0 in mins and 17.0 in mins, "%s: minijefes en los minutos 7 y 17" % k)
		for a in ["idle", "mover", "morir"]:
			_ok(not D.hoja(str(jd.sprite), a).is_empty(), "%s: animación %s" % [k, a])
		var j = p.jugador
		j.vida_max = 1e9
		j.vida = 1e9
		var e = p.aparecer(str(fin.base), j.position + Vector2(300, 0), fin)
		e.set_meta("minuto_jefe", float(fin.minuto))
		J.abrir_sala(p, e)
		_ok(e.ia == "jefe_original" and e.jefe and not p.sala.is_empty(), "%s: aparece con su sala" % k)
		var a0: int = p.balas_enemigas.size() + p.zonas.size() + p.enemigos.size()
		var ataques := {}
		for i in 600:
			e.paso(1.0 / 30.0)
			p._mover_balas_enemigas(1.0 / 30.0)
			if e._ataque != "": ataques[e._ataque] = true
			if not e.vivo: break
		_ok(ataques.size() >= 2 and p.balas_enemigas.size() + p.zonas.size() + p.enemigos.size() > a0, "%s: ataca (%s)" % [k, ataques.keys()])
		e.vida = e.vida_max * 0.6
		e._cd = 0.0
		e.paso(0.05)
		_ok(e._fase == 2 and e.invulnerable_t > 0.0, "%s: fase 2" % k)
		var v0: float = e.vida
		e.herir(1000.0, Vector2.ZERO, "", false)
		_ok(e.vida == v0, "%s: no recibe daño al cambiar de fase" % k)
		e.invulnerable_t = 0.0
		e._estado = ""
		e.vida = e.vida_max * 0.3
		e.paso(0.05)
		_ok(e._fase == 3, "%s: fase 3" % k)
		# la sala no deja salir
		j.position = p.sala.centro + Vector2(p.sala.r + 400, 0)
		J.paso_sala(p)
		_ok(j.position.distance_to(p.sala.centro) <= p.sala.r, "%s: la sala no deja salir" % k)
		# muerte: prueba propia
		e.invulnerable_t = 0.0
		e._aguante = 1e12
		e.herir(e.vida_max * 10.0, Vector2.ZERO, "", false)
		_ok(not e.vivo, "%s: cae" % k)
		p.al_morir(e) if e.vivo else null
		_ok(int(p.pruebas_partida.get(k, 0)) == 1, "%s: su prueba de caza (%s)" % [k, p.pruebas_partida])
		J.paso_sala(p)
		_ok(p.sala.is_empty(), "%s: la sala se abre al caer" % k)
		# minijefe
		var mj: Dictionary = {}
		for x in D.jefes:
			if bool(x.get("minijefe", false)): mj = x; break
		var m = p.aparecer(str(mj.base), j.position + Vector2(200, 0), mj)
		_ok(m.elite and "Minijefe" in str(m.d.nombre), "%s: minijefe" % k)
		p.al_morir(m)
		_ok(int(p.pruebas_partida.get(D.region, 0)) >= 1, "%s: el minijefe suelta prueba de la región" % k)
		# canje
		R.pruebas()[k] = 1
		var armas0: int = T.conocidas("armas").size()
		var r: Array = R.canjear(k)
		_ok(T.conocidas("armas").size() == armas0 + 1 and str(jd.arma) in T.conocidas("armas"), "%s: su prueba da su arma (%s)" % [k, r[0]])
		p.queue_free()
		await process_frame
	await _parte_19(D, J, R)
	D.progreso = real
	O.v["reloj_caos"] = true
	Engine.remove_meta("torre_prueba")
	print("JEFES OK" if fallos == 0 else "JEFES FALLOS=%d" % fallos)
	quit()

func _pelea(p, e, pasos: int) -> Dictionary:
	var ataques := {}
	for i in pasos:
		e.paso(1.0 / 30.0)
		for m in p.enemigos:
			if m.vivo and m.ia == "mano_caos":
				m.paso(1.0 / 30.0)
		p._mover_balas_enemigas(1.0 / 30.0)
		if e._ataque != "": ataques[e._ataque] = true
		if e._estado == "" and e._fase < 4 and i % 200 == 199:
			e.vida = e.vida_max * (0.7 - 0.2 * e._fase)   # pasa por todas las fases
	return ataques

func _parte_19(D, J, R) -> void:
	# los modos empiezan cerrados
	D.progreso["modo_caos"] = "heraldo"
	D.progreso["jefes_vencidos"] = {"isa": 1, "orion": 1, "kolanna": 1}
	_ok(J.modo_activo() == "normal", "Heraldo cerrado sin los cuatro Jinetes")
	D.progreso.jefes_vencidos["talia"] = 1
	_ok(J.modo_activo() == "heraldo", "Heraldo abierto con los cuatro Jinetes")
	# modo Heraldo: jefe final invocado, que suelta el alma
	D.region = "imperium"
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.en_pausa = true
	var fin: Dictionary = {}
	for j in D.jefes:
		if bool(j.get("final", false)): fin = j
	_ok(str(fin.get("jefe_id", "")) == "heraldo", "modo Heraldo: el final es el Heraldo (%s)" % fin.get("jefe_id", ""))
	p.jugador.vida_max = 1e9
	p.jugador.vida = 1e9
	var e = p.aparecer(str(fin.base), p.jugador.position + Vector2(300, 0), fin)
	J.abrir_sala(p, e)
	var at: Dictionary = _pelea(p, e, 800)
	_ok(at.size() >= 4, "Heraldo: ataca (%s)" % [at.keys()])
	e.invulnerable_t = 0.0
	e._aguante = 1e12
	e.herir(e.vida_max * 10.0, Vector2.ZERO, "", false)
	_ok(bool(D.progreso.get("alma", false)) and J.modo_abierto("oculus"), "el Heraldo suelta el alma fracturada")
	_ok(J.lineas(p).size() >= 1, "línea del alma en la pantalla final")
	p.queue_free()
	await process_frame
	# Hacia el Oculus: el Dios exiliado con manos, 4 fases, más Caos al empezar
	D.progreso["modo_caos"] = "oculus"
	p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.en_pausa = true
	_ok(p.caos.nivel == 3, "Oculus: Caos nivel 3 al empezar")
	for j in D.jefes:
		if bool(j.get("final", false)): fin = j
	_ok(str(fin.get("jefe_id", "")) == "dios", "Oculus: el final es el Dios exiliado")
	p.jugador.vida_max = 1e9
	p.jugador.vida = 1e9
	e = p.aparecer(str(fin.base), p.jugador.position + Vector2(300, 0), fin)
	J.abrir_sala(p, e)
	at = _pelea(p, e, 1000)
	var manos := 0
	for m in p.enemigos:
		if m.vivo and m.ia == "mano_caos": manos += 1
	_ok(manos == 2, "Dios: dos manos (%d)" % manos)
	_ok(at.size() >= 4 and e._fase == 4, "Dios: 4 fases y sus ataques (%s, fase %d)" % [at.keys(), e._fase])
	e.invulnerable_t = 0.0
	e._aguante = 1e12
	e.herir(e.vida_max * 10.0, Vector2.ZERO, "", false)
	for i in 3:
		for m in p.enemigos:
			if m.vivo and m.ia == "mano_caos": m.paso(0.05)
	manos = 0
	for m in p.enemigos:
		if m.vivo and m.ia == "mano_caos": manos += 1
	_ok(manos == 0, "las manos caen con el Dios")
	_ok(int(J.vencidos().get("dios", 0)) == 1, "Dios vencido")
	p.queue_free()
	await process_frame
	D.progreso["modo_caos"] = "normal"
	# Caos despierto: Heraldo Man-o-War según el nivel
	p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.en_pausa = true
	p.jugador.vida_max = 1e9
	p.jugador.vida = 1e9
	p.caos.activo = true
	p.caos.nivel = 0
	p.caos.liberar()
	_ok(p.caos.heraldo != null and str(p.caos.heraldo.d.sprite) == "manowar_1_baby", "Caos despierto: Heraldo pequeño a nivel 0")
	var h = p.caos.heraldo
	at = _pelea(p, h, 400)
	_ok(at.size() >= 2, "Heraldo despierto ataca (%s)" % [at.keys()])
	h.invulnerable_t = 0.0
	h._aguante = 1e12
	h.herir(h.vida_max * 10.0, Vector2.ZERO, "", false)
	p.caos.paso(0.1)
	_ok(not p.caos.liberado, "al caer, el Caos retrocede")
	p.caos.nivel = 4
	p.caos.liberar()
	_ok(str(p.caos.heraldo.d.sprite) == "manowar", "nivel 4: Heraldo adulto")
	p.caos.heraldo.vivo = false
	p.caos.retroceder()
	# grieta de evento
	p.caos._evento_t = 0.0
	p.caos._eventos(0.1)
	_ok(p.caos.grieta_evento != null, "aparece la grieta de evento")
	var g = p.caos.grieta_evento
	p.jugador.position = g.position
	p.caos._eventos(0.1)
	var ev: Array = []
	for m in p.enemigos:
		if m.vivo and bool(m.d.get("evento_caos", false)): ev.append(m)
	_ok(not ev.is_empty(), "la grieta eclosiona en un jefe de evento")
	for m in ev:
		at = _pelea(p, m, 300)
		_ok(at.size() >= 1, "%s ataca (%s)" % [m.d.nombre, at.keys()])
	var t0: float = p.caos.t
	var pr0: int = int(p.pruebas_partida.get(D.region, 0))
	for m in ev:
		m._aguante = 1e12
		m.herir(m.vida_max * 10.0, Vector2.ZERO, "", false)
	_ok(p.caos.t > t0 and int(p.pruebas_partida.get(D.region, 0)) > pr0, "el jefe de evento hace retroceder el Caos y da prueba")
	# cada jefe de evento por separado
	for k in ["lanudo", "liche", "reina_evento", "mecaguardian_evento"]:
		var x = J.aparecer_jefe(p, k, p.jugador.position + Vector2(250, 0))
		_ok(x != null and x.jefe and x.ia == "jefe_original", "%s aparece" % k)
		if x:
			at = _pelea(p, x, 300)
			_ok(at.size() >= 1, "%s ataca" % k)
			x.vivo = false
	p.queue_free()
	await process_frame
