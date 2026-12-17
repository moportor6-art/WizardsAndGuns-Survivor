extends RefCounted
## 0.23.1: procesado en la Torre (data/torre.json «procesado», tools/mundo_231.py): el Horno (carbón, acero,
## plomo), el Horno de hechicero (lingote de cobalto y la forja de planos de armas raras), el Compostador (vitae)
## y el Evaporador (sal y helecho). Cada estación se abre con su edificio o su receta investigada.

const T := preload("res://scripts/core/torre.gd")

static func estaciones() -> Dictionary:
	return T.D().get("procesado", {})

static func abierta(k: String) -> bool:
	var rq: Dictionary = estaciones().get(k, {}).get("requiere", {})
	if rq.has("edificio"):
		return T.nivel_edificio(str(rq.edificio)) > 0
	if rq.has("receta"):
		return Datos.investigada(str(rq.receta))
	return true

static func receta(k: String, rid: String) -> Dictionary:
	for r in estaciones().get(k, {}).get("recetas", []):
		if str(r.id) == rid:
			return r
	return {}

static func nombre_receta(r: Dictionary) -> String:
	if r.has("nombre"):
		return str(r.nombre)
	var da: Dictionary = r.get("da", {})
	var k: String = str(da.keys()[0]) if not da.is_empty() else ""
	return "%d %s" % [int(da.get(k, 1)), T.nombre_recurso(k)]

## Procesa una vez; devuelve el texto de lo que da ("" si no se pudo)
static func procesar(k: String, rid: String) -> String:
	if not abierta(k):
		return ""
	var r := receta(k, rid)
	if r.is_empty() or not T.pagar(r.coste):
		return ""
	var da: Dictionary = r.get("da", {})
	if da.has("plano_raro"):
		var faltan: Array = []
		for f in Datos.familias_armas:
			if bool(Datos.familias_armas[f].get("rara", false)) and not f in T.conocidas("armas"):
				faltan.append(f)
		if faltan.is_empty():
			T.sumar(r.coste)   # devuelve lo pagado
			return ""
		var f: String = faltan[randi() % faltan.size()]
		T.conocer("armas", f)
		T.guardar()
		return "Plano de arma rara: " + str(Datos.familias_armas[f].nombre)
	T.sumar(da)
	T.sumar_stat("procesados", 1)
	T.guardar()
	return "+" + T.texto_coste(da)
