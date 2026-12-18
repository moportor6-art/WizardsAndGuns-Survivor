extends RefCounted
## 0.6: objetos en el mapa. Cofres del original (madera, hierro y piedra) y la forja del Armero (el Joven Joshua),
## que monta su puesto unos minutos y abre la tienda al tocarlo. Las reglas y los números van en balance.json → objetos.

const TIPOS_COFRE := {"madera": "storagechest-wood", "hierro": "storagechest-iron", "piedra": "storagechest-stone"}
const Auto := preload("res://scripts/juego/auto.gd")   # 1.0.2: tienda sola

var p: Node2D
var cofres: Array = []          # {"pos": Vector2, "tipo": "madera"}
var armero: Dictionary = {}     # {"pos": Vector2, "t": seg restantes, "stock": [...], "fuera": bool}
var recompra: Array = []        # lo vendido en esta partida, para recomprarlo
var _cofre_t := 0.0
var _armero_hechos: Array = []
var _rng := RandomNumberGenerator.new()

func _init(partida: Node2D) -> void:
	p = partida
	_rng.randomize()
	_cofre_t = float(Datos.b("objetos", "cofre_primero", 60.0))

func cfg(k: String, def: Variant) -> Variant:
	return Datos.b("objetos", k, def)

# ---------------------------------------------------------------- paso
func paso(dt: float) -> void:
	# cofre de madera cada cierto tiempo, cerca del jugador (a veces de hierro)
	_cofre_t -= dt
	if _cofre_t <= 0:
		_cofre_t = float(cfg("cofre_cada", 120.0))
		var tipo := "hierro" if _rng.randf() < float(cfg("cofre_hierro_prob", 0.25)) and p.minuto() > 6.0 else "madera"
		var dist: Array = cfg("cofre_dist", [450, 750])
		poner_cofre(p.jugador.position + Vector2(_rng.randf_range(float(dist[0]), float(dist[1])), 0).rotated(_rng.randf() * TAU), tipo)
	var jp: Vector2 = p.jugador.position
	for c in cofres.duplicate():
		if p.en_pausa:
			break
		if jp.distance_to(c.pos) < float(cfg("radio_abrir", 60.0)):
			abrir_cofre(c)
	# el Armero monta su forja en los minutos de balance.json
	var minutos: Array = cfg("armero_minutos", [5, 15, 25])
	for m in minutos:
		if p.tiempo >= float(m) * 60.0 and not m in _armero_hechos:
			_armero_hechos.append(m)
			llegar_armero()
	if not armero.is_empty():
		armero.t = float(armero.t) - dt
		var d: float = jp.distance_to(armero.pos)
		if d > 140.0:
			armero.fuera = true
		elif d < float(cfg("radio_abrir", 60.0)) + 20.0 and armero.fuera and not p.en_pausa:
			armero.fuera = false
			if Auto.tienda_activa():   # 1.0.2: tienda sola, sin parar la partida
				var c: Array = Auto.comprar_tienda(p)
				p.hud.aviso("Tienda: " + (", ".join(c) if not c.is_empty() else "nada que te convenga"))
			else:
				p.hud.abrir_tienda()
		if float(armero.t) <= 0.0:
			armero = {}
			p.hud.aviso("El Armero recoge su forja")

func poner_cofre(pos: Vector2, tipo: String) -> void:
	if cofres.size() >= int(cfg("cofres_max", 6)):
		cofres.pop_front()
	cofres.append({"pos": pos, "tipo": tipo})

## Élites dejan cofre de hierro; jefes, de piedra
func al_morir(e: Node2D) -> void:
	if e.jefe:
		poner_cofre(e.position, "piedra")
	elif e.elite:
		poner_cofre(e.position, "hierro")

func abrir_cofre(c: Dictionary) -> void:
	cofres.erase(c)
	Sonido.efecto("nivel", -6)
	Sonido.evento("i_cofre", -4)
	var oro: Array = cfg("cofre_oro", [15, 30])
	match str(c.tipo):
		"madera":
			# poción del original y algo de oro
			var pid := pocion_al_azar()
			p.oro += _rng.randi_range(int(oro[0]), int(oro[1]))
			if p.jugador.anadir_pocion(pid):
				p.hud.aviso("Cofre: %s" % str(Datos.objetos.pociones[pid].nombre))
			else:
				p.oro += int(cfg("venta_pocion_llena", 20))
				p.hud.aviso("Cofre: cinturón lleno, +%d de oro" % int(cfg("venta_pocion_llena", 20)))
		"hierro", "piedra":
			_plano_raro(0.12 if c.tipo == "hierro" else 0.35)   # 0.23: planos de armas raras del original
			# eliges 1 de 3 encantamientos del original (y en el de piedra, además una poción fuerte y oro)
			if c.tipo == "piedra":
				p.oro += int(cfg("cofre_piedra_oro", 100))
				p.jugador.anadir_pocion(str(cfg("cofre_piedra_pocion", "healing-03")))
			p.abrir_eleccion(ofertas_encantamiento(3), "Cofre de %s: elige un encantamiento" % str(c.tipo))

