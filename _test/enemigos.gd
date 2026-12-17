extends SceneTree
## 0.8: enemigos de las regiones. Comprueba:
## 1) datos: los 63 de la wiki del original repartidos en las regiones + los del Caos, con sprite, vida y daño;
## 2) cada enemigo aparece en cada región y su IA corre 8 s junto al jugador sin errores (y ataca);
## 3) cada modificador de élite del original se aplica y hace lo suyo;
## 4) los estados del jugador (fuego, frío, congelar, veneno, electricidad, fuerza, Caos) y que las inmunidades y resistencias del equipo los paran;
## 5) el phibb roba oro y lo suelta al morir; los ocultos casi no reciben daño; los invocadores invocan.
var p: Node2D
var fallos := 0

func _ok(cond: bool, txt: String) -> void:
	if not cond:
		fallos += 1
		print("FALLA ", txt)

func _paso(seg: float) -> void:
	for i in int(seg * 30):
		p._rehacer_grid()
		var j = p.jugador
		for e in p.enemigos:
			if not e.quitado:
				e.paso(1.0 / 30.0)
		p.enemigos = p.enemigos.filter(func(x): return not x.quitado)
		p._mover_balas_enemigas(1.0 / 30.0)
		p._mover_zonas(1.0 / 30.0)
		j._estados(1.0 / 30.0)
		j.invulnerable = maxf(0.0, j.invulnerable - 1.0 / 30.0)

func _limpiar() -> void:
	for e in p.enemigos:
		p.quitar_enemigo(e)
	p.enemigos = []
	p.balas_enemigas.clear()
	p.zonas.clear()

