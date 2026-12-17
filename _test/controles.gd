extends SceneTree
## 0.11: controles avanzados. Esquiva con cargas, carrera, apuntado manual, cambio de arma, bala teletransportadora,
## encantamientos de esquiva, acciones del mando y botones del HUD.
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
	O.v["joystick_apuntar"] = false
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	var j = p.jugador
	var dt := 1.0 / 30.0
	# esquiva: 2 cargas, se mueve, no recibe daño en el salto, recarga una a una
	_ok(int(j.esq_cargas) == 2, "empieza con 2 cargas")
	var p0: Vector2 = j.position
	_ok(j.esquivar(Vector2.RIGHT), "primera esquiva")
	_ok(not j.herir(100.0), "no recibe daño esquivando")
	for i in 12: j.paso(dt, Vector2.ZERO)
	var d1: float = j.position.x - p0.x
	_ok(d1 > 140 and d1 < 200, "distancia de esquiva %.0f" % d1)
	_ok(j.esquivar(Vector2.RIGHT), "segunda esquiva")
	for i in 8: j.paso(dt, Vector2.ZERO)
	_ok(not j.esquivar(Vector2.RIGHT), "sin cargas no esquiva")
	for i in int(1.7 / dt): j.paso(dt, Vector2.ZERO)
	_ok(j.esq_cargas >= 1.0 and j.esq_cargas < 2.0, "recarga una carga en 1,6 s (%.2f)" % j.esq_cargas)
	# encantamiento de distancia
	j.equipar("dashForce")
	j.esq_cargas = 2.0
	p0 = j.position
	j.esquivar(Vector2.DOWN)
	for i in 12: j.paso(dt, Vector2.ZERO)
	_ok(j.position.y - p0.y > d1 * 1.3, "encantamiento: esquiva más larga (%.0f)" % (j.position.y - p0.y))
	# carrera: mantener el botón corre más rápido y no dispara
	j.esq_cargas = 2.0
	p.boton_esquiva(true)
	for i in 15: p._controles(dt, Vector2.RIGHT)
	_ok(j.corriendo, "mantener = correr")
	for i in 10: j.paso(dt, Vector2.RIGHT)   # que acabe el salto del primer toque
	p0 = j.position
	p.balas.clear()
	var balas0: int = 0
	p.aparecer(str(D.oleadas[0].tipos.keys()[0]), j.position + Vector2(200, 0))
	for i in 30: j.paso(dt, Vector2.RIGHT)
	var vel_correr: float = (j.position.x - p0.x) / 1.0
	_ok(p.balas.size() == balas0, "corriendo no dispara")
	p.boton_esquiva(false)
	_ok(not j.corriendo, "soltar deja de correr")
	p0 = j.position
	for i in 30: j.paso(dt, Vector2.RIGHT)
	var vel_andar: float = (j.position.x - p0.x) / 1.0
	_ok(vel_correr > vel_andar * 1.2, "corre más rápido (%.0f contra %.0f)" % [vel_correr, vel_andar])
	# apuntado manual: sin enemigos cerca dispara hacia donde apuntas; sin apuntar, no
	for e in p.enemigos.duplicate(): p.quitar_enemigo(e)
	p.enemigos.clear()
	p.balas.clear()
	j.position = Vector2(5000, 5000)
	j.apuntado = Vector2.ZERO
	for i in 60: j.paso(dt, Vector2.ZERO)
	_ok(p.balas.is_empty(), "sin enemigos ni apuntado no dispara")
	j.apuntado = Vector2.UP
	for i in 60: j.paso(dt, Vector2.ZERO)
	_ok(not p.balas.is_empty(), "apuntado manual dispara sin enemigos")
	if not p.balas.is_empty():
		_ok(p.balas[0].vel.normalized().dot(Vector2.UP) > 0.8, "la bala va hacia donde apuntas")
		_ok(p.balas[0].manual, "bala marcada como manual")
	# bala teletransportadora
	_ok("teleport" in p.BALAS_FUERA, "sin apuntado manual la teletransportadora no sale")
	O.v["joystick_apuntar"] = true
	_ok(not "teleport" in p.BALAS_FUERA, "con el segundo joystick sale")
	O.v["joystick_apuntar"] = false
	var destino: Vector2 = j.position + Vector2(300, 0)
	p.tiempo += 5.0
	p.teletransportar(destino)
	_ok(j.position.distance_to(destino) < 40, "teletransporte")
	# cambio de arma
	j.anadir_arma("shotgun")
	var primera: String = j.armas[0].familia
	j.cambiar_arma()
	_ok(j.armas[0].familia != primera and j.armas[-1].familia == primera, "cambio rápido de arma")
	for i in 10: j.paso(dt, Vector2.ZERO)
	_ok(j.spr.sprite_id == "gunmancer_shotgun", "el Gunmancer sostiene el trabuco (%s)" % j.spr.sprite_id)
	j.esq_cargas = 2.0
	j.esquivar(Vector2.RIGHT)
	j.paso(dt, Vector2.ZERO)
	_ok(j.spr.anim == "esquivar", "voltereta con cualquier arma (%s)" % j.spr.anim)
	for i in 10: j.paso(dt, Vector2.ZERO)
	# mando: acciones creadas y la esquiva por acción
	for a in ["mover_izq", "apuntar_der", "esquivar", "cambiar_arma", "pocion_1", "pocion_4", "pausa"]:
		_ok(InputMap.has_action(a), "acción %s" % a)
	j.esq_cargas = 2.0
	Input.action_press("esquivar")
	await process_frame
	p._controles(dt, Vector2.ZERO)
	Input.action_release("esquivar")
	_ok(j.esq_cargas < 2.0, "la acción del mando esquiva")
	# HUD: botones dentro de la pantalla
	var vp: Vector2 = root.get_visible_rect().size
	for k in ["esquiva", "arma"]:
		var b: Control = p.hud.bloques[k]
		var r := Rect2(b.position, p.hud.tam_bloque(k) * b.scale)
		_ok(Rect2(Vector2.ZERO, vp).encloses(r), "bloque %s dentro de la pantalla %s" % [k, r])
	print("CONTROLES OK" if fallos == 0 else "CONTROLES FALLOS=%d" % fallos)
	quit()
