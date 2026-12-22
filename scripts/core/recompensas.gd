extends RefCounted
## 0.16: recompensas y desafíos (data/recompensas.json, tools/recompensas_16.py).
## - Pruebas de caza del original: los objetivos de recompensa sueltan la de su región (a veces dorada) y los
##   jefes finales una de jefe. Se canjean en la Mecana de recompensas de la Torre.
## - Tablón de objetivos: 3 contratos (región, objetivo, desafíos y premio); uno activo a la vez.
## - Desafíos con multiplicador: se eligen antes de jugar; multiplican la arcana y los recursos de la partida.
## - Misiones por región: 7 cada una, de una sola vez.
## Todo se guarda en progreso.torre: pruebas, contratos, contrato, desafios_sel, misiones, mstats.

const T := preload("res://scripts/core/torre.gd")

static func D() -> Dictionary:
	if not Engine.has_meta("recompensas_datos"):
		var f := FileAccess.open("res://data/recompensas.json", FileAccess.READ)
		var d: Dictionary = JSON.parse_string(f.get_as_text()) if f else {}
		# 0.18: las pruebas de caza de Isa, Orión y Kolanna
		var J = load("res://scripts/juego/jefes.gd")
		for k in J.D().get("pruebas", {}):
			d.pruebas[k] = J.D().pruebas[k]
		Engine.set_meta("recompensas_datos", d)
	return Engine.get_meta("recompensas_datos")

const DE_JEFE := ["isa", "orion", "kolanna", "talia"]

static func t() -> Dictionary:
	var x: Dictionary = T.t()
	for k in ["pruebas", "misiones", "mstats", "contrato"]:
		if not x.get(k) is Dictionary:
			x[k] = {}
	for k in ["contratos", "desafios_sel"]:
		if not x.get(k) is Array:
			x[k] = []
	return x

# ---------------------------------------------------------------- pruebas de caza
static func nombre_prueba(k: String) -> String:
	return str(D().pruebas.get(k, {}).get("nombre", k))

static func icono_prueba(k: String) -> Texture2D:
	return Datos.textura(str(D().pruebas.get(k, {}).get("icono", "")))

static func pruebas() -> Dictionary:
	return t().pruebas

static func total_pruebas() -> int:
	var n := 0
	for k in pruebas():
		n += int(pruebas()[k])
	return n

static func dar_prueba_partida(p: Node2D, k: String, pos: Vector2) -> void:
	p.pruebas_partida[k] = int(p.pruebas_partida.get(k, 0)) + 1
	p.hud.aviso("¡%s!" % nombre_prueba(k))
	if p.numeros.size() < 80:
		p.numeros.append([pos + Vector2(0, -60), nombre_prueba(k), 1.6, Color(1, 0.85, 0.4)])

## Objetivo de recompensa cobrado: prueba de la región (a veces dorada; dorada seguro con 2 o más desafíos)
static func al_cobrar_recompensa(p: Node2D, pos: Vector2) -> void:
	var dorada: bool = p._rng.randf() < float(D().get("prob_dorada", 0.2)) or p.desafios.size() >= 2
	dar_prueba_partida(p, "dorada" if dorada else Datos.region, pos)

static func al_morir_jefe(p: Node2D, e) -> void:
	if e.has_meta("minuto_jefe"):
		p.jefes_minutos.append(float(e.get_meta("minuto_jefe")))
		if float(e.get_meta("minuto_jefe")) >= float(Datos.b("mundo", "duracion_min", 30)):
			var propia: String = load("res://scripts/juego/jefes.gd").prueba_de(e)
			dar_prueba_partida(p, propia if propia != "" else "jefe", e.position)

