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

# pistola
var arma_nivel := 1
var arma: Dictionary = {}
var tambor: Array = []          # ids de bala por recámara, en orden de disparo
var recamaras := 1
var _siguiente := 0
var _tiros := 0                 # tiros que quedan antes de recargar
var _espera := 0.0
var recargando := 0.0

# encantamientos (niveles)
var pasivas: Dictionary = {}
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
	recamaras = int(Datos.b("jugador", "recamaras_inicio", 1))
	tambor = [str(Datos.b("jugador", "bala_inicio", "damage-1"))]
	poner_arma(1)
	spr = Animado.new()
	add_child(spr)
	spr.poner("gunmancer", "idle")

func poner_arma(n: int) -> void:
	arma_nivel = n
	arma = Datos.armas.get(Datos.id_pistola(n), {})
	_tiros = tam_tambor()

func tam_tambor() -> int:
	return int(arma.get("tambor", 12))

func alcance() -> float:
	return float(arma.get("alcance", 11.0)) * float(Datos.b("mundo", "px_por_unidad", 32)) * 1.35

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

## Cada pulso de la pistola dispara a la vez las balas de todas las recámaras listas (en abanico, como un tambor que gira).
## Las balas lentas del original (relámpago, miedo, congelar...) se saltan pulsos según su multiplicador de cadencia.
var _espera_recamara: Array = []

func _disparar(dt: float, mv: Vector2) -> void:
	if recargando > 0:
		recargando -= dt
		if recargando <= 0:
			_tiros = tam_tambor()
			_siguiente = 0
		return
	_espera -= dt
	var objetivo = partida.enemigo_cercano(position, alcance(), null, true)
	if objetivo:
		mirando = (objetivo.position - position).normalized()
	elif mv.length() > 0.1:
		mirando = mv.normalized()
	if _espera > 0 or objetivo == null or tambor.is_empty():
		return
	var pulso := float(arma.get("entre_tiros", 0.5)) * float(Datos.b("survivor", "entre_tiros", 0.6)) / (1.0 + pasiva("cadencia"))
	_espera = pulso
	while _espera_recamara.size() < tambor.size():
		_espera_recamara.append(0.0)
	var listas: Array = []
	for i in tambor.size():
		_espera_recamara[i] -= pulso
		if _espera_recamara[i] <= 0.001:
			listas.append(i)
	if listas.is_empty():
		return
	var n := listas.size()
	for k in n:
		var i: int = listas[k]
		var id: String = tambor[i]
		var bala: Dictionary = Datos.balas.get(id, {})
		var ang := (k - (n - 1) / 2.0) * 0.1
		partida.disparar_bala(position + Vector2(mirando.x * 30, -34), mirando.rotated(ang), id, arma)
		var cad := float(bala.get("cadencia", 1.0))
		cad = 1.0 + (cad - 1.0) * float(Datos.b("survivor", "cadencia_lenta", 0.15))
		_espera_recamara[i] = pulso * cad
	_siguiente = listas[0] + 1
	if _anim_especial != "dano" and not (mirando.y < -0.35):
		_especial("disparar", 0.3, true)
	_tiros -= 1
	if _tiros <= 0:
		recargando = float(arma.get("recarga", 1.2)) * (1.0 - pasiva("recarga"))
		Sonido.efecto("recarga", -8, 0.3)

func progreso_recarga() -> float:
	var total := float(arma.get("recarga", 1.2)) * (1.0 - pasiva("recarga"))
	return 1.0 - recargando / maxf(total, 0.01) if recargando > 0 else 1.0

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