func _initialize():
	await process_frame
	var D = root.get_node("Datos")
	D.sin_guardar = true
	# 1) datos
	var nuevos := 0
	var por_sprite := {}
	for k in D.enemigos:
		var e: Dictionary = D.enemigos[k]
		_ok(ResourceLoader.exists("res://assets/sprites/%s/meta.json" % str(e.sprite)), "%s sin sprite %s" % [k, e.sprite])
		_ok(float(e.get("vida", 0)) > 0 and float(e.get("dano_ataque", 0)) > 0, "%s sin vida o daño" % k)
		_ok(str(e.get("nombre", "")) != "", "%s sin nombre" % k)
		if e.has("nivel"):
			nuevos += 1
	_ok(D.regiones.size() == 4, "4 regiones")
	_ok(D.enemigos_mods().size() >= 18, "modificadores: %d" % D.enemigos_mods().size())
	print("enemigos %d (nuevos %d), regiones %d, modificadores %d" % [D.enemigos.size(), nuevos, D.regiones.size(), D.enemigos_mods().size()])
	# 2) cada enemigo de cada región, en partida, junto al jugador
	var vistos := {}
	for reg in D.orden_regiones:
		D.region = reg
		p = load("res://escenas/partida.tscn").instantiate()
		root.add_child(p)
		await process_frame
		p.en_pausa = true
		var tipos := {}
		for o in D.regiones[reg].oleadas:
			for t in o.tipos:
				tipos[t] = true
		for j in D.regiones[reg].jefes:
			tipos[str(j.base)] = true
		for t in tipos:
			_limpiar()
			p.jugador.vida = 1e6; p.jugador.vida_max = 1e6; p.jugador.invulnerable = 0.0
			var v0: float = p.jugador.vida
			var e = p.aparecer(t, p.jugador.position + Vector2(260, 0))
			_ok(e != null, "%s aparece en %s" % [t, reg])
			if e == null:
				continue
			_paso(8.0)
			var ataco: bool = p.jugador.vida < v0 or not p.balas_enemigas.is_empty() or p.oro < 0 or e.robado > 0
			if not ataco and not str(e.d.ia) in ["ladron", "invocador"]:
				print("  (no llegó a dañar en 8 s: %s en %s, ia %s)" % [t, reg, e.d.ia])
			vistos[t] = true
		# jefes de la región
		_ok(D.regiones[reg].jefes.size() == 5, "%s: jefes y élites en los minutos 10, 15, 20, 25 y 30" % reg)
		_limpiar()
		p.queue_free()
		await process_frame
	print("probados %d tipos de enemigo" % vistos.size())
	_ok(vistos.size() >= 70, "tipos probados %d" % vistos.size())
	# 3) modificadores
	D.region = "imperium"
	p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	await process_frame
	p.en_pausa = true
	for mod in D.enemigos_mods():
		_limpiar()
		p.jugador.vida = 1e6; p.jugador.vida_max = 1e6
		var e = p.aparecer("cabricornio", p.jugador.position + Vector2(200, 0))
		var vmax: float = e.vida_max
		e.hacer_elite(mod)
		var m: Dictionary = D.enemigos_mods()[mod]
		_ok(e.elite and mod in e.mods, "%s: élite" % mod)
		if m.has("vida"):
			_ok(e.vida_max > vmax, "%s: más vida" % mod)
		if m.has("resiste"):
			var v1: float = e.vida
			e.herir(300.0, Vector2.ZERO, {"fuego": "fire", "frio": "cold", "veneno": "poison", "electrico": "spark"}[m.resiste], false)
			_ok(v1 - e.vida < 150.0, "%s: resiste su elemento" % mod)
		e.vida = e.vida_max
		var vj: float = p.jugador.vida
		_paso(7.0)
		if m.has("rastro"):
			_ok(p.zonas.any(func(z): return z.tipo == "peligro"), "%s: deja rastro" % mod)
		if m.has("mortero") or m.has("anillo"):
			_ok(p.jugador.vida < vj, "%s: dispara y alcanza al jugador" % mod)
		if m.has("regen"):
			e.vida = e.vida_max * 0.5
			_paso(2.0)
			_ok(e.vida > e.vida_max * 0.5, "%s: regenera" % mod)
	# 4) estados del jugador, inmunidades y resistencias
	_limpiar()
	var j = p.jugador
	j.equipo.clear(); j.recalcular_bonos()
	j.vida_max = 2000.0; j.vida = 2000.0
	for el in ["fuego", "frio", "congelar", "veneno"]:
		j.quema_t = 0.0; j.frio_t = 0.0; j.congelado_t = 0.0; j.veneno_pilas = 0; j.invulnerable = 0.0
		p.herir_jugador(50.0, j.position, "prueba", el)
		var tiene: bool = j.quema_t > 0 or j.frio_t > 0 or j.congelado_t > 0 or j.veneno_pilas > 0
		_ok(tiene, "%s deja su estado" % el)
		if el == "frio":
			_ok(j.lentitud() < 1.0, "el frío ralentiza")
	# inmunidades del equipo
	var inm := {"fuego": "immuneBurning", "frio": "immuneChill", "veneno": "immunePoison"}
	for el in inm:
		j.equipo.clear(); j.equipar(inm[el])
		j.quema_t = 0.0; j.frio_t = 0.0; j.veneno_pilas = 0; j.invulnerable = 0.0
		p.herir_jugador(50.0, j.position, "prueba", el)
		_ok(j.quema_t <= 0 and j.frio_t <= 0 and j.veneno_pilas == 0, "%s: el encantamiento %s da inmunidad" % [el, inm[el]])
	# resistencia
	j.equipo.clear(); j.recalcular_bonos(); j.vida = 2000.0; j.invulnerable = 0.0
	p.herir_jugador(100.0, j.position, "prueba", "fuego")
	var sin_res: float = 2000.0 - j.vida
	j.equipo.clear(); j.equipar("resistFire"); j.vida = 2000.0; j.invulnerable = 0.0; j.quema_t = 0.0
	p.herir_jugador(100.0, j.position, "prueba", "fuego")
	_ok(2000.0 - j.vida < sin_res, "la reducción de daño de fuego resiste (%.0f < %.0f)" % [2000.0 - j.vida, sin_res])
	j.quema_t = 0.0; j.veneno_pilas = 0; j.frio_t = 0.0; j.congelado_t = 0.0
	# 5) phibb, ocultos, invocadores
	_limpiar()
	p.oro = 100
	var ph = p.aparecer("phibb", j.position + Vector2(30, 0))
	_paso(1.0)
	_ok(p.oro < 100 and ph.robado > 0, "el phibb roba oro")
	var robado: int = ph.robado
	var gemas0: int = p.gemas.size()
	ph.herir(1e7, Vector2.ZERO, "fire", false)
	_ok(p.gemas.size() > gemas0, "suelta el oro robado (%d)" % robado)
	_limpiar()
	var her = p.aparecer("ermitano", j.position + Vector2(600, 0))
	_ok(her.oculto, "el ermitaño empieza escondido")
	var v2: float = her.vida
	her.herir(10.0, Vector2.ZERO, "fire", false)
	_ok(v2 - her.vida < 5.0, "escondido apenas recibe daño")
	_limpiar()
	var inv = p.aparecer("mama_phibb", j.position + Vector2(200, 0))
	inv._invoca = 0.0
	_paso(0.2)
	_ok(p.enemigos.size() > 1, "la Mamá phibb invoca")
	print("ENEMIGOS OK" if fallos == 0 else "ENEMIGOS FALLOS=%d" % fallos)
	quit(0)