## Canjear una prueba: devuelve el texto del premio y una frase de la mecana
static func canjear(k: String) -> Array:
	if int(pruebas().get(k, 0)) <= 0:
		return ["", _frase("nada")]
	pruebas()[k] = int(pruebas()[k]) - 1
	var lineas: Array = []
	var c: Dictionary = D().canje
	var region := k
	if k in ["imperium", "fell", "wastes", "barrenSea"]:
		var rid := str(T.D().region_defecto.get(k, "hierro"))
		var n := int(c.region.recursos_region)
		T.sumar({rid: n, "arcana": int(c.region.arcana)})
		lineas.append("%d %s y %d arcana" % [n, T.nombre_recurso(rid), int(c.region.arcana)])
		if randf() < float(c.region.receta):
			var nueva := _nueva(Datos.pociones_usables(), T.conocidas("pociones"))
			if nueva != "":
				T.conocer("pociones", nueva)
				lineas.append("receta: " + str(Datos.objetos.pociones[nueva].get("nombre", nueva)))
	elif k == "dorada":
		region = ["imperium", "fell", "wastes", "barrenSea"][randi() % 4]
		T.sumar(c.dorada.recursos)
		T.sumar({"arcana": int(c.dorada.arcana)})
		lineas.append("%d arcana y %s" % [int(c.dorada.arcana), T.texto_coste(c.dorada.recursos)])
		var en := _nueva(Datos.encantamientos_usables(), T.conocidas("encantamientos"))
		if en != "":
			T.conocer("encantamientos", en)
			lineas.append("encantamiento para coser: " + str(Datos.objetos.encantamientos[en].get("nombre", en)))
	elif k in DE_JEFE:   # 0.18: la prueba de Isa, Orión o Kolanna da su arma
		var J = load("res://scripts/juego/jefes.gd")
		var jd: Dictionary = J.D().jefes.get(k, {})
		region = str(jd.get("region", "imperium"))
		var arma_j := str(jd.get("arma", ""))
		if arma_j != "" and Datos.familias_armas.has(arma_j) and not arma_j in T.conocidas("armas"):
			T.conocer("armas", arma_j)
			lineas.append("su arma para la Mesa de carga: " + str(Datos.familias_armas[arma_j].nombre))
		T.sumar(c.jefe.recursos)
		T.sumar({"arcana": int(c.jefe.arcana) * 2})
		lineas.append("%d arcana y %s" % [int(c.jefe.arcana) * 2, T.texto_coste(c.jefe.recursos)])
	elif k == "jefe":
		region = "imperium"
		var esp: Array = Datos.familias_armas.keys().filter(func(f): return (bool(Datos.familias_armas[f].get("especial", false)) or f in ["minigun", "tommygun"]) and str(Datos.familias_armas[f].get("cruce", "")) == "")
		var arma := _nueva(esp, T.conocidas("armas"))
		if arma != "":
			T.conocer("armas", arma)
			lineas.append("arma para la Mesa de carga: " + str(Datos.familias_armas[arma].nombre))
		T.sumar(c.jefe.recursos)
		T.sumar({"arcana": int(c.jefe.arcana)})
		lineas.append("%d arcana y %s" % [int(c.jefe.arcana), T.texto_coste(c.jefe.recursos)])
	T.sumar_stat("pruebas_canjeadas", 1)
	T.guardar()
	return [", ".join(lineas), _frase(region)]

static func _nueva(todas: Array, conocidas: Array) -> String:
	var l: Array = todas.filter(func(x): return not x in conocidas)
	return str(l[randi() % l.size()]) if not l.is_empty() else ""

static func _frase(region: String) -> String:
	var l: Array = D().frases.get(region, D().frases.get("nada", [""]))
	return str(l[randi() % l.size()]) if not l.is_empty() else ""

# ---------------------------------------------------------------- desafíos
static func desafio(id: String) -> Dictionary:
	for x in D().desafios:
		if str(x.id) == id:
			return x
	return {}

static func multiplicador(ids: Array) -> float:
	var m := 1.0
	for id in ids:
		m *= float(desafio(str(id)).get("mult", 1.0))
	return m

static func elegidos() -> Array:
	return t().desafios_sel

static func alternar(id: String) -> void:
	var l: Array = t().desafios_sel
	if id in l:
		l.erase(id)
	else:
		l.append(id)
	T.guardar()

## Al empezar: los desafíos elegidos y los del contrato activo (si es de esta región)
static func aplicar_inicio(p: Node2D) -> void:
	var ids: Array = elegidos().duplicate()
	var c := contrato()
	if not c.is_empty() and str(c.region) == Datos.region:
		p.contrato = c.duplicate(true)
		for id in c.desafios:
			if not id in ids:
				ids.append(id)
	_poner(p, ids)

