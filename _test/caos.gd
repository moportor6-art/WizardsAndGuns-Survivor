extends SceneTree
## 0.17: el Caos. Reloj, niveles por fragmento, grietas de emboscada, sifones, baba del devorador,
## el despertar con el Heraldo, el retroceso y el fin del mundo.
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
	O.v["reloj_caos"] = true
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.en_pausa = true
	var c = p.caos
	var j = p.jugador
	_ok(c.activo and absf(c.t - float(c.D.inicio)) < 2.0, "reloj del Caos en marcha")
	var t0: float = c.t
	c.paso(10.0)
	_ok(absf(c.t - (t0 - 10.0)) < 0.01, "cuenta atrás")
	c.sumar(60.0)
	_ok(absf(c.t - (t0 + 50.0)) < 0.01, "retrocede")
	# nivel por fragmento y enemigos más fuertes
	var tipo: String = str(D.oleadas[0].tipos.keys()[0])
	var e0 = p.aparecer(tipo, j.position + Vector2(400, 0))
	c.subir_nivel()
	c.subir_nivel()
	var e1 = p.aparecer(tipo, j.position + Vector2(-400, 0))
	_ok(absf(e1.vida_max / e0.vida_max - 1.16) < 0.01, "nivel de Caos 2: +16 %% de vida (%.3f)" % (e1.vida_max / e0.vida_max))
	_ok(absf(c.premio() - 1.2) < 0.001, "nivel de Caos 2: premio x1.2")
	# sifón
	j.anadir_pocion("reduce-chaos-weak", 1)
	j.espera_pocion = 0.0
	var t1: float = c.t
	var ip := -1
	for i in j.pociones.size():
		if str(j.pociones[i].id) == "reduce-chaos-weak": ip = i
	_ok(j.usar_pocion(ip) and c.t > t1 + 40.0, "el sifón de caos pequeño da tiempo (%.0f s)" % (c.t - t1))
	# grieta de emboscada
	var n0: int = p.enemigos.size()
	c.abrir_grieta()
	var g = null
	for e in p.enemigos:
		if e.id == "grieta_emboscada": g = e
	_ok(g != null and g.velocidad == 0.0, "grieta de emboscada (quieta)")
	if g:
		g._invoca = 0.0
		g.paso(0.1)
		_ok(p.enemigos.size() > n0 + 1, "la grieta suelta enemigos")
		var t2: float = c.t
		g.herir(g.vida_max * 10.0, Vector2.ZERO, "", false)
		_ok(c.t > t2 + 20.0, "romper la grieta frena el Caos")
	# baba del devorador
	var dv = p.aparecer("devorador", j.position + Vector2(200, 200))
	var z0: int = p.zonas.size()
	c._baba_t = 0.0
	c._baba(0.1)
	_ok(p.zonas.size() > z0 and str(p.zonas[-1].elemento) == "caos", "el devorador deja baba del Caos")
	# el despertar y el Heraldo
	c.t = 0.5
	c.paso(1.0)
	_ok(c.liberado and c.heraldo != null and c.heraldo.jefe, "¡El Caos ha despertado! con el Heraldo")
	var e2 = p.aparecer(tipo, j.position + Vector2(0, 400))
	_ok(e2.vida_max > e1.vida_max * 1.25, "con el Caos libre los enemigos son más fuertes")
	c.heraldo.herir(c.heraldo.vida_max * 50.0, Vector2.ZERO, "", false)
	for i in 40:
		c.heraldo._aguante = 1e9
		c.heraldo.herir(c.heraldo.vida_max * 50.0, Vector2.ZERO, "", false)
		if not c.heraldo.vivo: break
	c.paso(0.1)
	_ok(not c.liberado and c.nivel == 3 and c.t >= 359.0, "derrotar al Heraldo hace retroceder el Caos (nivel %d, %.0f s)" % [c.nivel, c.t])
	# guardado
	var f: Dictionary = c.foto()
	_ok(int(f.nivel) == 3, "foto del Caos")
	# fin del mundo
	c.t = 0.1
	c.paso(0.5)
	_ok(c.liberado, "vuelve a despertar")
	c.paso(200.0)
	_ok(p.terminada and p.fin_caos and not p.victoria, "el mundo se acaba: vuelves a la Torre")
	p.queue_free()
	await process_frame
	# desactivado
	O.v["reloj_caos"] = false
	var q = load("res://escenas/partida.tscn").instantiate()
	root.add_child(q)
	for i in 2: await process_frame
	q.en_pausa = true
	var tq: float = q.caos.t
	q.caos.paso(100.0)
	_ok(not q.caos.activo and q.caos.t == tq, "sin reloj del Caos en Mod Plus")
	O.v["reloj_caos"] = true
	q.queue_free()
	print("CAOS OK" if fallos == 0 else "CAOS FALLOS=%d" % fallos)
	quit()
