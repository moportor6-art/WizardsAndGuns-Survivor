extends RefCounted
## 0.22: atriles con libros en el mapa (sprites del cliente: libro de la creación, de la destrucción, de la
## transformación, de la corrupción y pila de libros). Dos por partida, de las escuelas de la región, con su flecha
## en el borde de la pantalla. Al acercarte te llevas el libro; se lee en la Biblioteca de la Torre.

const L := preload("res://scripts/core/libros.gd")

var p: Node2D
var atriles: Array = []   # {t, pos, escuela, tex, hecho}

func _init(partida: Node2D) -> void:
	p = partida
	var m: Dictionary = L.D().get("mapa", {})
	var escs: Array = L.D().get("region_escuelas", {}).get(Datos.region, ["general"])
	for i in int(m.get("atriles", 2)):
		atriles.append({"t": randf_range(float(m.get("desde_seg", 60)), float(m.get("hasta_seg", 1500))), "pos": Vector2.INF, "escuela": str(escs[i % escs.size()]), "hecho": false})

func paso(_dt: float) -> void:
	var m: Dictionary = L.D().get("mapa", {})
	for a in atriles:
		if a.hecho:
			continue
		if a.pos == Vector2.INF:
			if p.tiempo >= float(a.t):
				if L.siguiente_de_atril(str(a.escuela), Datos.region) == "":
					a.hecho = true   # ya los tienes todos
					continue
				a.pos = p.mapa.resolver(p.jugador.position + Vector2(float(m.get("dist", 600)), 0).rotated(randf() * TAU), 40.0)
				var ruta := str(L.D().escuelas.get(str(a.escuela), {}).get("atril", ""))
				a["tex"] = load(ruta) if ruta != "" and ResourceLoader.exists(ruta) else null
				p.hud.aviso("Hay un atril con un libro cerca")
			continue
		if p.jugador.position.distance_to(a.pos) < float(m.get("radio", 70)) + 30.0:
			coger(a)

func coger(a: Dictionary) -> void:
	a.hecho = true
	var id := L.siguiente_de_atril(str(a.escuela), Datos.region)
	var titulo := L.encontrar(id)
	if titulo == "":
		return
	var txt := "Libro encontrado: %s (léelo en la Biblioteca de la Torre)" % titulo
	p.hud.aviso(txt)
	Sonido.efecto("u_libro", -4)   # 0.23.2
	var ls: Array = p.get_meta("lineas_jefes", [])
	ls.append("Libro: " + titulo)
	p.set_meta("lineas_jefes", ls)

func dibujar(c: Node2D) -> void:
	for a in atriles:
		if a.hecho or a.pos == Vector2.INF:
			continue
		var pos: Vector2 = a.pos
		c.draw_circle(pos + Vector2(0, 8), 30, Color(0, 0, 0, 0.3))
		c.draw_arc(pos + Vector2(0, 8), 66, 0, TAU, 40, Color(1.0, 0.8, 0.4, 0.55 + 0.2 * sin(p.tiempo * 4.0)), 3.0)
		var tex: Texture2D = a.get("tex")
		if tex:
			var tam := Vector2(tex.get_width(), tex.get_height()) * (110.0 / maxf(tex.get_width(), tex.get_height()))
			c.draw_texture_rect(tex, Rect2(pos - Vector2(tam.x / 2, tam.y - 10), tam), false)

func senales() -> Array:
	var r: Array = []
	for a in atriles:
		if not a.hecho and a.pos != Vector2.INF:
			r.append([a.pos, "map-icon-libro"])
	return r
