extends RefCounted
## 0.22: libros del original (data/libros.json, tools/libros_22.py).
## - Se encuentran en los atriles del mapa (dos por partida, de las escuelas de la región) y los carteles de
##   «Se busca» al vencer o encantar a un Jinete (el de Hilda, con los cuatro).
## - Se leen en la Biblioteca de la Torre: cada libro leído da arcana la primera vez; completar una escuela da un
##   bono permanente (experiencia, oro o vida), que se suma a los bonos de la Torre.
## Estado en la Torre: libros {encontrados: {id: true}, leidos: {id: true}}.

const T := preload("res://scripts/core/torre.gd")

static func D() -> Dictionary:
	if not Engine.has_meta("libros_datos"):
		var f := FileAccess.open("res://data/libros.json", FileAccess.READ)
		Engine.set_meta("libros_datos", JSON.parse_string(f.get_as_text()) if f else {})
	return Engine.get_meta("libros_datos")

static func t() -> Dictionary:
	var x: Dictionary = T.t()
	if not x.get("libros") is Dictionary:
		x["libros"] = {}
	for k in ["encontrados", "leidos"]:
		if not x.libros.get(k) is Dictionary:
			x.libros[k] = {}
	return x.libros

static func libro(id: String) -> Dictionary:
	for l in D().get("libros", []):
		if str(l.id) == id:
			return l
	return {}

static func de_escuela(e: String) -> Array:
	return D().get("libros", []).filter(func(l): return str(l.escuela) == e)

static func encontrado(id: String) -> bool:
	return bool(t().encontrados.get(id, false))

static func leido(id: String) -> bool:
	return bool(t().leidos.get(id, false))

static func total() -> int:
	return D().get("libros", []).size()

static func cuantos_encontrados() -> int:
	return t().encontrados.size()

static func cuantos_leidos() -> int:
	return t().leidos.size()

static func sin_leer() -> int:
	var n := 0
	for id in t().encontrados:
		if not leido(str(id)):
			n += 1
	return n

## Da un libro por encontrado; devuelve su título si es nuevo
static func encontrar(id: String) -> String:
	if id == "" or encontrado(id) or libro(id).is_empty():
		return ""
	t().encontrados[id] = true
	T.guardar()
	return str(libro(id).titulo)

## El libro que guarda un atril de esa escuela en la región (o uno de diarios si la escuela está completa)
static func siguiente_de_atril(escuela: String, region: String) -> String:
	var vol := str(D().get("volumen_region", {}).get(region, ""))
	if escuela == "general" and vol != "" and not encontrado(vol):
		return vol
	for l in de_escuela(escuela):
		if not encontrado(str(l.id)):
			return str(l.id)
	for e in ["diarios", "general", "alquimista", "mago", "hechicero", "brujo"]:
		for l in de_escuela(e):
			if not encontrado(str(l.id)):
				return str(l.id)
	return ""

## Cartel de «Se busca» al vencer o encantar a un Jinete; con los cuatro, el de Hilda
static func cartel_jinete(k: String) -> Array:
	var r: Array = []
	var sb: Dictionary = D().get("se_busca", {})
	var t1 := encontrar(str(sb.get(k, "")))
	if t1 != "":
		r.append(t1)
	var todos := true
	for j in ["isa", "orion", "kolanna", "talia"]:
		if not encontrado(str(sb.get(j, ""))):
			todos = false
	if todos:
		var t2 := encontrar(str(sb.get("hilda", "")))
		if t2 != "":
			r.append(t2)
	return r

## Leer: la primera vez da arcana; devuelve los textos de premio (arcana y bono de escuela si se completa)
static func leer(id: String) -> Array:
	var r: Array = []
	if not encontrado(id) or leido(id):
		return r
	t().leidos[id] = true
	var arc := int(D().get("arcana_leer", 20))
	if not Datos.sin_guardar:
		Datos.ganar_arcana(arc)
	else:
		T.sumar({"arcana": arc})
	r.append("+%d arcana" % arc)
	var e := str(libro(id).escuela)
	if escuela_completa(e):
		var ed: Dictionary = D().escuelas.get(e, {})
		r.append("¡Escuela %s completa! %s" % [str(ed.get("nombre", e)), texto_bono(str(ed.bono), float(ed.valor))])
	T.guardar()
	return r

static func escuela_completa(e: String) -> bool:
	var ls := de_escuela(e)
	if ls.is_empty():
		return false
	for l in ls:
		if not leido(str(l.id)):
			return false
	return true

static func texto_bono(bono: String, v: float) -> String:
	var n: String = {"experiencia": "experiencia", "oro": "oro", "vida_pct": "vida máxima"}.get(bono, bono)
	return "+%d %% de %s para siempre" % [int(round(v * 100.0)), n]

## Bonos permanentes de las escuelas completas (se suman a los de la Torre)
static func bonos() -> Dictionary:
	var r := {}
	for e in D().get("escuelas", {}):
		if escuela_completa(e):
			var ed: Dictionary = D().escuelas[e]
			r[str(ed.bono)] = float(r.get(str(ed.bono), 0.0)) + float(ed.valor)
	return r
