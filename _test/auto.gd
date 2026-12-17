extends SceneTree
## 0.12: mejoras y pociones automáticas y botón AUTO.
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
	var Auto = load("res://scripts/juego/auto.gd")
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	var j = p.jugador
	# puntuación según el estilo
	O.v["auto_estilo"] = "equilibrado"
	var ops := [{"tipo": "pasiva", "id": "fuego"}, {"tipo": "subir", "id": "damage-1", "nuevo": "damage-2"}, {"tipo": "polvora", "id": D.id_polvora(D.mejoras.polvoras.jugables[0], 1)}]
	_ok(Auto.elegir(ops, p).tipo == "subir", "equilibrado: sube lo que llevas")
	j.armas[0].recamaras.append({"bala": "", "polvoras": []})
	var bal := [{"tipo": "bala", "id": "damage-1"}, {"tipo": "bala", "id": D.id_bala("fire", 1)}, {"tipo": "bala", "id": D.id_bala("summon-boulder", 1)}]
	O.v["auto_estilo"] = "elementos"
	_ok(D.familia_de(Auto.elegir(bal, p).id) == "fire", "elementos: fuego")
	O.v["auto_estilo"] = "invocaciones"
	_ok(D.familia_de(Auto.elegir(bal, p).id) == "summon-boulder", "invocaciones: roca")
	O.v["auto_estilo"] = "potencia"
	_ok(D.familia_de(Auto.elegir(bal, p).id) == "damage", "potencia: daño")
	O.v["auto_estilo"] = "equilibrado"
	j.vida = j.vida_max * 0.2
	_ok(Auto.elegir([{"tipo": "pasiva", "id": "fuego"}, {"tipo": "curar"}], p).tipo == "curar", "con poca vida, curarse")
	j.vida = j.vida_max
	# la subida de nivel se resuelve sola
	O.v["auto_mejoras"] = true
	p.mejoras_pendientes = 1
	p._abrir_mejora()
	_ok(p.en_pausa, "se abre la mejora")
	await create_timer(1.4).timeout
	_ok(not p.en_pausa and p.mejoras_pendientes == 0, "la mejora automática se aplica sola")
	# si eliges tú antes, solo cuenta la tuya
	p.mejoras_pendientes = 1
	p._abrir_mejora()
	var m = null
	for c in p.hud.get_children():
		if c.has_signal("elegido"): m = c
	var antes_rec: int = j.armas[0].recamaras.size()
	m.elegido.emit(m.opciones[0])
	await create_timer(1.4).timeout
	_ok(p.mejoras_pendientes == 0, "una sola elección (pendientes %d)" % p.mejoras_pendientes)
	O.v["auto_mejoras"] = false
	# pociones
	j.pociones.clear()
	j.anadir_pocion("coffee-1", 1)
	j.anadir_pocion("healing-02", 1)
	j.anadir_pocion("healing-04", 1)
	j.espera_pocion = 0.0
	O.v["auto_pociones"] = "no"
	j.vida = j.vida_max * 0.2
	_ok(Auto.pocion_a_beber(p) == -1, "modo no: nada")
	O.v["auto_pociones"] = "inteligente"
	O.v["auto_umbral"] = "0.4"
	var i: int = Auto.pocion_a_beber(p)
	_ok(i >= 0 and str(j.pociones[i].id).begins_with("healing"), "con poca vida, curación")
	j.vida = j.vida_max * 0.35
	O.v["auto_pociones"] = "emergencias"
	_ok(Auto.pocion_a_beber(p) == -1, "emergencias: al 35 % aún no")
	j.vida = j.vida_max
	O.v["auto_pociones"] = "inteligente"
	_ok(Auto.pocion_a_beber(p) == -1, "con vida llena y sin peligro, nada")
	var tipo: String = str(D.oleadas[0].tipos.keys()[0])
	for k in 16:
		p.aparecer(tipo, j.position + Vector2(60, 0).rotated(k * 0.4))
	p._rehacer_grid()
	i = Auto.pocion_a_beber(p)
	_ok(i >= 0 and str(j.pociones[i].id) == "coffee-1", "rodeado: café (%s)" % (j.pociones[i].id if i >= 0 else "nada"))
	# en la partida se bebe sola
	j.vida = j.vida_max * 0.2
	var n0: int = j.pociones.size()
	p.en_pausa = false
	p._auto_t = 0.0
	p._process(1.0 / 30.0)
	_ok(j.pociones.size() < n0 or j.vida > j.vida_max * 0.25, "la partida bebe sola")
	# botón AUTO
	O.v["boton_auto"] = true
	p.hud._process(0.016)
	_ok(p.hud._auto.visible, "botón AUTO visible")
	p.hud.abrir_auto()
	_ok(p.en_pausa and p.hud._panel_auto != null, "panel AUTO")
	p.hud.cerrar_auto()
	_ok(not p.en_pausa, "cerrar el panel sigue la partida")
	O.v["boton_auto"] = false
	p.hud._process(0.016)
	_ok(not p.hud._auto.visible, "botón AUTO oculto desde Mod Plus")
	O.v["boton_auto"] = true
	# 1.0.2: estilo adaptativo y botón ADAPT
	O.v["auto_estilo"] = "invocaciones"
	O.v["auto_adaptativo"] = false
	O.v["auto_mejoras"] = false
	p.hud.alternar_adaptativo()
	_ok(Auto.adaptativo() and Auto.mejoras_activas(), "ADAPT prende adaptativo y mejoras")
	p.hud._process(0.016)
	_ok(p.hud._adapt.visible and p.hud._adapt.text == "ADAPT ✓", "botón ADAPT marcado")
	for e in p.enemigos:
		e.vivo = false
	p.enemigos.clear()
	p._rehacer_grid()
	j.vida = j.vida_max
	_ok(Auto.estilo_actual(p) == "invocaciones", "adaptativo tranquilo: el estilo elegido (%s)" % Auto.estilo_actual(p))
	j.vida = j.vida_max * 0.3
	_ok(Auto.estilo_actual(p) == "defensa", "adaptativo con poca vida: defensa")
	j.vida = j.vida_max
	for k in 18:
		p.aparecer(D.enemigos.keys()[0], j.position + Vector2(80, 0).rotated(k * 0.35))
	p._rehacer_grid()
	_ok(Auto.estilo_actual(p) == "elementos", "adaptativo rodeado: elementos (%s)" % Auto.estilo_actual(p))
	p.hud.alternar_adaptativo()
	_ok(not Auto.adaptativo(), "ADAPT apaga")
	_ok(Auto.estilo_actual(p) == "invocaciones", "apagado: vuelve al estilo elegido")
	# 1.0.2: tienda sola
	O.v["auto_tienda"] = true
	p.oro = 5000
	p.obj.llegar_armero()
	var stock: Array = p.obj.armero.stock
	var c: Array = Auto.comprar_tienda(p)
	print("tienda sola: ", c, " oro ", p.oro)
	_ok(not c.is_empty() and p.oro < 5000, "tienda sola compra algo")
	var c2: Array = Auto.comprar_tienda(p)
	_ok(c2.size() < stock.size(), "no compra dos veces lo vendido")
	p.en_pausa = false
	p.obj.armero.fuera = true
	p.obj.armero.pos = j.position
	p.obj.paso(0.016)
	_ok(p.hud._tienda == null and not p.en_pausa, "tienda sola no abre la pantalla ni pausa")
	O.v["auto_tienda"] = false
	O.v["auto_adaptativo"] = false
	print("AUTO OK" if fallos == 0 else "AUTO FALLOS=%d" % fallos)
	quit()
