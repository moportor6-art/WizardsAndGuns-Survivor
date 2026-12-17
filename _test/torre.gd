extends SceneTree
## 0.14 / 0.15: la Torre. Recursos, estaciones (mortero, caldero, costura, mesa de carga), inicio de partida con lo
## preparado, botín, escáner, baúl y venta; salas, bonos, resurrección, tienda, decoración, logros y la pantalla.
## Con "captura" guarda /tmp/torre_<ancho>.png (necesita pantalla).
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
	var T = load("res://scripts/core/torre.gd")
	var real: Dictionary = D.progreso.duplicate(true)
	D.progreso = D.PROGRESO_NUEVO.duplicate(true)
	D.progreso.arcana = 5000
	# recursos
	T.sumar({"hierro": 10, "madera": 10, "sal": 10, "vitae": 10, "helecho": 10, "pelaje": 10, "acero": 10, "caos": 10, "ojos": 10, "mecana": 10, "cobalto": 10, "plomo": 10})
	_ok(T.cantidad("hierro") == 10 and T.stat("recursos") == 120, "sumar recursos")
	_ok(not T.pagar({"hierro": 11}) and T.cantidad("hierro") == 10, "no se paga lo que no hay")
	_ok(T.pagar({"hierro": 2, "arcana": 100}) and T.cantidad("hierro") == 8 and T.cantidad("arcana") == 4900, "pagar")
	# estaciones
	T.conocer("polvoras", "aoe")
	T.conocer("armas", "shotgun")
	T.conocer("balas", "fire")
	var eid: String = D.encantamientos_usables()[0]
	T.conocer("encantamientos", eid)
	_ok(T.moler_polvora("aoe") and int(T.t().almacen.polvoras.get(D.id_polvora("aoe", 1), 0)) == 1, "mortero")
	_ok(T.preparar_pocion("healing-01") and int(T.t().almacen.pociones.get("healing-01", 0)) == 1, "caldero")
	_ok(T.coser(eid) and eid in T.t().cosidos and not T.coser(eid), "máquina de coser (una vez)")
	var c: Dictionary = T.carga()
	c.arma = "shotgun"
	c.bala = "fire"
	c.encantamientos = [eid]
	T.t().baul.append({"id": "coffee-1", "n": 1})
	# 0.15: salas
	T.sumar({"hierro": 10})
	_ok(T.construir("armeria") and T.nivel_edificio("armeria") == 1, "construir la Armería")
	T.sumar({"helecho": 20, "vitae": 20})
	_ok(T.construir("jardin"), "construir el Jardín")
	T.t().edificios["altar"] = 1
	_ok(is_equal_approx(T.bono_edificio("vida"), 0.04) and int(T.bono_edificio("recamaras")) == 1, "bonos de las salas")
	# inicio de partida con lo preparado
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.en_pausa = true
	var j = p.jugador
	var a0 = j.armas[0]
	_ok(a0.familia == "shotgun", "arma inicial (%s)" % a0.familia)
	_ok(str(a0.recamaras[0].bala) == "fire-1", "bala inicial (%s)" % a0.recamaras[0].bala)
	_ok(a0.recamaras.size() >= 2, "recámara de la Armería")
	_ok(D.id_polvora("aoe", 1) in a0.recamaras[0].polvoras, "pólvora del almacén")
	_ok(eid in j.equipo.values(), "encantamiento cosido")
	var ids: Array = j.pociones.map(func(x): return str(x.id))
	_ok("coffee-1" in ids and "healing-01" in ids, "pociones del baúl y del caldero (%s)" % [ids])
	_ok(T.t().almacen.pociones.is_empty() and T.t().baul.is_empty() and T.t().almacen.polvoras.is_empty(), "lo preparado se gasta")
	_ok(j.vida_max > D.vida_jugador * 1.03, "vida del Jardín")
	_ok(p.resurrecciones == 1, "altar: una resurrección")
	j.herir(j.vida_max * 5.0)
	_ok(j.vivo and p.resurrecciones == 0, "resucita una vez")
	# botín
	var tipo: String = str(D.oleadas[0].tipos.keys()[0])
	var e = p.aparecer(tipo, j.position + Vector2(400, 0))
	e.elite = true
	p.al_morir(e)
	var tot := 0
	for k in p.recursos_partida: tot += int(p.recursos_partida[k])
	_ok(tot >= 2, "la élite suelta recursos (%s)" % [p.recursos_partida])
	var jd: Dictionary = {}
	for x in D.jefes:
		if not bool(x.get("minijefe", false)): jd = x; break   # 0.18: los minijefes son élites
	var jf = p.aparecer(str(jd.base), j.position + Vector2(-400, 0), jd)
	p.al_morir(jf)
	_ok(int(p.recursos_partida.get("caos", 0)) >= 2, "el jefe suelta caos")
	T.botin_objeto(p, "imperium-iron-cogs", j.position)
	_ok(int(p.recursos_partida.get("hierro", 0)) >= 2, "los hierros del Imperium dan hierro")
	# escáner
	var n = p.aparecer(tipo, j.position + Vector2(80, 0))
	p._rehacer_grid()
	var ar0: int = p.ev_mapa.arcana
	for i in 20:
		T.paso_escaneo(p, 0.1)
	_ok(T.t().escaneado.has("enemigo:" + tipo), "escanear un enemigo")
	_ok(p.ev_mapa.arcana > ar0 and p.escaneos_partida.size() >= 1, "el escaneo da arcana")
	# fin: recursos a la Torre y baúl
	var antes: int = T.cantidad("caos")
	j.pociones = [{"id": "healing-02", "n": 5}]
	T.fin_partida(p)
	_ok(T.cantidad("caos") >= antes + 2, "los recursos pasan a la Torre")
	_ok("shotgun" in T.conocidas("armas") and "healing-02" in T.conocidas("pociones"), "se apunta lo que llevabas")
	var r: Array = T.guardar_en_baul(p)
	_ok(int(r[0]) == T.capacidad_baul() and int(r[1]) > 0 and j.pociones.is_empty(), "baúl (%d) y el resto vendido (%d)" % [int(r[0]), int(r[1])])
	# tienda, decoración y logros
	var deco: Dictionary = {}
	for d in T.D().deco:
		if int(d.precio) > 0: deco = d; break
	_ok(T.comprar(deco) and T.tiene_deco(str(deco.id)) and not T.comprar(deco), "comprar decoración (una vez)")
	T.poner_deco(0, str(deco.id))
	_ok(T.deco_puestas() == 1 and T.bonos_partida().experiencia > 0.0, "decoración puesta y su bono")
	var it: Dictionary = T.D().tienda[0]
	var h0: int = T.cantidad(str(it.recursos.keys()[0]))
	_ok(T.comprar(it) and T.cantidad(str(it.recursos.keys()[0])) > h0, "paquete de recursos")
	D.progreso.partidas = 1
	var nuevos: Array = T.revisar_logros()
	_ok(nuevos.size() >= 2 and T.logro_hecho("partida1") and T.logro_hecho("construir1"), "logros (%s)" % [nuevos])
	_ok(T.revisar_logros().is_empty(), "los logros no se repiten")
	p.queue_free()
	await process_frame
	# la pantalla de la Torre y todas sus ventanas
	var ui = load("res://scripts/ui/torre_ui.gd").new()
	root.add_child(ui)
	for i in 3: await process_frame
	for k in ["carga", "mortero", "costura", "caldero", "baul", "bestiario", "construir", "tienda", "logros"]:
		ui.abrir(k)
		await process_frame
		_ok(ui._ventana != null, "ventana %s" % k)
	if OS.get_cmdline_user_args().has("captura"):
		ui._cerrar_ventana()
		for i in 4: await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/torre_%d.png" % root.get_visible_rect().size.x)
		ui.abrir("carga")
		for i in 4: await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/torre_carga_%d.png" % root.get_visible_rect().size.x)
		ui.abrir("construir")
		for i in 4: await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/torre_construir_%d.png" % root.get_visible_rect().size.x)
	ui._elegir_deco(1)
	await process_frame
	_ok(ui._ventana != null, "elegir decoración")
	ui.queue_free()
	D.progreso = real
	Engine.remove_meta("torre_prueba")
	print("TORRE OK" if fallos == 0 else "TORRE FALLOS=%d" % fallos)
	quit()
