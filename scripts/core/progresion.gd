extends RefCounted
## 0.10.3: progresión por orden (MagicCraft 2.1.11). Va aparte de datos.gd para que la actualización sea una capa.
## progreso.ganadas = {región: mejor dificultad ganada}. Una región se abre al ganar la anterior (con cualquier
## dificultad); en cada región, ★ está abierta y cada dificultad se abre al ganar la anterior allí.
## El modo libre (Opciones > Mod Plus > Pruebas) lo abre todo.

static func ganadas() -> Dictionary:
	var p: Dictionary = Datos.progreso
	if not p.get("ganadas") is Dictionary:
		_migrar()
	return p.ganadas

## Guardados de antes de la 0.10.3: no se cierra nada de lo que ya jugabas. Si tenías victorias, la última región
## jugada y las anteriores cuentan como ganadas (la última, en la dificultad que tenías elegida).
static func _migrar() -> void:
	var p: Dictionary = Datos.progreso
	var g := {}
	p["ganadas"] = g
	if int(p.get("victorias", 0)) <= 0:
		return
	var orden: Array = Datos.orden_regiones
	var ult := maxi(0, orden.find(str(p.get("region", "imperium"))))
	for i in ult + 1:
		g[orden[i]] = clampi(int(p.get("dificultad", 1)), 1, 5) if i == ult else 1

static func libre() -> bool:
	return bool(Opciones.v.get("modo_libre", false))

static func region_abierta(id: String) -> bool:
	var i: int = Datos.orden_regiones.find(id)
	return i <= 0 or libre() or int(ganadas().get(Datos.orden_regiones[i - 1], 0)) >= 1

## Dificultad más alta abierta en la región (1..5)
static func dificultad_max(id: String) -> int:
	return 5 if libre() else clampi(int(ganadas().get(id, 0)) + 1, 1, 5)

## Al ganar: apunta la dificultad en la región. Devuelve lo que se abrió (para el aviso del final)
static func ganar(id: String, dif: int) -> Array:
	var antes_dif := dificultad_max(id)
	var orden: Array = Datos.orden_regiones
	var i := orden.find(id)
	var sig: String = orden[i + 1] if i >= 0 and i + 1 < orden.size() else ""
	var antes_sig := sig != "" and region_abierta(sig)
	var g := ganadas()
	g[id] = maxi(int(g.get(id, 0)), dif)
	var nuevo: Array = []
	if sig != "" and not antes_sig and region_abierta(sig):
		nuevo.append("Región abierta: %s" % str(Datos.regiones.get(sig, {}).get("nombre", sig)))
	if dificultad_max(id) > antes_dif:
		nuevo.append("Dificultad abierta en %s: %s" % [str(Datos.regiones.get(id, {}).get("nombre", id)), "★".repeat(dificultad_max(id))])
	return nuevo
