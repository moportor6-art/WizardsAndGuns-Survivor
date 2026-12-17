extends RefCounted
## 0.6: decisiones compartidas por los bots de prueba (bot, simulador y capturas).

const ORDEN := ["subir", "arma", "bala", "recamara", "arma_nueva", "encantamiento", "subir_polvora", "investigar", "polvora", "pasiva", "pocion", "curar"]

## Elige en la pantalla de mejora o de cofre, compra en la tienda y bebe pociones. Devuelve true si hizo algo con la pausa.
static func turno(p: Node2D) -> bool:
	var j = p.jugador
	for n in p.hud.get_children():   # 0.20: el bot lee los diálogos de un toque (NPC del mapa, Jinetes)
		if n.has_method("avanzar") and n.has_method("terminar"):
			n.terminar()
	if j.vida < j.vida_max * 0.35:
		for i in j.pociones.size():
			if str(j.pociones[i].id).begins_with("healing") or str(j.pociones[i].id) == "regen-weak":
				j.usar_pocion(i)
				break
	if not p.en_pausa:
		return false
	for c in p.hud.get_children() + p.hud.raiz.get_children():
		if c.is_queued_for_deletion():
			continue
		if c.has_signal("elegido"):
			var mejor = c.opciones[0]
			for o in c.opciones:
				if ORDEN.find(o.tipo) < ORDEN.find(mejor.tipo):
					mejor = o
			c.elegido.emit(mejor)
			return true
		if c.has_method("cerrar_tienda"):
			# compra lo que pueda: primero curación, luego encantamientos y mejoras
			for pasada in 2:
				for op in p.obj.armero.get("stock", []):
					var cura := str(op.tipo) == "pocion" and str(op.id).begins_with("healing")
					if (pasada == 0) == cura:
						p.obj.comprar(op)
			c.cerrar_tienda()
			return true
	return false

## Un poco de interés por los cofres y la forja si no hay enemigos encima
static func rumbo(p: Node2D, dir: Vector2) -> Vector2:
	var jp: Vector2 = p.jugador.position
	var mejor := Vector2.ZERO
	var dmin := 650.0
	for s in p.obj.senales():
		var d: float = jp.distance_to(s[0])
		if d < dmin:
			dmin = d
			mejor = (s[0] - jp).normalized()
	if mejor == Vector2.ZERO:
		return dir
	return (dir + mejor * 0.8).normalized()
