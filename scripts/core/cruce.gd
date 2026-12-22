extends RefCounted
## 1.0.12: crossover con MagicCraft Survivors (data/cruce.json). Personajes jugables de otro juego con sus habilidades:
## la Reaper (Conjunto de Reaper de MagicCraft) con su Guadaña de muerte, sus serpientes espectrales y la Segadora.
## Se desbloquea venciendo al Dios exiliado al final del Oculus en ★★★★ o más.

static var _d: Dictionary = {}

static func D() -> Dictionary:
	if _d.is_empty():
		var f := FileAccess.open("res://data/cruce.json", FileAccess.READ)
		_d = JSON.parse_string(f.get_as_text()) if f else {}
	return _d

static func datos(id: String) -> Dictionary:
	return D().get("personajes", {}).get(id, {})

static func desbloqueado(id: String) -> bool:
	if id == "gunmancer":
		return true
	return bool(Datos.progreso.get("cruce", {}).get(id, false)) or bool(Opciones.v.get("modo_libre", false))

## El personaje elegido para jugar (si está desbloqueado)
static func personaje() -> String:
	var p := str(Datos.progreso.get("personaje", "gunmancer"))
	return p if datos(p).size() > 0 and desbloqueado(p) else "gunmancer"

static func elegir(id: String) -> void:
	if desbloqueado(id):
		Datos.progreso["personaje"] = id

## Al ganar una partida: ¿desbloquea algún personaje? Devuelve las líneas para el resumen.
static func al_ganar(jefe_final: String) -> Array:
	var r: Array = []
	for id in D().get("personajes", {}):
		var des: Dictionary = datos(id).get("desbloqueo", {})
		if des.is_empty() or bool(Datos.progreso.get("cruce", {}).get(id, false)):
			continue
		if jefe_final == str(des.get("jefe", "")) and Datos.dificultad >= int(des.get("dificultad", 1)):
			var c: Dictionary = Datos.progreso.get("cruce", {})
			c[id] = true
			Datos.progreso["cruce"] = c
			r.append("¡Crossover desbloqueado: %s (de %s)! Elígela en la ventana de la región → Personaje." % [str(datos(id).nombre), str(datos(id).get("origen", "otro juego")).split(" (")[0]])
	return r

## Nombre de la animación que tiene el personaje (la Reaper no tiene disparo, daño, trago... y usa las suyas)
static func anim(id: String, nombre: String) -> String:
	return str(datos(id).get("alias", {}).get(nombre, nombre))

## Las familias de arma de un crossover solo las usa su personaje
static func familia_permitida(fam: String, pj: String) -> bool:
	var c := str(Datos.familias_armas.get(fam, {}).get("cruce", ""))
	return c == "" or c == pj
