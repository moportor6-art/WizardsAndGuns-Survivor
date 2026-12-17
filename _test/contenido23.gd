extends SceneTree
## 0.23: balas y pólvoras que faltaban, armas de jefe y raras, planos en cofres, venenos y estaciones de investigación.
var fallos := 0
func _ok(c: bool, t: String) -> void:
	if not c:
		fallos += 1
		print("FALLO ", t)

var p

func _tiro(bala: String, polvoras: Array, e) -> void:
	var dir: Vector2 = (e.position + Vector2(0, -e.radio * 0.7) - p.jugador.position).normalized()
	p.bal.disparar(p.jugador.position, dir, bala, Datos.armas["pistol-1-crafted"], polvoras)
	for i in 60:
		p._rehacer_grid()
		p.bal.mover(1.0 / 30.0)
		p._mover_zonas(1.0 / 30.0) if p.has_method("_mover_zonas") else null

var Datos

func _initialize() -> void:
	await process_frame
	Datos = root.get_node("Datos")
	var O = root.get_node("Opciones")
	Datos.sin_guardar = true
	Engine.set_meta("torre_prueba", true)
	O.v["buscar_al_iniciar"] = false
	O.v["npc_mapa"] = false
	O.v["reloj_caos"] = false
	var T = load("res://scripts/core/torre.gd")
	var real: Dictionary = Datos.progreso.duplicate(true)
	Datos.progreso = Datos.PROGRESO_NUEVO.duplicate(true)
	T.t()["conocidas"] = {}
	# datos
	var fams: Dictionary = Datos.mejoras.familias
	for f in ["repair", "shocker", "life", "resurrection", "summon-ground"]:
		_ok(fams.has(f) and Datos.balas.has(Datos.id_bala(f, 1)), "bala nueva " + f)
	_ok(Datos.mejoras.polvoras.jugables.size() >= 74, "74 pólvoras jugables (%d)" % Datos.mejoras.polvoras.jugables.size())
	var raras := 0
	for f in Datos.familias_armas:
		var fa: Dictionary = Datos.familias_armas[f]
		for a in fa.niveles:
			_ok(Datos.armas.has(str(a)), "arma %s/%s" % [f, a])
			_ok(ResourceLoader.exists("res://assets/iconos/armas/%s.png" % a), "icono de " + str(a))
		if fa.get("rara", false): raras += 1
	_ok(raras >= 35, "armas raras (%d)" % raras)
	# en la partida
	Datos.region = "imperium"
	p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.en_pausa = true
	p.jugador.vida_max = 1000.0
	var tipo: String = str(Datos.oleadas[0].tipos.keys()[0])
	# orden: x3 contra el Caos y borra la baba
	var c = p.aparecer("acaro", p.jugador.position + Vector2(150, 0))
	c.vida = 1e6
	c.vida_max = 1e6
	var n = p.aparecer(tipo, p.jugador.position + Vector2(0, 150))
	n.vida = 1e6
	n.vida_max = 1e6
	p.peligro(c.position, 60.0, 30.0, "caos", 10.0)
	var v0: float = c.vida
	_tiro("repair-1", [], c)
	var dc: float = v0 - c.vida
	v0 = n.vida
	_tiro("repair-1", [], n)
	var dn: float = v0 - n.vida
	_ok(dc > dn * 2.0 and dn > 0, "orden: x3 al Caos (%.0f contra %.0f)" % [dc, dn])
	var queda := false
	for z in p.zonas:
		if str(z.get("elemento", "")) == "caos" and float(z.t) < float(z.dur): queda = true
	_ok(not queda, "orden: borra la baba del Caos")
	# curativa con curación progresiva
	p.jugador.vida = 500.0
	_tiro("life", ["addhealovertime"], n)
	_ok(p.jugador.vida > 500.0 and p.jugador._cura_prog_t > 0.0, "curativa: te cura y deja curación progresiva")
	# reanimación: enemigo herido de muerte pasa a ser aliado
	var r = p.aparecer(tipo, p.jugador.position + Vector2(-150, 0))
	r.vida = r.vida_max * 0.1
	_tiro("resurrection-1", [], r)
	_ok(r.encantado > 0.0, "reanimación: aliado")
	# electrificante
	v0 = n.vida
	_tiro("shocker-1", [], n)
	_ok(n.vida < v0, "electrificante hace daño")
	# suelo: losa que frena
	_tiro("summon-ground", ["summonedEntityDuration-1"], n)
	var barro := false
	for z in p.zonas:
		if str(z.tipo) == "barro" and float(z.dur) > 8.0: barro = true
	_ok(barro, "suelo invocado con más duración")
	p._rehacer_grid()
	p._mover_zonas(0.1)
	_ok(n.barro > 0.0, "la losa frena")
	# todas las pólvoras jugables disparan sin errores
	for f in Datos.mejoras.polvoras.jugables:
		var pid: String = Datos.id_polvora(f, 1)
		_ok(pid != "", "pólvora " + f)
		if pid != "":
			_tiro("damage-1", [pid], n)
	# búsqueda de caos
	_ok(p.bal._cumple_filtro(c, 7) and not p.bal._cumple_filtro(n, 7), "búsqueda de caos")
	# pólvoras de limpieza
	p.jugador.quema_t = 3.0
	p.jugador.veneno_pilas = 5
	_tiro("damage-1", ["removefire", "removepoison"], n)
	_ok(p.jugador.quema_t <= 0.0 and p.jugador.veneno_pilas == 0, "apagafuegos y antídoto")
	# veneno arrojadizo
	var vv = p.aparecer(tipo, p.jugador.position + Vector2(40, 0))
	p.jugador.pociones.clear()
	p._rehacer_grid()
	p.jugador.anadir_pocion("poison-03")
	p.jugador.espera_pocion = 0.0
	_ok(p.jugador.usar_pocion(0) and vv.veneno > 0, "veneno arrojadizo")
	# armas raras: solo conocidas y desde el nivel 12; cofres con planos
	p.nivel = 20
	var hay_rara := false
	for i in 30:
		for o in p.opciones_mejora():
			if o.tipo == "arma_nueva" and Datos.familias_armas[o.familia].get("rara", false): hay_rara = true
	_ok(not hay_rara, "sin planos no salen armas raras")
	T.conocer("armas", "r_pistol_zodiac")
	p.jugador.armas = [p.jugador.armas[0]]
	for i in 60:
		for o in p.opciones_mejora():
			if o.tipo == "arma_nueva" and o.familia == "r_pistol_zodiac": hay_rara = true
	_ok(hay_rara, "con su plano, la rara sale al subir de nivel")
	var antes: int = T.conocidas("armas").size()
	for i in 20:
		p.obj._plano_raro(1.0)
	_ok(T.conocidas("armas").size() == antes + 20, "planos de cofre")
	# cada arma rara y de jefe dispara
	for f in Datos.familias_armas:
		if Datos.familias_armas[f].get("rara", false) or Datos.familias_armas[f].get("jefe", false):
			p.jugador.anadir_arma(f)
			var a = p.jugador.armas[p.jugador.armas.size() - 1]
			_ok(a.familia == f and a.datos.size() > 0, "arma " + f)
			a.recamaras[0].bala = "damage-1"
			for i in 20:
				a.paso(0.1, p.jugador, p, p.jugador.position)
			p.jugador.armas.pop_back()
	p.jugador.armas[0].familia = "jefe_kolanna"
	_ok(p.jugador.sprite_actual() == "gunmancer_mortar", "pose de su tipo (%s)" % p.jugador.sprite_actual())
	p.queue_free()
	await process_frame
	# estaciones de investigación
	Datos.progreso["investigado"] = {"building-fire": true}
	p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	_ok(p.mult_elemento("fuego") >= 1.06 and p.mult_elemento("frio") < 1.06, "estación de fuego: +6 % de fuego")
	p.queue_free()
	await process_frame
	Datos.progreso = real
	O.v["npc_mapa"] = true
	O.v["reloj_caos"] = true
	Engine.remove_meta("torre_prueba")
	print("CONTENIDO23 OK" if fallos == 0 else "CONTENIDO23 FALLOS=%d" % fallos)
	quit()