## 0.23: un cofre puede traer el plano de un arma rara del original: queda conocida (sale al subir de nivel y en la
## Mesa de carga)
func _plano_raro(prob: float) -> void:
	if _rng.randf() >= prob:
		return
	var T = load("res://scripts/core/torre.gd")
	var faltan: Array = []
	for f in Datos.familias_armas:
		if bool(Datos.familias_armas[f].get("rara", false)) and not f in T.conocidas("armas"):
			faltan.append(f)
	if faltan.is_empty():
		return
	var f: String = faltan[_rng.randi() % faltan.size()]
	T.conocer("armas", f)
	p.hud.aviso("¡Plano de arma rara: %s!" % str(Datos.familias_armas[f].nombre))
	var ls: Array = p.get_meta("lineas_jefes", [])
	ls.append("Plano de arma rara: " + str(Datos.familias_armas[f].nombre))
	p.set_meta("lineas_jefes", ls)

func pocion_al_azar() -> String:
	var lista: Array = Datos.pociones_usables()
	var pesos: Dictionary = cfg("peso_pociones", {})
	var total := 0.0
	for k in lista:
		total += float(pesos.get(k, 1.0))
	var r := _rng.randf() * total
	for k in lista:
		r -= float(pesos.get(k, 1.0))
		if r <= 0:
			return k
	return lista[0]

## Ofertas de encantamiento: los que aún no llevas (por ranura, mejor que el que hay)
func ofertas_encantamiento(n: int) -> Array:
	var lista: Array = Datos.encantamientos_usables().filter(func(k): return not k in p.jugador.equipo.values())
	lista.shuffle()
	var res: Array = []
	for k in lista:
		if res.size() >= n:
			break
		res.append({"tipo": "encantamiento", "id": k, "peso": 1})
	return res

# ---------------------------------------------------------------- el Armero
func llegar_armero() -> void:
	if p.desafio_ef.has("sin_armero"):   # 0.16: desafío
		return
	var ang := _rng.randf() * TAU
	armero = {"pos": p.jugador.position + Vector2(float(cfg("armero_dist", 380.0)), 0).rotated(ang), "t": float(cfg("armero_seg", 75.0)), "fuera": true}
	armero.stock = generar_stock()
	p.hud.aviso("¡El Armero %s ha montado su forja!" % Datos.t("Name/NPC/Gunsmith", "Joven Joshua"))
	Sonido.efecto("nivel", -4)

func precio(op: Dictionary) -> int:
	var pr: Dictionary = cfg("precios", {})
	var base := 50.0
	match str(op.tipo):
		"pocion": base = float(pr.get("pocion", 20)) + float(Datos.objetos.pociones.get(op.id, {}).get("valor", 10)) * float(pr.get("pocion_por_valor", 1.5))
		"encantamiento": base = float(pr.get("encantamiento", 90)) + Datos.valor_encantamiento(str(op.id))
		"pasiva", "bono_armero": base = float(pr.get("pasiva", 80)) * (1.0 + 0.5 * int(p.get_meta("pasivas_armero", 0)))   # 1.0.5: sube con cada compra
		_: base = float(pr.get(str(op.tipo), 70))
	var desc := float(load("res://scripts/core/historia.gd").bono("descuento_armero"))   # 0.20.1: los planos del Armero
	return int(round(base * (1.0 + p.minuto() * float(cfg("inflacion_minuto", 0.03))) * (1.0 - desc)))

func precio_venta(op: Dictionary) -> int:
	return maxi(1, int(round(precio(op) * float(cfg("venta", 0.4)))))

## Lo que vende el Joshua: pociones, encantamientos y mejoras de armas, balas y pólvoras
func generar_stock() -> Array:
	var s: Array = []
	var vistas := {}
	for i in int(cfg("stock_pociones", 3)):
		var pid := pocion_al_azar()
		if not vistas.has("p" + pid):
			vistas["p" + pid] = true
			s.append({"tipo": "pocion", "id": pid})
	s.append_array(ofertas_encantamiento(int(cfg("stock_encantamientos", 2))))
	var otras := 0
	for vuelta in 6:
		for op in p.opciones_mejora():
			if str(op.tipo) in ["pasiva", "curar", "recamara"] or otras >= int(cfg("stock_mejoras", 3)):
				continue
			var k := "%s|%s|%s" % [op.tipo, op.get("id", op.get("familia", "")), op.get("indice", "")]
			if vistas.has(k):
				continue
			vistas[k] = true
			s.append(op)
			otras += 1
	s.append_array(pasivas_armero(2))
	s.append_array(bonos_armero(2))   # 1.0.9
	for op in s:
		op.precio = precio(op)
		op.vendido = false
	return s

