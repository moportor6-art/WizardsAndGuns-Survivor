extends SceneTree
## 0.13: ranuras, respaldos, exportar/importar todo y partida a medias.
## Escribe en user:// de verdad, así que guarda antes los archivos del jugador y los deja como estaban al acabar.
var fallos := 0
func _ok(c: bool, t: String) -> void:
	if not c:
		fallos += 1
		print("FALLO ", t)

const ARCHIVOS := ["user://progreso.json", "user://opciones.json", "user://hud.json", "user://ranura_1.json", "user://ranura_2.json", "user://ranura_3.json",
	"user://partida_1.json", "user://partida_2.json", "user://partida_3.json"]
var _copias := {}

func _guardar_reales() -> void:
	for f in ARCHIVOS:
		_copias[f] = FileAccess.get_file_as_bytes(f) if FileAccess.file_exists(f) else null
		if FileAccess.file_exists(f) and f != "user://opciones.json":
			DirAccess.remove_absolute(f)
	var d := DirAccess.open("user://respaldos")
	_copias["respaldos"] = d.get_files() if d else PackedStringArray()

func _restaurar_reales() -> void:
	for f in ARCHIVOS:
		if _copias[f] == null:
			if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
		else:
			var w := FileAccess.open(f, FileAccess.WRITE)
			w.store_buffer(_copias[f])
	var d := DirAccess.open("user://respaldos")
	if d:
		for f in d.get_files():
			if not f in _copias["respaldos"]:
				DirAccess.remove_absolute("user://respaldos/" + f)

func _initialize() -> void:
	await process_frame
	var D = root.get_node("Datos")
	var O = root.get_node("Opciones")
	var G = load("res://scripts/core/guardado.gd")
	_guardar_reales()
	var progreso_real: Dictionary = D.progreso.duplicate(true)
	var opciones_reales: Dictionary = O.v.duplicate(true)
	D.sin_guardar = false
	O.v["buscar_al_iniciar"] = false
	O.v["ranura"] = 1
	# ranuras
	D.progreso = D.PROGRESO_NUEVO.duplicate(true)
	D.progreso.partidas = 7
	D.progreso.arcana = 123
	D.guardar_progreso()
	G.cambiar_ranura(2)
	_ok(G.activa() == 2 and int(D.progreso.partidas) == 0, "ranura 2 empieza vacía")
	D.progreso.partidas = 2
	D.guardar_progreso()
	G.cambiar_ranura(1)
	_ok(int(D.progreso.partidas) == 7 and int(D.progreso.arcana) == 123, "la ranura 1 vuelve tal cual")
	_ok(int(G.progreso_de(2).partidas) == 2, "la ranura 2 quedó guardada")
	_ok("7 partidas" in G.resumen(1) and "vacía" in G.resumen(3), "resúmenes: %s / %s" % [G.resumen(1), G.resumen(3)])
	# respaldos
	G.respaldar("prueba")
	var rs: Array = G.respaldos()
	_ok(not rs.is_empty() and int(rs[0].partidas) == 7, "hay respaldo")
	D.progreso.partidas = 99
	_ok(G.restaurar(str(rs[0].archivo)) and int(D.progreso.partidas) == 7, "restaurar el respaldo")
	for i in 12:
		G.respaldar("relleno %d" % i)
	_ok(G.respaldos().size() <= G.MAX_RESPALDOS, "como mucho 8 respaldos (%d)" % G.respaldos().size())
	# exportar / importar todo
	var t: String = G.exportar_todo()
	_ok(t.begins_with("WAG2:"), "exportar todo")
	D.progreso.partidas = 1
	G.cambiar_ranura(2)
	D.progreso.partidas = 50
	D.guardar_progreso()
	G.cambiar_ranura(1)
	_ok(G.importar(t) == "", "importar WAG2")
	_ok(int(D.progreso.partidas) == 7 and int(G.progreso_de(2).partidas) == 2, "importar deja las ranuras como estaban (%d, %d)" % [int(D.progreso.partidas), int(G.progreso_de(2).partidas)])
	_ok(G.importar("hola") != "", "texto no válido")
	_ok(G.importar(D.exportar_progreso()) == "", "sigue aceptando WAG1")
	# partida a medias
	D.region = "imperium"
	D.dificultad = 2
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 5: await process_frame
	p.en_pausa = true
	p.tiempo = 431.0
	p.nivel = 23
	p.bajas = 456
	p.oro = 789
	p._jefes_hechos.append(10.0)
	p.jugador.anadir_arma("shotgun")
	p.jugador.armas[0].recamaras = [{"bala": "fire-2", "polvoras": []}, {"bala": "damage-1", "polvoras": []}]
	p.jugador.pasivas["vida"] = 2
	p.jugador.anadir_pocion("coffee-1", 1)
	p.jugador.position = Vector2(1234, -567)
	p.mapa._gastados["prueba"] = true
	var semilla: int = p.mapa.semilla
	_ok(G.guardar_partida(p), "guardar la partida")
	_ok(G.hay_partida(), "hay partida guardada")
	p.queue_free()
	await process_frame
	var d: Dictionary = G.datos_partida()
	D.region = "fell"
	D.dificultad = 1
	var q = load("res://escenas/partida.tscn").instantiate()
	G.preparar_continuar(q, d)
	root.add_child(q)
	for i in 3: await process_frame
	q.en_pausa = true
	_ok(D.region == "imperium" and D.dificultad == 2, "región y dificultad")
	_ok(q.mapa.semilla == semilla and q.mapa._gastados.has("prueba"), "mismo mapa y lo recogido")
	_ok(absf(q.tiempo - 431.0) < 1.0 and q.nivel == 23 and q.bajas == 456 and q.oro == 789, "tiempo, nivel, bajas y oro: %.1f %d %d %d" % [q.tiempo, q.nivel, q.bajas, q.oro])
	_ok(q.jugador.armas.size() == 2 and q.jugador.armas[1].familia == "shotgun", "armas")
	_ok(str(q.jugador.armas[0].recamaras[0].bala) == "fire-2", "tambor")
	_ok(int(q.jugador.pasivas.get("vida", 0)) == 2 and q.jugador.vida_max > D.vida_jugador, "pasivas")
	_ok(q.jugador.position.distance_to(Vector2(1234, -567)) < 60, "posición")
	_ok(10.0 in q._jefes_hechos, "jefes vencidos")
	_ok(not G.hay_partida(), "al continuar se borra (se vuelve a guardar sola)")
	q._terminar(false)
	_ok(not G.hay_partida(), "al terminar no queda partida")
	# dejarlo todo como estaba
	D.sin_guardar = true
	D.progreso = progreso_real
	O.v = opciones_reales
	_restaurar_reales()
	print("GUARDADO OK" if fallos == 0 else "GUARDADO FALLOS=%d" % fallos)
	quit()
