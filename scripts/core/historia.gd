extends RefCounted
## 0.20: NPC e historia (data/historia.json, tools/historia_20.py).
## - Etapas de la historia según los Jinetes vencidos o encantados, el alma fracturada y el Dios exiliado.
## - Conversaciones del original: cada NPC dice la siguiente que no has oído y que ya toca; si no queda ninguna,
##   un saludo. Lo oído se guarda en la Torre (progreso).
## - Encuentros en el mapa: un NPC de la región por partida (los que «se mudan» pasan a vivir en la Torre).
## - Las 16 misiones de la historia con sus pasos y su premio.
## - El encanto de los Jinetes (bala de Encanto con poca vida), las piezas del Batel del Vacío y los finales.

const T := preload("res://scripts/core/torre.gd")

static func D() -> Dictionary:
	if not Engine.has_meta("historia_datos"):
		var f := FileAccess.open("res://data/historia.json", FileAccess.READ)
		Engine.set_meta("historia_datos", JSON.parse_string(f.get_as_text()) if f else {})
	return Engine.get_meta("historia_datos")

static func t() -> Dictionary:
	var x: Dictionary = T.t()
	if not x.get("historia") is Dictionary:
		x["historia"] = {}
	var h: Dictionary = x.historia
	for k in ["vistas", "encantados", "piezas", "vecinos", "misiones", "cinematicas", "veces", "encargos", "bonos"]:
		if not h.get(k) is Dictionary:
			h[k] = {}
	return h

static func guardar() -> void:
	T.guardar()

static func npc(id: String) -> Dictionary:
	return D().get("npcs", {}).get(id, {})

static func nombre(id: String) -> String:
	return str(npc(id).get("nombre", id))

# ---------------------------------------------------------------- etapa de la historia
static func jinete_hecho(k: String) -> bool:
	var J = load("res://scripts/juego/jefes.gd")
	return int(J.vencidos().get(k, 0)) > 0 or bool(t().encantados.get(k, false))

static func etapa() -> int:
	var J = load("res://scripts/juego/jefes.gd")
	if int(J.vencidos().get("dios", 0)) > 0:
		return 6
	if bool(Datos.progreso.get("alma", false)):
		return 5
	var n := 0
	for k in ["isa", "orion", "kolanna", "talia"]:
		if jinete_hecho(k):
			n += 1
		else:
			break
	return n

# ---------------------------------------------------------------- conversaciones
static func conv(g: String) -> Dictionary:
	return D().get("conversaciones", {}).get(g, {})

static func vista(g: String) -> bool:
	return bool(t().vistas.get(g, false))

## La conversación que toca con un NPC: primero la historia principal, luego las demás, luego un saludo
static func siguiente(id: String) -> String:
	var e := etapa()
	var principal := ""
	var otra := ""
	var saludos: Array = []
	var pe := 99
	for g in D().get("conversaciones", {}):
		var c: Dictionary = D().conversaciones[g]
		if str(c.npc) != id:
			continue
		match str(c.get("tipo", "")):
			"saludo":
				saludos.append(g)
			"historia":
				if vista(g) or int(c.get("etapa", 0)) > e:
					continue
				if bool(c.get("principal", false)):
					if int(c.etapa) < pe:
						pe = int(c.etapa)
						principal = g
				elif otra == "":
					otra = g
	# Hilda-1 (el bucle) solo después de alguna partida más
	if principal == "Hilda-1" and int(t().veces.get("hilda", 0)) < 1:
		principal = ""
	if id == "hilda":
		var h8 := _hilda_8()
		if h8 != "":
			return h8
	if principal != "":
		return principal
	if otra != "":
		return otra
	if not saludos.is_empty():
		return str(saludos[randi() % saludos.size()])
	return ""

## Hilda en la etapa 5: los Jinetes que faltan por convencer y el Batel reparado
static func _hilda_8() -> String:
	if etapa() < 5 or not vista("Hilda-8-inicio"):
		return ""
	if listo_final_bueno() and not vista("Hilda-8-final"):
		return "Hilda-8-final"
	return ""

