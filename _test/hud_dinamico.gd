extends SceneTree
## 1.0.3: HUD dinámico (Mod Plus): cambio de arma automático, botón oculto y tambor que se desvanece.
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
	O.v["hud_dinamico"] = true
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	var j = p.jugador
	j.anadir_arma("rifle")
	_ok(j.armas.size() >= 2, "dos armas")
	var a0 = j.armas[0]
	var a1 = j.armas[1]
	for a in j.armas:
		a.recargando = 0.0
	# la de la mano recarga: pasa a la mano la que tiene balas
	a0.recargando = 1.0
	j._cambio_t = 0.0
	j._cambio_auto(0.016)
	_ok(j.armas[0] == a1, "recargando: cambia a la que tiene balas")
	# sin cambios seguidos
	a1.recargando = 1.0
	a0.recargando = 0.0
	j._cambio_auto(0.016)
	_ok(j.armas[0] == a1, "espera 1,5 s antes de volver a cambiar")
	# apagado: no cambia
	O.v["hud_dinamico"] = false
	j._cambio_t = 0.0
	j._cambio_auto(0.016)
	_ok(j.armas[0] == a1, "apagado no cambia solo")
	O.v["hud_dinamico"] = true
	# HUD: tambor visible tras el cambio, luego se desvanece y deja pasar los toques
	a1.recargando = 0.0
	for k in 10: p.hud._process(0.05)
	_ok(p.hud._tambor.modulate.a > 0.5, "tambor visible al cambiar")
	for k in 120: p.hud._process(0.05)
	_ok(p.hud._tambor.modulate.a < 0.05 and p.hud._tambor.mouse_filter == Control.MOUSE_FILTER_IGNORE, "tambor se desvanece (%.2f)" % p.hud._tambor.modulate.a)
	a1.recargando = 1.0
	for k in 10: p.hud._process(0.05)
	_ok(p.hud._tambor.modulate.a > 0.5, "tambor vuelve al recargar")
	O.v["hud_dinamico"] = false
	p.hud._process(0.05)
	_ok(p.hud._tambor.modulate.a == 1.0, "apagado: tambor siempre visible")
	print("HUD DINAMICO OK" if fallos == 0 else "HUD DINAMICO FALLOS=%d" % fallos)
	quit()
