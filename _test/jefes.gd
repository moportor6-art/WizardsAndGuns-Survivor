extends SceneTree
## 0.18: jefes originales. Isa, Orión y Kolanna como jefes finales con fases, ataques, sala y prueba propia;
## los minijefes del original y sus pruebas.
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
	for k in ["isa", "orion", "kolanna"]:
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
		_ok(5.0 in mins and 17.0 in mins, "%s: minijefes en los minutos 5 y 17" % k)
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
	D.progreso = real
	O.v["reloj_caos"] = true
	Engine.remove_meta("torre_prueba")
	print("JEFES OK" if fallos == 0 else "JEFES FALLOS=%d" % fallos)
	quit()