## Las líneas de una conversación, con quien las dice: [[npc, texto], ...]
static func lineas(g: String) -> Array:
	var c := conv(g)
	var r: Array = []
	if g == "Hilda-8":   # una línea por Jinete que falta
		var ls: Array = c.get("lineas", [])
		var i := 0
		for k in ["isa", "orion", "kolanna", "talia"]:
			if not bool(t().encantados.get(k, false)) and i < ls.size():
				r.append(["hilda", str(ls[i])])
				break
			i += 1
		return r
	for l in c.get("lineas", []):
		r.append([str(c.get("npc", "")), str(l)])
	return r

static func marcar(g: String) -> void:
	if g == "":
		return
	t().vistas[g] = true
	var n := str(conv(g).get("npc", ""))
	if n != "":
		t().veces[n] = int(t().veces.get(n, 0)) + 1
	guardar()

## ¿Tiene algo nuevo que contar? (para el «!» sobre su retrato): historia nueva, un encargo nuevo o uno listo
static func tiene_nuevo(id: String) -> bool:
	var en := encargo_de(id)
	if not en.is_empty() and (not aceptado(str(en.id)) or puede_entregar(en)):
		return true
	var g := siguiente(id)
	return g != "" and str(conv(g).get("tipo", "")) != "saludo"

# ---------------------------------------------------------------- 0.20.1: encargos de los NPC
static func encargo(id: String) -> Dictionary:
	for en in D().get("encargos", []):
		if str(en.id) == id:
			return en
	return {}

static func hecho_encargo(id: String) -> bool:
	return bool(t().encargos.get(id, {}).get("hecho", false))

static func aceptado(id: String) -> bool:
	return t().encargos.has(id)

## El encargo que tiene ahora un NPC (el siguiente de su cadena sin hacer)
static func encargo_de(npc_id: String) -> Dictionary:
	for en in D().get("encargos", []):
		if str(en.npc) != npc_id or hecho_encargo(str(en.id)) or int(en.get("etapa", 0)) > etapa():
			continue
		var bloqueado := false
		for otro in D().get("encargos", []):
			if str(otro.get("siguiente", "")) == str(en.id) and not hecho_encargo(str(otro.id)):
				bloqueado = true
		if not bloqueado:
			return en
	return {}

static func _cultos() -> int:
	var n := 0
	for c in ["hierro", "plomo", "cobalto", "acero"]:
		for k in T.t().escaneado:
			if str(k).begins_with("enemigo:pistolero_" + c) or str(k).begins_with("enemigo:bombardero_" + c):
				n += 1
				break
	return n

## Cuánto llevas de lo que pide: [llevas, pide] por cada cosa
static func avance(en: Dictionary) -> Array:
	var r: Array = []
	var pide: Dictionary = en.get("pide", {})
	for rid in pide.get("recursos", {}):
		r.append([T.cantidad(rid), int(pide.recursos[rid]), T.nombre_recurso(rid) if rid != "arcana" else "arcana"])
	if pide.has("cultos"):
		r.append([_cultos(), int(pide.cultos), "cultos escaneados"])
	if pide.has("escaneos"):
		var ini := int(t().encargos.get(str(en.id), {}).get("escaneos", T.stat("escaneos")))
		r.append([T.stat("escaneos") - ini, int(pide.escaneos), "escaneos nuevos"])
	return r

static func puede_entregar(en: Dictionary) -> bool:
	if en.is_empty() or not aceptado(str(en.id)):
		return false
	for a in avance(en):
		if int(a[0]) < int(a[1]):
			return false
	return true

static func bono(k: String) -> float:
	return float(t().bonos.get(k, 0.0))

## Entrega el encargo: paga lo que pide y da el premio; devuelve el texto del premio
static func entregar(en: Dictionary) -> String:
	var pide: Dictionary = en.get("pide", {})
	if pide.has("recursos") and not T.pagar(pide.recursos):
		return ""
	var pr: Dictionary = en.get("premio", {})
	var txt: Array = []
	if pr.has("arcana"):
		if not Datos.sin_guardar:
			Datos.ganar_arcana(int(pr.arcana))
		else:
			T.sumar({"arcana": int(pr.arcana)})
		txt.append("+%d arcana" % int(pr.arcana))
	if pr.has("recursos"):
		T.sumar(pr.recursos)
		txt.append(T.texto_coste(pr.recursos))
	if pr.has("edificio") and T.nivel_edificio(str(pr.edificio)) <= 0:
		T.t().edificios[str(pr.edificio)] = 1
	for b in ["escaneo", "descuento_armero"]:
		if pr.has(b):
			t().bonos[b] = maxf(bono(b), float(pr[b]))
	if bool(pr.get("vecino", false)):
		t().vecinos[str(en.npc)] = true
	t().encargos[str(en.id)]["hecho"] = true
	guardar()
	var extra := str(en.get("premio_texto", ""))
	return "Encargo cumplido: %s. %s%s" % [str(en.nombre), ", ".join(txt), (" · " + extra) if extra != "" else ""]

