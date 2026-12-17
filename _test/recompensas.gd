extends SceneTree
## 0.16: pruebas de caza, Mecana de recompensas, contratos del Tablón, desafíos con multiplicador y misiones.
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
	var R = load("res://scripts/core/recompensas.gd")
	var T = load("res://scripts/core/torre.gd")
	var real: Dictionary = D.progreso.duplicate(true)
	D.progreso = D.PROGRESO_NUEVO.duplicate(true)
	D.region = "imperium"
	D.dificultad = 1
	# desafíos
	R.alternar("duros")
	R.alternar("fuertes")
	R.alternar("sin_pociones")
	R.alternar("sin_curacion")
	R.alternar("cristal")
	_ok(absf(R.multiplicador(R.elegidos()) - 1.3 * 1.3 * 1.2 * 1.25 * 1.5) < 0.01, "multiplicador")
	# contrato de bajas en el Imperium
	var c: Dictionary = R.ofertas()[0]
	c.region = "imperium"
	c.tipo = "bajas"
	c.n = 10
	c.desafios = ["rapidos"]
	_ok(R.aceptar(0) and not R.contrato().is_empty(), "aceptar contrato")
	_ok(not R.aceptar(0), "solo un contrato a la vez")
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.en_pausa = true
	var j = p.jugador
	_ok("rapidos" in p.desafios and "duros" in p.desafios and p.mult_premio > 3.0, "desafíos en la partida (x%.2f)" % p.mult_premio)
	_ok(j.vida_max < D.vida_jugador * 0.6, "cañón de cristal: media vida (%.0f)" % j.vida_max)
	var tipo: String = str(D.oleadas[0].tipos.keys()[0])
	var e = p.aparecer(tipo, j.position + Vector2(300, 0))
	var ef: Dictionary = p.desafio_ef
	p.desafio_ef = {}
	var e2 = p.aparecer(tipo, j.position + Vector2(-300, 0))
	p.desafio_ef = ef
	_ok(absf(e.vida_max / e2.vida_max - 1.5) < 0.01 and absf(e.dano / e2.dano - 1.4) < 0.01 and absf(e.velocidad / e2.velocidad - 1.25) < 0.01, "enemigos con vida, daño y velocidad de los desafíos")
	j.anadir_pocion("healing-01", 1)
	j.espera_pocion = 0.0
	_ok(not j.usar_pocion(0), "sin pociones")
	j.vida = 10.0
	j.curar(500.0)
	_ok(is_equal_approx(j.vida, 10.0), "sin curación")
	j.vida = j.vida_max
	# pruebas de caza
	R.al_cobrar_recompensa(p, j.position)
	_ok(p.pruebas_partida.has("dorada"), "con 2 o más desafíos la prueba es dorada (%s)" % [p.pruebas_partida])
	var jd: Dictionary = {}
	for x in D.jefes:
		if bool(x.get("final", false)): jd = x   # 0.18: el final ya no es el último de la lista
	var jf = p.aparecer(str(jd.base), j.position + Vector2(0, 300), jd)
	jf.set_meta("minuto_jefe", float(jd.minuto))
	p.al_morir(jf)
	var pj: String = str(jd.get("jefe_id", "jefe"))   # 0.18: Isa, Orión y Kolanna dan su propia prueba
	_ok(int(p.pruebas_partida.get(pj, 0)) == 1 and float(jd.minuto) in p.jefes_minutos, "el jefe final suelta prueba de jefe")
	# fin: contrato cumplido, multiplicador y misiones
	p.bajas = 20
	p.ev_mapa.recompensas = 5
	p.recursos_partida = {"hierro": 10}
	p.victoria = true
	p.terminada = false
	var ar0: int = int(D.progreso.get("arcana", 0))
	p._terminar(true)
	_ok(R.contrato().is_empty(), "contrato cumplido y cobrado")
	_ok(T.cantidad("hierro") >= 30, "recursos xmultiplicador (%d)" % T.cantidad("hierro"))
	_ok(int(R.pruebas().get("jefe", 0)) >= 1 and int(R.pruebas().get("dorada", 0)) >= 1, "pruebas a la Torre")
	_ok(R.hechas("imperium") >= 4, "misiones del Imperium (%d)" % R.hechas("imperium"))
	_ok(p.lineas_recompensas.size() >= 3, "líneas para la pantalla final")
	# canjes
	var antes: int = T.conocidas("armas").size()
	var r: Array = R.canjear("jefe")
	_ok(T.conocidas("armas").size() == antes + 1 and str(r[0]) != "" and str(r[1]) != "", "prueba de jefe: arma especial y frase")
	var enc0: int = T.conocidas("encantamientos").size()
	R.canjear("dorada")
	_ok(T.conocidas("encantamientos").size() == enc0 + 1, "prueba dorada: encantamiento")
	R.pruebas()["fell"] = 1
	var m0: int = T.cantidad("madera")
	R.canjear("fell")
	_ok(T.cantidad("madera") == m0 + 6, "prueba del Páramo: madera")
	_ok(str(R.canjear("fell")[0]) == "", "sin pruebas no hay canje")
	_ok(R.renovar() and R.ofertas().size() == 3, "renovar contratos")
	p.queue_free()
	await process_frame
	# pantallas
	var ui = load("res://scripts/ui/torre_ui.gd").new()
	root.add_child(ui)
	for i in 2: await process_frame
	for k in ["tablon", "mecana"]:
		ui.abrir(k)
		await process_frame
		_ok(ui._ventana != null, "ventana %s" % k)
	if OS.get_cmdline_user_args().has("captura"):
		ui.abrir("tablon")
		for i in 4: await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/tablon_%d.png" % root.get_visible_rect().size.x)
	ui.queue_free()
	var menu = load("res://escenas/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu._jugar()
	for i in 3: await process_frame
	var extra = menu.find_child("extra", true, false)
	_ok(extra != null and "x" in extra.get_child(0).text, "botón de desafíos en la ventana de región")
	extra.get_child(0).pressed.emit()
	await process_frame
	extra.get_child(1).pressed.emit()
	for i in 3: await process_frame
	if OS.get_cmdline_user_args().has("captura"):
		root.get_viewport().get_texture().get_image().save_png("/tmp/misiones_%d.png" % root.get_visible_rect().size.x)
	menu.queue_free()
	D.progreso = real
	Engine.remove_meta("torre_prueba")
	print("RECOMPENSAS OK" if fallos == 0 else "RECOMPENSAS FALLOS=%d" % fallos)
	quit()
