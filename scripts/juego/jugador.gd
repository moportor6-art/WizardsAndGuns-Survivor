extends Node2D
## El Gunmancer: se mueve con el joystick y su pistola dispara sola las balas del tambor, en orden, al enemigo más cercano.

const Animado := preload("res://scripts/juego/animado.gd")

var partida: Node2D
var spr: Animado
var vida := 1000.0
var vida_max := 1000.0
var radio := 18.0
var velocidad := 230.0
var invulnerable := 0.0
var vivo := true
var mirando := Vector2.DOWN

# 0.3: varias armas a la vez (cada una con su tambor) y la mochila con balas y pólvoras sueltas
const Arma := preload("res://scripts/juego/arma.gd")
var armas: Array = []
var mochila: Array = []          # [{"tipo": "bala"|"polvora", "id": "..."}]
const MAX_ARMAS := 3
const MAX_MOCHILA := 12

# encantamientos (niveles)
var pasivas: Dictionary = {}
# 0.5: investigación dentro de la partida: «+» extra por familia de bala, sobre lo investigado entre partidas
var mas_partida: Dictionary = {}
var _anim_especial := ""
var _anim_t := 0.0

func _especial(nombre: String, seg: float, quieto: bool) -> void:
	if quieto and _ultimo_mv.length() > 0.1:
		return
	_anim_especial = nombre
	_anim_t = seg
	spr.poner("gunmancer", nombre, true)
var _ultimo_mv := Vector2.ZERO

func iniciar(p: Node2D) -> void:
	partida = p
	vida_max = Datos.vida_jugador
	vida = vida_max
	radio = float(Datos.b("jugador", "radio", 18))
	velocidad = float(Datos.b("jugador", "velocidad", 230))
	var a = Arma.new()
	a.iniciar("pistol", 1)
	a.recamaras = [{"bala": str(Datos.b("jugador", "bala_inicio", "damage-1")), "polvoras": []}]
	for i in int(Datos.b("jugador", "recamaras_inicio", 1)) - 1:
		a.recamaras.append({"bala": "", "polvoras": []})
	armas.append(a)
	spr = Animado.new()
	add_child(spr)
	spr.poner("gunmancer", "idle")

## Compatibilidad con la 0.1/0.2: el arma principal y su tambor
var arma: Dictionary:
	get: return armas[0].datos if not armas.is_empty() else {}
var arma_nivel: int:
	get: return armas[0].nivel if not armas.is_empty() else 1
var tambor: Array:
	get:
		var r: Array = []
		for a in armas:
			r.append_array(a.balas())
		return r
var recamaras: int:
	get: return armas[0].recamaras.size() if not armas.is_empty() else 0

func poner_arma(n: int) -> void:
	armas[0].poner_nivel(n)

func tam_tambor() -> int:
	return armas[0].tam_tambor()

func alcance() -> float:
	var m := 0.0
	for a in armas:
		m = maxf(m, a.alcance())
	return m

func tiene_arma(fam: String) -> bool:
	for a in armas:
		if a.familia == fam:
			return true
	return false

func anadir_arma(fam: String) -> void:
	if armas.size() >= MAX_ARMAS:
		return
	var a = Arma.new()
	a.iniciar(fam, 1)
	# llega cargada con una copia de la primera bala de la pistola (la mejora de esa bala sube las dos)
	var base: String = armas[0].balas()[0] if not armas.is_empty() and armas[0].cargadas() > 0 else "damage-1"
	a.recamaras = [{"bala": base, "polvoras": []}]
	armas.append(a)
	auto_cargar()

## Coloca una bala nueva en la primera recámara vacía (o en la mochila)
func cargar_bala(id: String) -> bool:
	for a in armas:
		for c in a.recamaras:
			if str(c.bala) == "":
				c.bala = id
				return true
	if mochila.size() < MAX_MOCHILA:
		mochila.append({"tipo": "bala", "id": id})
	return false

func hay_recamara_vacia() -> bool:
	for a in armas:
		for c in a.recamaras:
			if str(c.bala) == "":
				return true
	return false

## Pólvora nueva: va a la recámara con hueco cuya bala le va mejor (o a la mochila)
func cargar_polvora(pid: String) -> bool:
	var mejor = null
	var puntos := -1
	for a in armas:
		for c in a.recamaras:
			if str(c.bala) == "" or c.polvoras.size() >= a.MAX_POLVORAS:
				continue
			var pt: int = Datos.afinidad_polvora(pid, Datos.familia_de(str(c.bala))) * 10 - c.polvoras.size()
			if pt > puntos:
				puntos = pt
				mejor = c
	if mejor != null:
		mejor.polvoras.append(pid)
		return true
	if mochila.size() < MAX_MOCHILA:
		mochila.append({"tipo": "polvora", "id": pid})
	return false

func hay_hueco_polvora() -> bool:
	for a in armas:
		for c in a.recamaras:
			if str(c.bala) != "" and c.polvoras.size() < a.MAX_POLVORAS:
				return true
	return false

## Sube de nivel una familia de bala (o de pólvora) en todas las recámaras y en la mochila
func subir_bala(viejo: String, nuevo: String) -> void:
	for a in armas:
		for c in a.recamaras:
			if c.bala == viejo:
				c.bala = nuevo
	for m in mochila:
		if m.tipo == "bala" and m.id == viejo:
			m.id = nuevo