## 0.20.1: conversación completa con un NPC (encargos incluidos). Devuelve {"lineas", "aviso"}; ya marca lo visto.
static func conversar(id: String) -> Dictionary:
	var en := encargo_de(id)
	var ls: Array = []
	var aviso := ""
	if not en.is_empty() and puede_entregar(en):
		aviso = entregar(en)
		for l in en.get("hecho", []):
			ls.append([id, str(l)])
		ls.append([id, aviso])
		return {"lineas": ls, "aviso": aviso}
	var g := siguiente(id)
	var nueva := g != "" and str(conv(g).get("tipo", "")) != "saludo"
	# primero la historia principal; luego un encargo nuevo; luego lo demás
	if nueva and (bool(conv(g).get("principal", false)) or en.is_empty() or aceptado(str(en.id))):
		marcar(g)
		return {"lineas": lineas(g), "aviso": ""}
	if not en.is_empty():
		if not aceptado(str(en.id)):
			t().encargos[str(en.id)] = {"escaneos": T.stat("escaneos")}
			for l in en.get("pedir", []):
				ls.append([id, str(l)])
			aviso = "Encargo nuevo: " + str(en.nombre)
		else:
			ls.append([id, str(en.get("pedir", ["..."])[0])])
		var falta: Array = []
		for a in avance(en):
			falta.append("%s %d/%d" % [str(a[2]), mini(int(a[0]), int(a[1])), int(a[1])])
		ls.append([id, "%s. %s" % [str(en.get("progreso", "Tráeme: " + ", ".join(falta))), "Llevas: " + ", ".join(falta) if not falta.is_empty() else ""]])
		guardar()
		return {"lineas": ls, "aviso": aviso}
	marcar(g)
	return {"lineas": lineas(g), "aviso": ""}

## Los NPC que viven en la Torre (los fijos y los que se mudaron; los Jinetes encantados)
static func vecinos() -> Array:
	var r: Array = []
	for k in D().get("npcs", {}):
		var n: Dictionary = D().npcs[k]
		match str(n.get("donde", "")):
			"torre":
				r.append(k)
			"mapa":
				if bool(t().vecinos.get(k, false)):
					r.append(k)
			"jinete":
				if bool(t().encantados.get(k, false)):
					r.append(k)
	return r

## Conversación de un Jinete encantado en la Torre
static func siguiente_jinete(k: String) -> String:
	for g in D().get("conversaciones", {}):
		var c: Dictionary = D().conversaciones[g]
		if str(c.npc) == k and str(c.get("tipo", "")) == "vuelta":
			return g
	return ""

# ---------------------------------------------------------------- encuentros en el mapa
## El NPC que sale en esta partida en la región (o "" si no sale ninguno)
static func npc_de_region(region: String) -> String:
	var cand: Array = []
	var raros: Array = []
	for k in D().get("npcs", {}):
		var n: Dictionary = D().npcs[k]
		if str(n.get("donde", "")) != "mapa" or not region in n.get("regiones", []):
			continue
		if bool(t().vecinos.get(k, false)):
			continue
		if bool(n.get("raro", false)):
			raros.append(k)
		elif tiene_nuevo(k):
			cand.append(k)
	if not raros.is_empty() and randf() < 0.25:
		return str(raros[randi() % raros.size()])
	if cand.is_empty():
		return ""
	return str(cand[randi() % cand.size()])