## 1.0.5: pasivas del Armero. Primero las que cubren las carencias de tus armas (recarga y cadencia),
## luego vida, regeneración, movimiento y fuerza. Suben de precio un 50 % por cada una que compras en la partida.
const CARENCIA_PASIVA := {"recarga": "recarga", "cadencia": "cadencia"}
func pasivas_armero(n: int) -> Array:
	var j = p.jugador
	var orden: Array = []
	var A = load("res://scripts/core/armeria.gd")
	for a in j.armas:
		for c in A.carencias(str(a.familia)):
			if CARENCIA_PASIVA.has(c) and not CARENCIA_PASIVA[c] in orden:
				orden.append(CARENCIA_PASIVA[c])
	for k in ["vida", "regen", "recarga", "cadencia", "movimiento", "fuerza"]:
		if not k in orden:
			orden.append(k)
	var r: Array = []
	for k in orden:
		var pp: Dictionary = Datos.mejoras.get("pasivas", {}).get(k, {})
		if pp.is_empty() or j.nivel_pasiva(k) >= int(pp.get("max", 5)):
			continue
		r.append({"tipo": "pasiva", "id": k, "actual": j.nivel_pasiva(k), "armero": true})
		if r.size() >= n:
			break
	return r

func comprar(op: Dictionary) -> bool:
	var pr := int(op.get("precio", precio(op)))
	if p.oro < pr or bool(op.get("vendido", false)):
		return false
	if not dar(op):
		return false
	if str(op.tipo) in ["pasiva", "bono_armero"]:
		p.set_meta("pasivas_armero", int(p.get_meta("pasivas_armero", 0)) + 1)
	p.oro -= pr
	op.vendido = true
	Sonido.efecto("objeto", -4)
	return true

## Entrega un objeto (compra, recompra o cofre)
func dar(op: Dictionary) -> bool:
	var j = p.jugador
	match str(op.tipo):
		"pocion":
			return j.anadir_pocion(str(op.id))
		"encantamiento":
			var viejo: String = j.equipar(str(op.id))
			if viejo != "":
				p.hud.aviso("Cambias %s por %s" % [str(Datos.objetos.encantamientos[viejo].nombre), str(Datos.objetos.encantamientos[op.id].nombre)])
			return true
		"bala_suelta":
			return j.cargar_bala(str(op.id)) or true
		"polvora_suelta":
			return j.cargar_polvora(str(op.id)) or true
		"bono_armero":   # 1.0.9
			var bk: String = str(op.id)
			j.torre_bono[bk] = float(j.torre_bono.get(bk, 0.0)) + float(BONOS_ARMERO[bk].cant)
			p.set_meta("bono_" + bk, int(p.get_meta("bono_" + bk, 0)) + 1)
			return true
	p.aplicar_mejora(op)
	return true

## 1.0.9: pasivas de partida del Armero que no son de subir de nivel (se suman a los bonos de la Torre/Armería)
const BONOS_ARMERO := {
	"armadura": {"nombre": "Piel de cuero", "desc": "Recibes un 4 % menos de daño.", "cant": 0.04, "tope": 5, "icono": "vida"},
	"esquiva": {"nombre": "Paso etéreo", "desc": "+3 % de esquivar un golpe.", "cant": 0.03, "tope": 4, "icono": "movimiento"},
	"robo": {"nombre": "Sed de sangre", "desc": "+4 % de curarte un 2 % de la vida al matar.", "cant": 0.04, "tope": 4, "icono": "regen"},
	"iman": {"nombre": "Imán", "desc": "Recoges gemas y oro desde un 20 % más lejos.", "cant": 0.20, "tope": 5, "icono": "movimiento"},
	"experiencia": {"nombre": "Sabiduría", "desc": "+8 % de experiencia.", "cant": 0.08, "tope": 5, "icono": "fuerza"},
	"oro": {"nombre": "Bolsa de la suerte", "desc": "+20 % de oro.", "cant": 0.20, "tope": 5, "icono": "recarga"},
}
func bonos_armero(n: int) -> Array:
	var r: Array = []
	var ks := BONOS_ARMERO.keys().filter(func(k): return int(p.get_meta("bono_" + k, 0)) < int(BONOS_ARMERO[k].tope))
	ks.shuffle()
	for k in ks.slice(0, n):
		r.append({"tipo": "bono_armero", "id": k, "actual": int(p.get_meta("bono_" + k, 0))})
	return r

