extends SceneTree
## 0.3/0.4: armas, balas, pólvoras y reacciones. Dispara cada bala y cada pólvora contra enemigos de prueba
## y comprueba las reacciones del original (aceite + fuego, agua + frío, romper lo congelado, agua + electricidad).
var p: Node2D
var fallos := 0

func _ok(cond: bool, txt: String) -> void:
	if not cond:
		fallos += 1
		print("FALLA ", txt)

func _enemigo(pos: Vector2, tipo := "cabricornio") -> Node2D:
	var e = p.aparecer(tipo, pos)
	e.vida = 1e6; e.vida_max = 1e6
	e.velocidad = 0.0
	return e

func _limpiar() -> void:
	for e in p.enemigos:
		p.quitar_enemigo(e)
	p.enemigos = []
	p.zonas.clear()
	p.bal.balas.clear()

func _simular(seg: float) -> void:
	var n := int(seg * 60)
	for i in n:
		p._rehacer_grid()
		p.bal.mover(1.0 / 60.0)
		p._mover_zonas(1.0 / 60.0)
		for e in p.enemigos:
			e._estados(1.0 / 60.0)

func _initialize():
	await process_frame
	root.get_node("Datos").sin_guardar = true
	var D = root.get_node("Datos")
	p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	await process_frame
	p.en_pausa = true
	var j = p.jugador
	var arma: Dictionary = D.armas["pistol-1-crafted"]
	# 1) todas las familias de armas existen y disparan
	for f in D.familias_armas:
		var A = load("res://scripts/juego/arma.gd").new()
		A.iniciar(f, A.max_nivel())
		_ok(not A.datos.is_empty(), "arma %s" % f)
		_ok(A.icono() != null, "icono arma %s" % f)
	# 2) cada bala jugable impacta sin errores
	var e = _enemigo(Vector2(200, 0))
	for f in D.mejoras.familias:
		for n in range(1, D.nivel_max(f) + 1):
			var id: String = D.id_bala(f, n)
			p.bal.disparar(Vector2(100, -20), Vector2.RIGHT, id, arma)
	_simular(1.5)
	_ok(p.bal.balas.is_empty(), "las balas no se consumen")
	# 3) cada pólvora jugable se carga y modifica la bala
	var sin_mods := 0
	for f in D.mejoras.polvoras.jugables:
		var pid: String = D.id_polvora(f, 1)
		_ok(pid != "", "pólvora %s sin id" % f)
		if pid == "":
			continue
		_ok(D.icono_polvora(pid) != null, "icono pólvora %s" % pid)
		var m: Dictionary = p.bal.mods_de([pid])
		if m.is_empty():
			sin_mods += 1
			print("sin efecto: ", pid)
		p.bal.disparar(Vector2(100, -20), Vector2.RIGHT, "fire-1", arma, [pid])
	_simular(1.0)
	_ok(sin_mods == 0, "pólvoras sin efecto: %d" % sin_mods)
	_limpiar()
	# 4) área: la pólvora de área hiere al de al lado
	var a1 = _enemigo(Vector2(300, 0)); var a2 = _enemigo(Vector2(330, 10))
	p.bal.disparar(Vector2(200, -25), Vector2.RIGHT, "damage-3", arma, ["aoe-3"])
	_simular(0.4)
	_ok(a2.vida < a2.vida_max, "aoe no hiere al vecino")
	_limpiar()
	# 5) aceite + fuego: se propaga al aceitado de al lado
	var o1 = _enemigo(Vector2(300, 0)); var o2 = _enemigo(Vector2(340, 0))
	o1.aceite = 8.0; o2.aceite = 8.0
	p.bal.prender(o1, 20.0, 1, null)
	_ok(o2.quema > 0, "aceite + fuego no se propaga")
	_ok(o1.quema_dps >= 40.0, "el aceite no dobla la quemadura")
	_limpiar()
	# 6) agua + frío: congela
	var w1 = _enemigo(Vector2(300, 0))
	p.bal.mojar(w1)
	p.bal.enfriar(w1, 0.1, null)
	_ok(w1.congelado > 0, "agua + frío no congela")
	# 7) fuerza contra lo congelado: rompe
	var antes: float = w1.vida
	p.bal.disparar(Vector2(200, -25), Vector2.RIGHT, "force-2", arma)
	_simular(0.4)
	_ok(w1.congelado <= 0 and w1.vida < antes, "la fuerza no rompe el hielo")
	_limpiar()
	# 8) agua + electricidad: conduce a los mojados
	var c1 = _enemigo(Vector2(300, 0)); var c2 = _enemigo(Vector2(420, 0))
	c1.mojado = 8.0; c2.mojado = 8.0
	p.bal.disparar(Vector2(200, -25), Vector2.RIGHT, "lightning-1", arma)
	_simular(0.4)
	_ok(c2.vida < c2.vida_max, "el agua no conduce el rayo")
	_limpiar()
	# 9) búsqueda: una bala que sale desviada acaba tocando al enemigo
	var h1 = _enemigo(Vector2(300, 80))
	p.bal.disparar(Vector2(100, 40), Vector2.RIGHT, "damage-1", arma, ["homing-all"])
	_simular(1.0)
	_ok(h1.vida < h1.vida_max, "la búsqueda no gira hacia el enemigo")
	_limpiar()
	# 10) estela: deja zonas
	p.bal.disparar(Vector2(0, 0), Vector2.RIGHT, "damage-1", arma, ["trail-fire-1"])
	_simular(0.3)
	_ok(p.zonas.filter(func(z): return z.tipo == "estela").size() > 2, "la estela no deja rastro")
	_limpiar()
	# 11) mortero: cae y explota en el sitio
	var m1 = _enemigo(Vector2(300, 0))
	p.bal.disparar(Vector2(0, -30), Vector2.RIGHT, "damage-2", D.armas["mortar-1"], [], m1.position)
	_simular(1.5)
	_ok(m1.vida < m1.vida_max, "el mortero no explota")
	_limpiar()
	# 12) remates de veneno e invocaciones
	var v1 = _enemigo(Vector2(300, 0))
	v1.veneno = 20
	p.bal.disparar(Vector2(200, -25), Vector2.RIGHT, "poison-finisher-sepsis-1", arma)
	_simular(0.4)
	_ok(v1.veneno == 0 and v1.vida < v1.vida_max - 200, "la bala infecciosa no consume el veneno")
	for inv in ["summon-icewall-1", "summon-boulder", "summon-metal-sphere", "summon-thornbush"]:
		p.bal.disparar(Vector2(0, 0), Vector2.RIGHT, inv, arma)
	_simular(1.5)
	for t in ["hielo", "roca", "esfera", "espinas"]:
		_ok(p.zonas.any(func(z): return z.tipo == t), "invocación %s" % t)
	_limpiar()
	# 13) varias armas, mochila y auto-cargar
	j.anadir_arma("shotgun")
	j.anadir_arma("mortar")
	_ok(j.armas.size() == 3, "no hay 3 armas")
	j.mochila.append({"tipo": "bala", "id": "fire-1"})
	j.armas[1].recamaras.append({"bala": "", "polvoras": []})
	j.auto_cargar()
	_ok(j.mochila.is_empty() and j.armas[1].balas().has("fire-1"), "auto-cargar")
	_ok(j.cargar_polvora("aoe-1"), "cargar pólvora")
	print("POLVORAS ", "OK" if fallos == 0 else "FALLOS %d" % fallos)
	quit()