## Al terminar de hablar con un NPC del mapa: premio y, si se muda, pasa a la Torre
static func al_hablar_mapa(id: String, g: String) -> String:
	var n := npc(id)
	var txt := ""
	if bool(n.get("se_muda", false)):
		var muda := true
		if id == "darnaby":
			muda = false   # 0.20.1: se muda al cumplir su encargo
		if muda and not bool(t().vecinos.get(id, false)):
			t().vecinos[id] = true
			txt = "%s se muda a la Torre" % nombre(id)
	guardar()
	return txt

# ---------------------------------------------------------------- misiones
static func cumple(cond: String) -> bool:
	var p := cond.split(":")
	var J = load("res://scripts/juego/jefes.gd")
	match p[0]:
		"stat": return T.stat(p[1]) >= int(p[2])
		"visto": return vista(p[1])
		"jinete": return jinete_hecho(p[1])
		"encantado": return bool(t().encantados.get(p[1], false))
		"vencido": return int(J.vencidos().get(p[1], 0)) > 0
		"alma": return bool(Datos.progreso.get("alma", false))
		"edificio": return T.nivel_edificio(p[1]) > 0
		"encargo": return hecho_encargo(p[1])
	return false

static func misiones() -> Array:
	return D().get("misiones", [])

static func pasos_hechos(m: Dictionary) -> int:
	var n := 0
	for pa in m.pasos:
		if cumple(str(pa.cond)):
			n += 1
		else:
			break
	return n

## Da los premios de las misiones recién cumplidas; devuelve sus nombres
static func revisar_misiones() -> Array:
	var r: Array = []
	for m in misiones():
		if bool(t().misiones.get(str(m.id), false)):
			continue
		if pasos_hechos(m) >= m.pasos.size():
			t().misiones[str(m.id)] = true
			var arc := int(m.get("premio", {}).get("arcana", 0))
			if arc > 0 and not Datos.sin_guardar:
				Datos.ganar_arcana(arc)
			r.append("Misión cumplida: %s (+%d arcana)" % [str(m.nombre), arc])
	if not r.is_empty():
		guardar()
	return r

static func misiones_hechas() -> int:
	var n := 0
	for m in misiones():
		if bool(t().misiones.get(str(m.id), false)):
			n += 1
	return n

# ---------------------------------------------------------------- encanto, Batel y finales
## Bala de Encanto contra un Jinete con poca vida: se rinde y se une a Hilda (devuelve true si pasa)
static func intentar_encanto(e) -> bool:
	var k := str(e.d.get("jefe_id", ""))
	var en: Dictionary = D().get("encanto", {})
	if not k in en.get("jinetes", []) or not e.vivo or e.invulnerable_t > 0.0:
		return false
	if e.vida > e.vida_max * float(en.get("vida_max", 0.2)):
		return false
	t().encantados[k] = true
	guardar()
	return true

static func lineas_encanto(k: String) -> Array:
	for g in D().get("conversaciones", {}):
		var c: Dictionary = D().conversaciones[g]
		if str(c.npc) == k and str(c.get("tipo", "")) == "encanto":
			return lineas(g)
	return []

## Pieza del Batel del Vacío de la región (la suelta su jefe de evento del Caos, una vez)
static func dar_pieza(region: String) -> String:
	var pz: Array = D().get("voidskimmer", {}).get("piezas", {}).get(region, [])
	if pz.is_empty() or bool(t().piezas.get(region, false)):
		return ""
	t().piezas[region] = true
	guardar()
	return str(pz[1])

static func piezas() -> int:
	return t().piezas.size()

static func listo_final_bueno() -> bool:
	for k in D().get("encanto", {}).get("jinetes", []):
		if not bool(t().encantados.get(k, false)):
			return false
	return piezas() >= D().get("voidskimmer", {}).get("piezas", {}).size()

## Cinemática: ¿se muestra? (Opciones: solo la primera vez)
static func mostrar_cinematica(id: String) -> bool:
	if not Opciones.v.get("cinematicas", true):
		return false
	if bool(Opciones.v.get("cinematicas_una_vez", false)) and bool(t().cinematicas.get(id, false)):
		return false
	return true

static func cinematica_vista(id: String) -> void:
	t().cinematicas[id] = true
	guardar()

static func lineas_cinematica(id: String) -> Array:
	return D().get("cinematicas", {}).get(id, {}).get("lineas", [])
