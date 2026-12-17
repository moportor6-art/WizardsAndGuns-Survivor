extends RefCounted
## 0.22.1: el Grimorio, la enciclopedia interna del original (data/grimorio.json, tools/grimorio_22.py).
## Páginas: enemigos, el Caos, jefes, aliados, edificios de la Torre y libros. Cada entrada se descubre al
## escanearla, vencerla, hablar con ella, construirla o leerla. Cada página da un bono permanente en tramos
## (25, 50, 75 y 100 %), que se suma a los bonos de la Torre.

const T := preload("res://scripts/core/torre.gd")
const L := preload("res://scripts/core/libros.gd")
const H := preload("res://scripts/core/historia.gd")

static func D() -> Dictionary:
	if not Engine.has_meta("grimorio_datos"):
		var f := FileAccess.open("res://data/grimorio.json", FileAccess.READ)
		Engine.set_meta("grimorio_datos", JSON.parse_string(f.get_as_text()) if f else {})
	return Engine.get_meta("grimorio_datos")

static func pagina(k: String) -> Dictionary:
	return D().get("paginas", {}).get(k, {})

## Entradas de una página (la de libros sale de la Biblioteca)
static func entradas(k: String) -> Array:
	var p := pagina(k)
	if bool(p.get("de_libros", false)):
		var r: Array = []
		for l in L.D().get("libros", []):
			r.append({"id": str(l.id), "nombre": str(l.titulo), "icono": str(l.lomo), "cond": "libro:" + str(l.id)})
		return r
	return p.get("entradas", [])

static func descubierta(cond: String) -> bool:
	var J = load("res://scripts/juego/jefes.gd")
	var i := cond.find(":")
	var tipo := cond.substr(0, i)
	var v := cond.substr(i + 1)
	var esc: Dictionary = T.t().escaneado
	match tipo:
		"escan":
			return esc.has(v)
		"escan_prefijo":
			for pre in v.split("|"):
				for k in esc:
					if str(k).begins_with(pre):
						return true
			return false
		"vencido":
			return int(J.vencidos().get(v, 0)) > 0
		"vencido_alguno":
			for x in v.split(","):
				if int(J.vencidos().get(x, 0)) > 0:
					return true
			return false
		"aliado":
			if v == "voidskimmer":
				return H.piezas() > 0
			return int(H.t().veces.get(v, 0)) > 0 or bool(H.t().vecinos.get(v, false)) or bool(H.t().encantados.get(v, false)) or (H.npc(v).get("donde", "") == "torre" and v in ["hilda", "criptomante", "armero"] and T.stat("partidas") > 0)
		"edificio":
			return T.nivel_edificio(v) > 0
		"libro":
			return L.leido(v)
	return false

static func progreso(k: String) -> Array:   # [descubiertas, total]
	var es := entradas(k)
	var n := 0
	for e in es:
		if descubierta(str(e.cond)):
			n += 1
	return [n, es.size()]

static func porcentaje(k: String) -> float:
	var p := progreso(k)
	return float(p[0]) / maxf(float(p[1]), 1.0)

static func total() -> float:
	var n := 0
	var m := 0
	for k in D().get("orden", []):
		var p := progreso(k)
		n += int(p[0])
		m += int(p[1])
	return float(n) / maxf(float(m), 1.0)

static func tramos(k: String) -> int:
	var n := 0
	for tr in D().get("tramos", []):
		if porcentaje(k) >= float(tr) - 0.0001:
			n += 1
	return n

## Bonos permanentes de las páginas (se suman a los de la Torre)
static func bonos() -> Dictionary:
	var r := {}
	for k in D().get("orden", []):
		var b := str(pagina(k).get("bono", ""))
		var v := tramos(k) * float(D().get("bono_tramo", 0.01))
		if b != "" and v > 0.0:
			r[b] = float(r.get(b, 0.0)) + v
	return r
