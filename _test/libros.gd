extends SceneTree
## 0.22 y 0.22.1: libros (encontrar, leer, escuelas, carteles de «Se busca», atriles del mapa, lector) y el
## Grimorio (páginas, porcentaje, tramos y bonos que llegan a la partida).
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
	var L = load("res://scripts/core/libros.gd")
	var G = load("res://scripts/core/grimorio.gd")
	var T = load("res://scripts/core/torre.gd")
	var J = load("res://scripts/juego/jefes.gd")
	var real: Dictionary = D.progreso.duplicate(true)
	D.progreso = D.PROGRESO_NUEVO.duplicate(true)
	T.t()["libros"] = {}
	T.t()["escaneado"] = {}
	# datos
	_ok(L.total() >= 45, "libros (%d)" % L.total())
	for l in L.D().libros:
		_ok(str(l.texto).length() > 60 and str(l.titulo) != "", "libro con texto y título: " + str(l.id))
		_ok(ResourceLoader.exists(str(l.lomo)), "lomo de " + str(l.id))
	for e in L.D().escuelas:
		var ed: Dictionary = L.D().escuelas[e]
		_ok(ResourceLoader.exists(str(ed.estante)), "estante de " + e)
	# encontrar y leer
	var b0: Dictionary = T.bonos_partida()
	_ok(L.encontrar("book-alchemist-01") != "" and L.encontrar("book-alchemist-01") == "", "encontrar una vez")
	var a0: int = T.cantidad("arcana")
	_ok(not L.leer("book-alchemist-01").is_empty() and L.leer("book-alchemist-01").is_empty(), "leer da premio una vez")
	_ok(T.cantidad("arcana") > a0, "leer da arcana")
	_ok(L.leer("book-alchemist-02").is_empty(), "no se lee lo que no has encontrado")
	for l in L.de_escuela("alquimista"):
		L.encontrar(str(l.id))
		L.leer(str(l.id))
	_ok(L.escuela_completa("alquimista") and float(T.bonos_partida().get("oro", 0.0)) > float(b0.get("oro", 0.0)), "escuela completa: bono de oro en la partida")
	# atriles: la escuela y el volumen de la región
	_ok(L.siguiente_de_atril("general", "fell") == "book-general-02", "atril general del Páramo: su volumen")
	_ok(L.siguiente_de_atril("alquimista", "fell") != "" and L.libro(L.siguiente_de_atril("alquimista", "fell")).escuela != "alquimista", "escuela completa: el atril da otro")
	# carteles de «Se busca»
	_ok(L.cartel_jinete("isa") == ["Se busca: Isa Gladwell, Mecantadora"], "cartel de Isa")
	for k in ["orion", "kolanna"]:
		L.cartel_jinete(k)
	var ult: Array = L.cartel_jinete("talia")
	_ok(ult.size() == 2 and L.encontrado("WantedHilda"), "con los cuatro, el de Hilda")
	# en la partida: atril y cartel al vencer
	T.t()["libros"] = {}
	D.region = "imperium"
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.jugador.vida_max = 1e9
	p.jugador.vida = 1e9
	var at: Dictionary = p.libros_mapa.atriles[0]
	at.t = 0.0
	p.libros_mapa.paso(0.1)
	_ok(at.pos != Vector2.INF and not p.obj.senales().is_empty(), "atril en el mapa con flecha")
	p.jugador.position = at.pos
	p.libros_mapa.paso(0.1)
	_ok(at.hecho and L.cuantos_encontrados() == 1, "al acercarte te llevas el libro")
	var e = J.aparecer_jefe(p, "isa", p.jugador.position + Vector2(200, 0))
	e._aguante = 1e12
	e.herir(e.vida_max * 10.0, Vector2.ZERO, "", false)
	_ok(L.encontrado("WantedIsa"), "vencer a Isa da su cartel")
	p.queue_free()
	await process_frame
	# Grimorio
	T.t()["escaneado"] = {}
	_ok(G.D().orden.size() == 6, "6 páginas")
	for k in G.D().orden:
		_ok(G.entradas(k).size() > 0, "página con entradas: " + k)
		for x in G.entradas(k):
			_ok(str(x.icono) == "" or ResourceLoader.exists(str(x.icono)), "icono de %s/%s" % [k, x.id])
	_ok(G.progreso("enemigos")[0] == 0, "nada descubierto al empezar")
	var ents: Array = G.entradas("enemigos")
	for i in int(ceil(ents.size() * 0.5)):
		var c := str(ents[i].cond)
		if c.begins_with("escan:"):
			T.t().escaneado[c.substr(6)] = {"tipo": "enemigo", "nombre": "x"}
		else:
			T.t().escaneado["enemigo:" + c.substr(14).split("|")[0].substr(8) + "_pistol"] = {"tipo": "enemigo", "nombre": "x"}
	_ok(G.porcentaje("enemigos") >= 0.5 and G.tramos("enemigos") == 2, "50 %% de enemigos: 2 tramos (%.2f)" % G.porcentaje("enemigos"))
	_ok(float(G.bonos().get("experiencia", 0.0)) >= 0.02, "bono de experiencia del Grimorio")
	J.vencidos()["isa"] = 1
	_ok(G.descubierta("vencido:isa"), "jefe vencido descubierto")
	_ok(G.progreso("libros")[0] == L.cuantos_leidos(), "página de libros = leídos")
	# la Torre: Biblioteca, Grimorio y lector (cabe en horizontal y en vertical)
	var tu = load("res://scripts/ui/torre_ui.gd").new()
	root.add_child(tu)
	for i in 3: await process_frame
	tu.abrir("biblioteca")
	await process_frame
	tu.abrir("grimorio")
	await process_frame
	L.encontrar("book-general-02")
	for tam in [Vector2i(1280, 720), Vector2i(720, 1280)]:
		root.get_window().size = tam
		root.content_scale_size = tam
		await process_frame
		var lx = load("res://scripts/ui/lector.gd").abrir(tu, "book-general-02")
		for i in 3: await process_frame
		var vp: Vector2 = lx.get_viewport_rect().size
		var r := Rect2(lx._caja.position, lx._caja.size)
		_ok(r.position.x >= 0 and r.end.x <= vp.x + 1 and r.end.y <= vp.y, "lector dentro de la pantalla %s (%s)" % [tam, r])
		_ok(L.leido("book-general-02"), "abrir el lector lo marca leído")
		var id0: String = lx.id
		lx._mover(1)
		_ok(lx.id != id0 or L.cuantos_encontrados() == 1, "pasa al siguiente libro")
		if DisplayServer.get_name() != "headless":
			lx.id = "WantedIsa"
			lx._mostrar()
			await process_frame
			await process_frame
			root.get_viewport().get_texture().get_image().save_png("/tmp/lector_%d.png" % tam.x)
			lx.id = "book-general-01"
			L.encontrar("book-general-01")
			lx._mostrar()
			await process_frame
			await process_frame
			root.get_viewport().get_texture().get_image().save_png("/tmp/lector_libro_%d.png" % tam.x)
		lx.cerrar()
	root.get_window().size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	if DisplayServer.get_name() != "headless":
		tu._pagina_grimorio = "jefes"
		tu.abrir("grimorio")
		for i in 3: await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/grimorio.png")
		tu.abrir("biblioteca")
		for i in 3: await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/biblioteca.png")
	tu.queue_free()
	D.progreso = real
	O.v["npc_mapa"] = true
	Engine.remove_meta("torre_prueba")
	print("LIBROS OK" if fallos == 0 else "LIBROS FALLOS=%d" % fallos)
	quit()
