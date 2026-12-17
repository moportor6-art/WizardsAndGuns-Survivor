extends SceneTree
## 0.6/0.7: objetos y HUD original. Comprueba:
## 1) datos: 22 pociones (0.23: +4 venenos) y 43 encantamientos con nombre, icono y efecto;
## 2) cada poción usable hace lo suyo (curar, regenerar, velocidad, mojar) y respeta su recarga;
## 3) cada encantamiento usable se equipa en su ranura, cambia su número y se quita;
## 4) cofres de madera, hierro y piedra; élites y jefes los sueltan;
## 5) el Armero: llega, vende, compra, recompra, con oro;
## 6) la interfaz: HUD con el arte original, tienda, pausa con equipo y elección de cofre sin errores.
var p: Node2D
var fallos := 0

func _ok(cond: bool, txt: String) -> void:
	if not cond:
		fallos += 1
		print("FALLA ", txt)

func _initialize():
	await process_frame
	var D = root.get_node("Datos")
	D.sin_guardar = true
	var O: Dictionary = D.objetos
	# 1) datos
	_ok(O.pociones.size() == 22, "22 pociones (hay %d)" % O.pociones.size())
	_ok(O.encantamientos.size() == 43, "43 encantamientos (hay %d)" % O.encantamientos.size())
	for k in O.pociones:
		_ok(str(O.pociones[k].nombre) != "", "poción %s sin nombre" % k)
	for k in D.pociones_usables():
		_ok(D.icono_objeto("pocion", k) != null, "icono poción %s" % k)
	for k in O.encantamientos:
		var e: Dictionary = O.encantamientos[k]
		_ok(str(e.nombre) != "" and not e.ranuras.is_empty(), "encantamiento %s" % k)
		_ok(D.icono_objeto("encantamiento", k) != null, "icono encantamiento %s" % k)
	print("pociones usables %d de %d, encantamientos usables %d de %d" % [D.pociones_usables().size(), O.pociones.size(), D.encantamientos_usables().size(), O.encantamientos.size()])
	p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	await process_frame
	p.en_pausa = true
	var j = p.jugador
	# 2) pociones
	for k in D.pociones_usables():
		j.pociones.clear(); j.estados.clear(); j.espera_pocion = 0.0; j.recalcular_bonos()
		j.vida = j.vida_max * 0.3
		var v0: float = j.vida
		var mov0: float = j.pasiva("movimiento")
		var reg0: float = j.pasiva("regen")
		var e = p.aparecer("cabricornio", j.position + Vector2(40, 0))
		e.vida = 1e6; e.velocidad = 0.0
		p._rehacer_grid()
		_ok(j.anadir_pocion(k), "añadir %s" % k)
		_ok(j.usar_pocion(0), "beber %s" % k)
		_ok(not j.usar_pocion(0) or j.pociones.is_empty(), "%s respeta la recarga" % k)
		var tipos: Array = O.pociones[k].efectos.map(func(x): return str(x.tipo))
		if "curar" in tipos:
			_ok(j.vida > v0, "%s cura" % k)
		if "velocidad" in tipos:
			_ok(j.pasiva("movimiento") > mov0, "%s da velocidad" % k)
		if "regen" in tipos:
			_ok(j.pasiva("regen") > reg0, "%s regenera" % k)
		if "agua" in tipos:
			_ok(e.mojado > 0, "%s moja" % k)
		p.quitar_enemigo(e)
	# los efectos temporales se acaban
	j.estados.clear(); j.recalcular_bonos()
	j.anadir_pocion("speedUp-1"); j.espera_pocion = 0.0; j.usar_pocion(0)
	var mov: float = j.pasiva("movimiento")
	for i in 900:
		j._estados(1.0 / 60.0)
	_ok(j.pasiva("movimiento") < mov, "el Zumo relámpago se acaba")
	# pila y cinturón lleno
	j.pociones.clear()
	for i in 30:
		j.anadir_pocion(["healing-01", "coffee-1", "regen-weak", "speedUp-1", "healing-02"][i % 5])
	_ok(j.pociones.size() == j.MAX_POCIONES, "cinturón de %d huecos" % j.MAX_POCIONES)
	_ok(int(j.pociones[0].n) <= int(O.pociones.get("healing-01").pila), "pila del original")
	# 3) encantamientos
	j.estados.clear(); j.pociones.clear()
	for k in D.encantamientos_usables():
		j.equipo.clear(); j.recalcular_bonos()
		var antes := {"vida": j.vida_max, "mochila": j.mochila_max(), "cad": j.pasiva("cadencia"), "rec": j.pasiva("recarga"), "mov": j.pasiva("movimiento"),
			"reg": j.pasiva("regen"), "ret": j.pasiva("retroceso"), "fuego": j.pasiva("fuego"), "frio": j.pasiva("frio"), "electrico": j.pasiva("electrico"),
			"veneno": j.pasiva("veneno"), "fuerza": j.pasiva("fuerza"), "orden": j.pasiva("orden")}
		j.equipar(k)
		var r: String = j.ranura_para(k)
		_ok(j.equipo.values().has(k), "%s equipado" % k)
		_ok(str(r) in O.encantamientos[k].ranuras, "%s en su ranura" % k)
		var ef: Dictionary = O.encantamientos[k].efecto
		var cambia := false
		match str(ef.tipo):
			"vida_max": cambia = j.vida_max > antes.vida
			"mochila": cambia = j.mochila_max() > antes.mochila
			"cadencia": cambia = j.pasiva("cadencia") > antes.cad
			"recarga": cambia = j.pasiva("recarga") > antes.rec
			"velocidad": cambia = j.pasiva("movimiento") > antes.mov
			"regen": cambia = j.pasiva("regen") > antes.reg
			"retroceso": cambia = j.pasiva("retroceso") > antes.ret
			"dano_elemento": cambia = j.pasiva(str(ef.elemento)) > float(antes.get(str(ef.elemento), 0.0))
			"resistencia": cambia = j.pasiva("res_" + str(ef.elemento)) > 0.0   # 0.8
			"inmunidad": cambia = j.inmune(str(ef.estado))
			"esquiva_distancia": cambia = j.pasiva("esquiva_distancia") > 0.0   # 0.11
			"esquiva_recarga": cambia = j.pasiva("esquiva_recarga") > 0.0
		_ok(cambia, "%s cambia su número (%s)" % [k, ef.tipo])
		for rr in j.equipo.keys():
			j.quitar_equipo(rr)
		_ok(j.vida_max == antes.vida and j.pasiva("cadencia") == antes.cad, "%s se quita" % k)
	# reemplazo en ranura ocupada
	j.equipo.clear(); j.recalcular_bonos()
	j.equipar("robe-maxHealth-1")
	var viejo: String = j.equipar("robe-maxHealth-5")
	_ok(viejo == "robe-maxHealth-1" and j.equipo.tunica == "robe-maxHealth-5", "reemplaza en la túnica")
	# 4) cofres
	j.pociones.clear()
	p.en_pausa = false
	p.obj.cofres.clear()
	p.obj.poner_cofre(j.position, "madera")
	p.obj.paso(0.016)
	_ok(p.obj.cofres.is_empty() and j.pociones.size() == 1, "el cofre de madera da una poción")
	p.obj.poner_cofre(j.position, "hierro")
	p.obj.paso(0.016)
	var eleccion = null
	for c in p.hud.get_children():
		if c.has_signal("elegido"):
			eleccion = c
	_ok(eleccion != null and eleccion.opciones.size() == 3 and eleccion.opciones[0].tipo == "encantamiento", "el cofre de hierro ofrece 3 encantamientos")
	if eleccion:
		await process_frame
		var elegido: String = str(eleccion.opciones[0].id)
		eleccion.elegido.emit(eleccion.opciones[0])
		_ok(j.equipo.values().has(elegido) and not p.en_pausa, "se equipa el elegido y sigue la partida")
	var e2 = p.aparecer("cabricornio", j.position + Vector2(300, 0))
	e2.elite = true
	p.obj.al_morir(e2)
	_ok(p.obj.cofres.size() == 1 and p.obj.cofres[0].tipo == "hierro", "la élite suelta un cofre de hierro")
	p.obj.cofres.clear()
	# 5) Armero
	p.oro = 5000
	p.obj.llegar_armero()
	_ok(not p.obj.armero.is_empty() and p.obj.armero.stock.size() >= 5, "el Armero trae género (%d)" % p.obj.armero.get("stock", []).size())
	var compras := 0
	for op in p.obj.armero.stock:
		var oro0: int = p.oro
		if p.obj.comprar(op):
			compras += 1
			_ok(p.oro == oro0 - int(op.precio), "cobra %s" % op.tipo)
	_ok(compras >= 4, "compras %d" % compras)
	var vend: Array = p.obj.vendibles()
	_ok(not vend.is_empty(), "hay cosas que vender")
	var oro1: int = p.oro
	p.obj.vender(vend[0])
	_ok(p.oro > oro1 and p.obj.recompra.size() == 1, "vender da oro y pasa a recompra")
	_ok(p.obj.recomprar(p.obj.recompra[0]) and p.obj.recompra.is_empty(), "recomprar")
	# 6) interfaz
	p.hud._process(0.016)
	await process_frame
	p.en_pausa = false
	p.obj.armero.fuera = false
	p.hud.abrir_tienda()
	await process_frame
	var t = p.hud._tienda
	_ok(t != null, "la tienda se abre")
	if t:
		for pes in ["vender", "recompra", "comprar"]:
			t.pestana = pes
			t._refrescar()
			await process_frame
		t.cerrar_tienda()
		await process_frame
		_ok(not p.en_pausa and p.hud._tienda == null, "la tienda se cierra")
	p.hud.abrir_pausa()
	await process_frame
	_ok(p.hud._pausa_menu != null, "pausa con equipo")
	p.hud.cerrar_pausa()
	# editor de HUD con el bloque nuevo de pociones
	p.hud.abrir_editor()
	await process_frame
	_ok(p.hud.editor != null and p.hud.bloques.has("pociones"), "editor de HUD con pociones")
	p.hud.editor.queue_free()
	await process_frame
	p.hud.jefe(e2)
	for i in 3:
		p.hud._process(0.016)
		await process_frame
	print("OBJETOS OK" if fallos == 0 else "OBJETOS FALLOS=%d" % fallos)
	quit(0)