static func _poner(p: Node2D, ids: Array) -> void:
	p.desafios = ids
	p.mult_premio = multiplicador(ids)
	p.desafio_ef = {}
	for id in ids:
		var ef: Dictionary = desafio(str(id)).get("efecto", {})
		for k in ef:
			if ef[k] is bool:
				p.desafio_ef[k] = true
			else:
				p.desafio_ef[k] = float(p.desafio_ef.get(k, 1.0)) * float(ef[k])
	if p.desafio_ef.has("vida_jugador"):
		p.jugador.torre_bono["vida_pct"] = float(p.jugador.torre_bono.get("vida_pct", 0.0)) - (1.0 - float(p.desafio_ef.vida_jugador))
		p.jugador.recalcular_bonos()
		p.jugador.vida = p.jugador.vida_max
	if not ids.is_empty():
		p.hud.aviso("Desafíos x%.2f: %s" % [p.mult_premio, ", ".join(ids.map(func(i): return str(desafio(str(i)).get("nombre", i))))])

## Enemigo recién salido: vida, daño y velocidad de los desafíos
static func al_aparecer(p: Node2D, e) -> void:
	var ef: Dictionary = p.desafio_ef
	if ef.is_empty():
		return
	if ef.has("vida"):
		e.vida_max *= float(ef.vida)
		e.vida = e.vida_max
		e._iniciar_aguante()
	if ef.has("dano"):
		e.dano *= float(ef.dano)
	if ef.has("velocidad"):
		e.velocidad *= float(ef.velocidad)

# ---------------------------------------------------------------- contratos del Tablón
static func contrato() -> Dictionary:
	return t().contrato

static func ofertas() -> Array:
	var l: Array = t().contratos
	while l.size() < int(D().get("contratos", 3)):
		l.append(_nuevo_contrato())
	return l

static func _nuevo_contrato() -> Dictionary:
	var P = load("res://scripts/core/progresion.gd")
	var abiertas: Array = Datos.orden_regiones.filter(func(r): return P.region_abierta(r))
	var region: String = abiertas[randi() % abiertas.size()]
	var ob: Dictionary = D().objetivos[randi() % D().objetivos.size()]
	var n := int(ob.n)
	match str(ob.tipo):
		"recompensas": n = randi_range(2, 3)
		"jefe": n = [10, 20, 30][randi() % 3]
		"sobrevive": n = [15, 20, 25][randi() % 3]
		"escaneos": n = randi_range(4, 8)
		"bajas": n = randi_range(3, 8) * 500
		"fallas": n = randi_range(1, 3)
	var des: Array = []
	var lista: Array = D().desafios.map(func(x): return str(x.id))
	lista.shuffle()
	for i in randi_range(1, 2):
		des.append(lista[i])
	var mult := multiplicador(des)
	var rid := str(T.D().region_defecto.get(region, "hierro"))
	var premio := {"prueba": "dorada" if des.size() >= 2 else region, "arcana": int(round(30 * mult)), "recursos": {rid: int(round(4 * mult)), "caos": 1}}
	return {"region": region, "tipo": str(ob.tipo), "n": n, "texto": str(ob.texto).format({"n": n}), "desafios": des, "premio": premio}

static func aceptar(i: int) -> bool:
	var l := ofertas()
	if i < 0 or i >= l.size() or not contrato().is_empty():
		return false
	t()["contrato"] = l[i]
	l.remove_at(i)
	T.guardar()
	return true

static func abandonar() -> void:
	t()["contrato"] = {}
	T.guardar()

static func renovar() -> bool:
	if not T.pagar({"arcana": int(D().get("renovar", 10))}):
		return false
	t()["contratos"] = []
	ofertas()
	T.guardar()
	return true

static func progreso_contrato(p: Node2D, c: Dictionary) -> int:
	match str(c.tipo):
		"recompensas": return int(p.ev_mapa.recompensas)
		"jefe": return int(c.n) if float(c.n) in p.jefes_minutos else 0
		"sobrevive": return int(p.tiempo / 60.0)
		"escaneos": return p.escaneos_partida.size()
		"bajas": return int(p.bajas)
		"fallas": return int(p.ev_mapa.fallas)
	return 0

static func cumplido(p: Node2D, c: Dictionary) -> bool:
	return not c.is_empty() and progreso_contrato(p, c) >= int(c.n)

