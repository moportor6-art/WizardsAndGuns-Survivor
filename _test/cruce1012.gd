extends SceneTree
## 1.0.12: crossover con MagicCraft: la Reaper (bloqueada hasta vencer al Dios exiliado en ★★★★+), su arma, su tambor,
## la Segadora (veneno y quemadura ×2), sus animaciones y que su arma no le sale al Gunmancer.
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
	O.v["npc_mapa"] = false
	O.v["modo_libre"] = false
	var Cr = load("res://scripts/core/cruce.gd")
	var real: Dictionary = D.progreso.duplicate(true)
	D.progreso.erase("cruce")
	D.progreso["personaje"] = "reaper"
	_ok(not Cr.desbloqueado("reaper") and Cr.personaje() == "gunmancer", "la Reaper empieza bloqueada")
	D.dificultad = 3
	_ok(Cr.al_ganar("dios").is_empty(), "★★★ no basta")
	D.dificultad = 4
	_ok(Cr.al_ganar("isa").is_empty(), "otro jefe no basta")
	var l: Array = Cr.al_ganar("dios")
	_ok(l.size() == 1 and Cr.desbloqueado("reaper"), "el Dios exiliado en ★★★★ la desbloquea")
	_ok(Cr.personaje() == "reaper", "elegida")
	# animaciones
	for an in ["idle", "idle_atras", "mover", "mover_atras", "morir"]:
		_ok(not D.hoja("reaper", an).is_empty(), "animación " + an)
	for an in ["disparar", "esquivar", "dano", "beber", "victoria"]:
		_ok(not D.hoja("reaper", Cr.anim("reaper", an)).is_empty(), "alias " + an)
	_ok(D.armas.has("guadana-muerte-5") and ResourceLoader.exists("res://assets/iconos/armas/guadana-muerte-1.png"), "Guadaña de muerte y su icono")
	D.dificultad = 1
	D.region = "imperium"
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.en_pausa = true
	var j = p.jugador
	_ok(j.personaje == "reaper" and j.armas[0].familia == "guadana", "empieza con la Guadaña (%s)" % j.armas[0].familia)
	_ok(str(j.armas[0].recamaras[0].bala) == "poison-1" and "wave-1" in j.armas[0].recamaras[0].polvoras, "serpiente espectral: veneno que atraviesa y serpentea")
	_ok(j.spr.sprite_id == "reaper", "sprite de la Reaper (%s)" % j.spr.sprite_id)
	_ok(p.mult_dot == 2.0, "Segadora ×2")
	j._especial("disparar", 0.3, false)
	_ok(j.spr.sprite_id == "reaper" and j.spr.anim == "idle", "disparar usa su animación")
	# veneno x2 frente al Gunmancer
	var e = p.aparecer("aojato", j.position + Vector2(500, 0))
	e.vida = 1e6; e.vida_max = 1e6
	e.veneno = 5; e.veneno_t = 10.0
	var v0: float = e.vida
	e._estados(1.0)
	var d_reaper: float = v0 - e.vida
	p.mult_dot = 1.0
	v0 = e.vida
	e._estados(1.0)
	var d_gm: float = v0 - e.vida
	_ok(d_reaper > d_gm * 1.9, "el veneno pega el doble (%.1f frente a %.1f)" % [d_reaper, d_gm])
	# disparo
	for k in 60:
		p.aparecer("aojato", j.position + Vector2(200 + k, 0))
	p.en_pausa = false
	for k in 90:
		j.vida = j.vida_max
		p._process(1.0 / 30.0)
	_ok(p.bajas > 0 or p.balas.size() > 0, "la Guadaña dispara")
	p.queue_free()
	await process_frame
	# el Gunmancer no recibe la Guadaña
	D.progreso["personaje"] = "gunmancer"
	_ok(not Cr.familia_permitida("guadana", "gunmancer") and Cr.familia_permitida("guadana", "reaper") and Cr.familia_permitida("pistol", "reaper"), "la Guadaña solo para la Reaper")
	D.progreso = real
	O.v["npc_mapa"] = true
	print("CRUCE1012 OK" if fallos == 0 else "CRUCE1012 FALLOS=%d" % fallos)
	quit()
