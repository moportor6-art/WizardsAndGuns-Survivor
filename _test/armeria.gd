extends SceneTree
## 1.0.5: Armería (entrenamiento por familia de arma con carencias) y pasivas del Armero.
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
	var A = load("res://scripts/core/armeria.gd")
	var T = load("res://scripts/core/torre.gd")
	T.t()["entreno"] = {}
	var tabla := {}
	for f in D.familias_armas:
		tabla[f] = A.carencias(f)
	print("carencias: ", {"pistol": tabla.pistol, "shotgun": tabla.shotgun, "rifle": tabla.rifle, "smg": tabla.smg, "mortar": tabla.mortar, "minigun": tabla.minigun})
	_ok(tabla.pistol.is_empty(), "pistola equilibrada")
	_ok("alcance" in tabla.shotgun and "tambor" in tabla.shotgun, "trabuco: alcance y tambor")
	_ok("recarga" in tabla.rifle and "cadencia" in tabla.rifle, "carabina: recarga y cadencia")
	_ok("tambor" in tabla.mortar and "cadencia" in tabla.mortar, "varita cañón: tambor y cadencia")
	_ok("recarga" in tabla.minigun, "Esquirol: recarga")
	# coste y tope
	_ok(A.tope("shotgun", "alcance") == 8 and A.tope("shotgun", "recarga") == 5, "topes 8 y 5")
	_ok(A.coste("shotgun", "alcance") < A.coste("shotgun", "recarga"), "carencia más barata")
	# entrenar con arcana
	D.progreso["arcana"] = 100000
	for k in 12:
		A.entrenar("shotgun", "alcance")
		A.entrenar("shotgun", "tambor")
		A.entrenar("rifle", "recarga")
	_ok(A.nivel("shotgun", "alcance") == 8, "entrena hasta el tope")
	D.progreso["arcana"] = 0
	_ok(not A.entrenar("pistol", "recarga"), "sin arcana no entrena")
	# se aplica al arma en la partida
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	var j = p.jugador
	j.anadir_arma("shotgun")
	var tr = null
	for a in j.armas:
		if a.familia == "shotgun":
			tr = a
	_ok(tr != null, "trabuco en mano")
	if tr:
		var base: Dictionary = tr.datos
		print("trabuco: tambor %d -> %d · alcance %.0f" % [int(base.tambor), tr.tam_tambor(), tr.alcance()])
		_ok(tr.tam_tambor() > int(base.tambor), "tambor entrenado")
		_ok(tr.alcance() > float(base.alcance) * 32.0 * 1.35 * 1.4, "alcance entrenado (+48 %)")
	# pasivas del Armero: primero las carencias (la carabina pide recarga y cadencia)
	j.anadir_arma("rifle")
	var pa: Array = p.obj.pasivas_armero(2)
	print("pasivas del Armero: ", pa.map(func(x): return x.id))
	_ok(pa.size() == 2 and pa[0].id in ["recarga", "cadencia"], "pasivas por carencia primero")
	var op: Dictionary = pa[0]
	var pr1: int = p.obj.precio(op)
	p.oro = 100000
	op.precio = pr1
	_ok(p.obj.comprar(op), "comprar pasiva")
	_ok(j.nivel_pasiva(str(op.id)) == 1, "pasiva aplicada")
	var pr2: int = p.obj.precio({"tipo": "pasiva", "id": "vida"})
	_ok(pr2 > pr1, "la siguiente pasiva sube de precio (%d -> %d)" % [pr1, pr2])
	var st: Array = p.obj.generar_stock()
	_ok(st.any(func(x): return str(x.tipo) == "pasiva"), "el Armero vende pasivas")
	# 1.0.9: estadísticas nuevas por arma
	_ok(A.tope("pistol", "balas_extra") == 2 and A.coste("pistol", "balas_extra") == 6 * 40, "balas extra: tope 2 y 6 veces más cara")
	_ok(A.coste("pistol", "critico") == 2 * A.coste("pistol", "dano"), "críticos al doble")
	D.progreso["arcana"] = 100000
	for st2 in ["dano", "critico", "dano_critico", "vel_bala", "empuje", "elemental", "balas_extra"]:
		for k in 6:
			A.entrenar("pistol", st2)
	var pis = null
	for a in j.armas:
		if a.familia == "pistol":
			pis = a
	p.balas.clear()
	p.bal.disparar(j.position, Vector2.RIGHT, "damage-1", pis.datos)
	var bb = p.balas[0] if not p.balas.is_empty() else null
	_ok(bb != null and bb.critico >= 0.15 and float(bb.arm.dano_critico) >= 0.5 and float(bb.arm.elemental) >= 0.3, "bala con bonos de la Armería")
	print("bala: crítico %.2f · daño crítico +%.1f · elemental +%.1f · daño %.1f" % [bb.critico, bb.arm.dano_critico, bb.arm.elemental, bb.dano])
	# Gunmancer global
	for st3 in A.STATS_G:
		for k in 6:
			A.entrenar(A.GUNMANCER, st3)
	var tb: Dictionary = T.bonos_partida()
	print("gunmancer: ", tb)
	_ok(float(tb.get("armadura", 0)) >= 0.15 and float(tb.get("oro", 0)) >= 0.5 and float(tb.get("p_movimiento", 0)) >= 0.2, "bonos del Gunmancer en la partida")
	j.torre_bono = tb
	_ok(j.pasiva("movimiento") >= 0.2, "velocidad del Gunmancer en pasiva()")
	j.vida = j.vida_max
	j.invulnerable = 0.0
	tb["esquiva"] = 0.0
	j.herir(100.0)
	_ok(absf(j.vida - (j.vida_max - 100.0 * (1.0 - float(tb.armadura)))) < 0.01, "armadura reduce el daño")
	# Armero: bonos de partida
	var bo: Array = p.obj.bonos_armero(2)
	_ok(bo.size() == 2, "el Armero vende 2 bonos")
	var o0 := float(j.torre_bono.get("oro", 0.0))
	p.oro = 100000
	var opo := {"tipo": "bono_armero", "id": "oro", "actual": 0}
	opo.precio = p.obj.precio(opo)
	_ok(p.obj.comprar(opo) and float(j.torre_bono.oro) > o0, "Bolsa de la suerte suma oro")
	# 1.0.10: Esencia del Caos: niveles abisales y pasivas
	T.t()["esencia"] = 0
	_ok(not A.entrenar_abisal("shotgun", "alcance"), "sin esencia no hay nivel abisal")
	T.t()["esencia"] = 1000
	for k in 4:
		A.entrenar_abisal("shotgun", "alcance")
		A.entrenar_abisal("pistol", "balas_extra")
	_ok(A.nivel("shotgun", "alcance") == 10 and A.nivel("pistol", "balas_extra") == 2, "abisales: alcance a 10, balas extra sin abisal")
	T.t()["pasivas_caos"] = []
	for k in A.PASIVAS_CAOS:
		_ok(A.comprar_pasiva(k), "comprar %s" % k)
	_ok(A.aura() and not A.comprar_pasiva("eco"), "aura con las tres y no se compran dos veces")
	# Eco del Caos: 10 bajas -> recarga instantánea
	p.eco_listo = false
	p._eco_bajas = 0
	p.aparecer(D.enemigos.keys()[0], j.position + Vector2(160, 0))
	p._rehacer_grid()
	p.eco_listo = true
	pis.tiros = 1
	pis.recargando = 0.0
	for k in 40:
		for q in pis.esperas.size():
			pis.esperas[q] = 0.0
		pis.paso(0.016, j, p, j.position)
		if not p.eco_listo:
			break
	_ok(not p.eco_listo and pis.recargando <= 0.06, "Eco: recarga instantánea (%.2f)" % pis.recargando)
	# Tambor sobrecargado: con el tambor lleno, +15 %
	pis.recargando = 0.0
	pis.tiros = pis.tam_tambor()
	for k in pis.esperas.size():
		pis.esperas[k] = 0.0
	p.balas.clear()
	for k in 40:
		for q in pis.esperas.size():
			pis.esperas[q] = 0.0
		pis.paso(0.016, j, p, j.position)
		if not p.balas.is_empty():
			break
	var d1: float = p.balas[0].dano if not p.balas.is_empty() else 0.0
	_ok(d1 > 37.5 * 1.1, "Tambor sobrecargado +15 %% (%.1f)" % d1)
	# Segundo aliento
	p.resurrecciones = 0
	p.aliento_usado = false
	j.vivo = true
	j.invulnerable = 0.0
	j.torre_bono["esquiva"] = 0.0
	j.herir(j.vida + 999999.0)
	_ok(j.vivo and j.vida > 0.0 and p.aliento_usado, "Segundo aliento revive")
	T.t()["pasivas_caos"] = []
	T.t()["esencia"] = 0
	T.t()["entreno"] = {}
	print("ARMERIA OK" if fallos == 0 else "ARMERIA FALLOS=%d" % fallos)
	quit()