static func texto_contrato(c: Dictionary) -> String:
	var des: Array = c.desafios.map(func(i): return str(desafio(str(i)).get("nombre", i)))
	return "%s · %s\nDesafíos: %s (x%.2f) · Premio: %s, %d arcana y %s" % [str(Datos.regiones.get(str(c.region), {}).get("nombre", c.region)), str(c.texto),
		", ".join(des), multiplicador(c.desafios), nombre_prueba(str(c.premio.prueba)), int(c.premio.arcana), T.texto_coste(c.premio.recursos)]

## Cada 2 s en la partida: avisa al cumplir el contrato
static func paso(p: Node2D) -> void:
	if not p.contrato.is_empty() and not p.contrato_avisado and cumplido(p, p.contrato):
		p.contrato_avisado = true
		p.hud.aviso("¡Contrato cumplido! %s" % str(p.contrato.texto))
		Sonido.efecto("nivel", -4)

# ---------------------------------------------------------------- misiones
static func mstat(region: String, k: String) -> int:
	return int(t().mstats.get(region, {}).get(k, 0))

static func _mstat_sumar(region: String, k: String, n: int, maximo := false) -> void:
	if not t().mstats.get(region) is Dictionary:
		t().mstats[region] = {}
	var d: Dictionary = t().mstats[region]
	d[k] = maxi(int(d.get(k, 0)), n) if maximo else int(d.get(k, 0)) + n

static func misiones(region: String) -> Array:
	return D().misiones.get(region, [])

static func hechas(region: String) -> int:
	return misiones(region).filter(func(m): return bool(t().misiones.get(str(m.id), false))).size()

static func _dar_premio(pr: Dictionary) -> void:
	if pr.has("arcana"):
		T.sumar({"arcana": int(pr.arcana)})
	if pr.has("recursos"):
		T.sumar(pr.recursos)
	if pr.has("prueba"):
		pruebas()[str(pr.prueba)] = int(pruebas().get(str(pr.prueba), 0)) + 1

static func texto_premio(pr: Dictionary) -> String:
	var l: Array = []
	if pr.has("arcana"): l.append("%d arcana" % int(pr.arcana))
	if pr.has("recursos"): l.append(T.texto_coste(pr.recursos))
	if pr.has("prueba"): l.append(nombre_prueba(str(pr.prueba)))
	return ", ".join(l)

# ---------------------------------------------------------------- fin de partida
## Suma las pruebas, resuelve el contrato y las misiones. Devuelve las líneas para la pantalla final.
static func fin_partida(p: Node2D) -> Array:
	var lineas: Array = []
	if Datos.sin_guardar and not Engine.has_meta("torre_prueba"):
		return lineas
	var r := Datos.region
	for k in p.pruebas_partida:
		pruebas()[k] = int(pruebas().get(k, 0)) + int(p.pruebas_partida[k])
		lineas.append("%s x%d" % [nombre_prueba(k), int(p.pruebas_partida[k])])
	# contrato
	if not p.contrato.is_empty():
		if cumplido(p, p.contrato):
			_dar_premio(p.contrato.premio)
			lineas.append("¡Contrato cumplido! " + texto_premio(p.contrato.premio))
			_mstat_sumar(r, "contratos", 1)
			T.sumar_stat("contratos", 1)
			t()["contrato"] = {}
		else:
			lineas.append("Contrato sin cumplir (%d/%d): sigue en el Tablón" % [progreso_contrato(p, p.contrato), int(p.contrato.n)])
	# estadísticas de la región
	_mstat_sumar(r, "jefes", p.jefes_minutos.size())
	_mstat_sumar(r, "jefes_partida", p.jefes_minutos.size(), true)
	_mstat_sumar(r, "recompensas", int(p.ev_mapa.recompensas))
	if p.victoria:
		_mstat_sumar(r, "victorias", 1)
		_mstat_sumar(r, "dificultad", Datos.dificultad, true)
		if p.mult_premio >= 1.5:
			_mstat_sumar(r, "victoria_desafio", 1)
	for m in misiones(r):
		if bool(t().misiones.get(str(m.id), false)) or mstat(r, str(m.stat)) < int(m.n):
			continue
		t().misiones[str(m.id)] = true
		_dar_premio(m.premio)
		lineas.append("Misión: %s (%s)" % [str(m.texto), texto_premio(m.premio)])
	T.guardar()
	return lineas