## Lo que puedes venderle: pociones del cinturón, encantamientos equipados y lo que hay en la mochila
func vendibles() -> Array:
	var j = p.jugador
	var r: Array = []
	for i in j.pociones.size():
		r.append({"tipo": "pocion", "id": str(j.pociones[i].id), "hueco": i})
	for ranura in j.equipo:
		r.append({"tipo": "encantamiento", "id": str(j.equipo[ranura]), "ranura": ranura})
	for i in j.mochila.size():
		var m: Dictionary = j.mochila[i]
		r.append({"tipo": "bala_suelta" if m.tipo == "bala" else "polvora_suelta", "id": str(m.id), "hueco_mochila": i})
	for op in r:
		op.precio = precio_venta(op)
	return r

func vender(op: Dictionary) -> void:
	var j = p.jugador
	match str(op.tipo):
		"pocion":
			var i := int(op.hueco)
			if i < j.pociones.size():
				j.pociones[i].n = int(j.pociones[i].n) - 1
				if int(j.pociones[i].n) <= 0:
					j.pociones.remove_at(i)
		"encantamiento":
			j.quitar_equipo(str(op.ranura))
		_:
			var i2 := int(op.hueco_mochila)
			if i2 < j.mochila.size():
				j.mochila.remove_at(i2)
	p.oro += int(op.precio)
	recompra.append({"tipo": op.tipo, "id": op.id, "precio": int(op.precio), "vendido": false})
	Sonido.efecto("objeto", -6)

func recomprar(op: Dictionary) -> bool:
	if p.oro < int(op.precio) or not dar(op):
		return false
	p.oro -= int(op.precio)
	recompra.erase(op)
	return true

# ---------------------------------------------------------------- poción de agua
func salpicar(pos: Vector2, r: float) -> void:
	for e in p.vecinos(pos, r):
		if e.vivo:
			p.bal.mojar(e)
	p.zonas.append({"pos": pos, "r": r, "t": 0.0, "dur": 0.5, "tipo": "destello", "color": Color(0.4, 0.65, 1.0, 0.45)})

# ---------------------------------------------------------------- dibujo (en la capa de la partida)
func dibujar(c: Node2D) -> void:
	for cf in cofres:
		var tx: Texture2D = Datos.textura("res://assets/ui/%s.png" % TIPOS_COFRE[cf.tipo])
		if tx:
			var tam := Vector2(tx.get_width(), tx.get_height()) * 0.42
			var bote := absf(sin(p.tiempo * 3.0)) * 4.0
			c.draw_circle(cf.pos + Vector2(0, 8), tam.x * 0.4, Color(0, 0, 0, 0.25))
			c.draw_texture_rect(tx, Rect2(cf.pos - Vector2(tam.x / 2, tam.y - 10 + bote), tam), false)
	if not armero.is_empty():
		var tx2: Texture2D = Datos.textura("res://assets/ui/loadingbench-chamber.png")
		var ic: Texture2D = Datos.textura("res://assets/ui/map-icon-young-joshua.png")
		var pos: Vector2 = armero.pos
		c.draw_circle(pos + Vector2(0, 10), 70, Color(1.0, 0.6, 0.2, 0.12 + 0.06 * sin(p.tiempo * 4.0)))
		c.draw_arc(pos + Vector2(0, 10), 70, 0, TAU, 40, Color(1.0, 0.7, 0.3, 0.7), 3.0)
		if tx2:
			var t2 := Vector2(tx2.get_width(), tx2.get_height()) * 0.16
			c.draw_texture_rect(tx2, Rect2(pos - Vector2(t2.x / 2, t2.y), t2), false)
		if ic:
			c.draw_texture_rect(ic, Rect2(pos + Vector2(-32, -150 - absf(sin(p.tiempo * 2.5)) * 8.0), Vector2(64, 62)), false)

## Lo más cercano que hay que señalar en el borde de la pantalla: [posición, icono]
func senales() -> Array:
	var r: Array = []
	if not armero.is_empty():
		r.append([armero.pos, "map-icon-young-joshua"])
	if p.get("npc_mapa") != null:   # 0.20
		r.append_array(p.npc_mapa.senal())
	if p.get("libros_mapa") != null:   # 0.22
		r.append_array(p.libros_mapa.senales())
	for cf in cofres:
		r.append([cf.pos, "map-icon-chest-" + {"madera": "wood", "hierro": "iron", "piedra": "stone"}[cf.tipo]])
	return r