## 0.5: nivel «+» con el que dispara una bala: lo investigado entre partidas más lo investigado en esta, hasta el máximo del original
func nivel_mas(bid: String) -> int:
	return mini(Datos.mas_max(bid), Datos.mas_investigado(bid) + int(mas_partida.get(Datos.familia_de(bid), 0)))

func subir_polvora(viejo: String, nuevo: String) -> void:
	for a in armas:
		for c in a.recamaras:
			for i in c.polvoras.size():
				if c.polvoras[i] == viejo:
					c.polvoras[i] = nuevo
	for m in mochila:
		if m.tipo == "polvora" and m.id == viejo:
			m.id = nuevo

func polvoras_cargadas() -> Array:
	var r: Array = []
	for a in armas:
		for c in a.recamaras:
			r.append_array(c.polvoras)
	for m in mochila:
		if m.tipo == "polvora":
			r.append(m.id)
	return r

func balas_todas() -> Array:
	var r: Array = tambor
	for m in mochila:
		if m.tipo == "bala":
			r.append(m.id)
	return r

## Auto-cargar: llena las recámaras vacías con lo que haya en la mochila
func auto_cargar() -> void:
	var resto: Array = []
	for m in mochila:
		if m.tipo == "bala" and hay_recamara_vacia():
			cargar_bala(m.id)
		else:
			resto.append(m)
	mochila = resto
	resto = []
	for m in mochila:
		if m.tipo == "polvora" and hay_hueco_polvora():
			cargar_polvora(m.id)
		else:
			resto.append(m)
	mochila = resto

func nivel_pasiva(k: String) -> int:
	return int(pasivas.get(k, 0))

func pasiva(k: String) -> float:
	return nivel_pasiva(k) * float(Datos.mejoras.get("pasivas", {}).get(k, {}).get("por_nivel", 0.0))

func paso(dt: float, entrada: Vector2) -> void:
	if not vivo:
		spr.avanzar(dt)
		return
	invulnerable = maxf(0.0, invulnerable - dt)
	var mv := entrada.limit_length(1.0)
	_ultimo_mv = mv
	position += mv * velocidad * (1.0 + pasiva("movimiento")) * dt
	var regen := pasiva("regen")
	if regen > 0:
		vida = minf(vida_max, vida + regen * dt)
	# animación: de frente o de espaldas según hacia dónde apunta; 0.2: golpe y retroceso del disparo del original
	var atras := mirando.y < -0.35
	var nombre := ("mover" if mv.length() > 0.1 else "idle") + ("_atras" if atras else "")
	_anim_t = maxf(0.0, _anim_t - dt)
	if _anim_t > 0 and _anim_especial != "":
		nombre = _anim_especial
	elif _anim_especial != "":
		_anim_especial = ""
	spr.poner("gunmancer", nombre)
	spr.velocidad = 1.0 + mv.length() * 0.3
	if absf(mirando.x) > 0.1:
		spr.mirar(mirando.x > 0)
	spr.avanzar(dt)
	modulate.a = 0.55 if invulnerable > 0 and int(invulnerable * 20) % 2 == 0 else 1.0
	_disparar(dt, mv)

## Cada arma dispara sola (ver arma.gd). La primera es la pistola que el Gunmancer lleva en la mano;
## las demás flotan a su lado.
func _disparar(dt: float, mv: Vector2) -> void:
	var algo := false
	for i in armas.size():
		var a = armas[i]
		var origen := position + (Vector2(mirando.x * 30, -34) if i == 0 else _pos_arma_flotante(i))
		if a.paso(dt, self, partida, origen):
			algo = true
	if not armas.is_empty():
		var a0 = armas[0]
		if partida.enemigo_cercano(position, a0.alcance(), null, true):
			mirando = a0.mira
		elif mv.length() > 0.1:
			mirando = mv.normalized()
	if algo and _anim_especial != "dano" and not (mirando.y < -0.35):
		_especial("disparar", 0.3, true)

func _pos_arma_flotante(i: int) -> Vector2:
	var t: float = partida.tiempo * 1.4 + i * PI
	return Vector2(cos(t) * 46.0, -50.0 + sin(t) * 12.0)

func pos_arma(i: int) -> Vector2:
	return position + _pos_arma_flotante(i)

func progreso_recarga() -> float:
	return armas[0].progreso_recarga(self)

var recargando: float:
	get: return armas[0].recargando if not armas.is_empty() else 0.0
var _tiros: int:
	get: return armas[0].tiros if not armas.is_empty() else 0
var _siguiente: int:
	get: return armas[0].siguiente if not armas.is_empty() else 0

func herir(cant: float) -> bool:
	if not vivo or invulnerable > 0:
		return false
	vida -= cant
	invulnerable = float(Datos.b("jugador", "invulnerable", 0.45))
	if cant >= vida_max * 0.04:
		_especial("dano", 0.35, false)
	if vida <= 0:
		vida = 0
		vivo = false
		spr.poner("gunmancer", "morir")
	return true

func curar(cant: float) -> void:
	vida = minf(vida_max, vida + cant)
