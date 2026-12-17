extends RefCounted
## 0.17: el Caos del original (data/caos.json, tools/caos_17.py).
## - Reloj del Caos: cuenta atrás (12 min) que corre más deprisa con cada nivel de Caos. Lo hacen retroceder las
##   grietas latentes (fallas), las grietas de emboscada, las recompensas, los fragmentos, los jefes y los sifones.
## - Niveles de Caos: cada fragmento de mundo sube uno (hasta 5): enemigos más fuertes y más premio.
## - A cero, «¡El Caos ha despertado!»: los enemigos se vuelven más fuertes, salen criaturas del Caos y llega el
##   Heraldo del caos. Derrótalo antes de 2 minutos y el Caos retrocede (sube un nivel); si no, el mundo se acaba
##   y vuelves a la Torre con lo que llevabas.
## - Grietas de emboscada (Spine ambush-rift): aparecen cerca cada poco y en los picos de Caos; sueltan ácaros.
## - La baba del Caos: el devorador del caos (la babosa del original) deja charcos que dañan con daño de Caos
##   (el encantamiento «Reducción de daño de caos» lo reduce).
## Se desactiva en Opciones > Mod Plus > Reloj del Caos.

var p: Node2D
var D: Dictionary = {}
var activo := true
var t := 720.0
var nivel := 0
var liberado := false
var lib_t := 0.0
var heraldo = null
var _msg := 0
var _grieta_t := 0.0
var _inv_t := 0.0
var _baba_t := 0.0
var despertares := 0

func _init(partida: Node2D) -> void:
	p = partida
	var f := FileAccess.open("res://data/caos.json", FileAccess.READ)
	D = JSON.parse_string(f.get_as_text()) if f else {}
	for k in D.get("enemigos", {}):
		if not Datos.enemigos.has(k):
			Datos.enemigos[k] = D.enemigos[k]
	activo = bool(Opciones.v.get("reloj_caos", true)) and not D.is_empty()
	t = float(D.get("inicio", 720))
	_grieta_t = float(D.get("grietas", {}).get("cada", 150))

func ritmo() -> float:
	return 1.0 + float(D.get("acelera_por_nivel", 0.1)) * nivel

func paso(dt: float) -> void:
	if not activo:
		return
	_baba(dt)
	if liberado:
		_paso_liberado(dt)
		return
	t -= dt * ritmo()
	var mens: Array = D.get("mensajes", [])
	while _msg < mens.size() and t <= float(mens[_msg][0]):
		p.hud.aviso(str(mens[_msg][1]))
		_msg += 1
	_grieta_t -= dt
	var g: Dictionary = D.get("grietas", {})
	if _grieta_t <= 0.0 and p.tiempo > float(g.get("desde_seg", 90)):
		var pico := t < 120.0
		_grieta_t = float(g.get("cada", 150)) * (0.5 if pico else 1.0)
		for i in (int(g.get("por_pico", 2)) if pico else 1):
			abrir_grieta()
	if t <= 0.0:
		liberar()

## Grieta de emboscada cerca del jugador
func abrir_grieta() -> void:
	var g: Dictionary = D.get("grietas", {})
	var pos: Vector2 = p.jugador.position + Vector2(float(g.get("dist", 330)), 0).rotated(randf() * TAU)
	pos = p.mapa.resolver(pos, 40.0)
	var e = p.aparecer("grieta_emboscada", pos)
	if e:
		p.hud.aviso(str(g.get("aviso", "¡Ha aparecido una grieta del caos cerca!")))

func sumar(seg: float, pos: Vector2 = Vector2.INF) -> void:
	if not activo or seg <= 0.0:
		return
	if liberado:
		return
	t = minf(t + seg, float(D.get("inicio", 720)) * 1.5)
	_msg = 0
	var mens: Array = D.get("mensajes", [])
	while _msg < mens.size() and t <= float(mens[_msg][0]):
		_msg += 1
	if pos != Vector2.INF and p.numeros.size() < 80:
		p.numeros.append([pos + Vector2(0, -80), "Caos -%d:%02d" % [int(seg) / 60, int(seg) % 60], 1.4, Color(1.0, 0.45, 0.75)])

## Sifón de caos (poción): cantidad del original en unidades de Caos
func sifon(cantidad: float) -> void:
	sumar(minf(cantidad * float(D.get("sifon_seg_por_unidad", 4.5)), float(D.get("sifon_max", 900))), p.jugador.position)

func subir_nivel() -> void:
	if nivel < int(D.get("nivel_max", 5)):
		nivel += 1
		p.hud.aviso("Nivel de Caos %d: enemigos más fuertes, más premio" % nivel)

func liberar() -> void:
	liberado = true
	lib_t = 0.0
	t = 0.0
	despertares += 1
	p.hud.aviso(str(D.get("despierta", "¡El Caos ha despertado!")))
	if p.hud.has_method("caos_despierta"):
		p.hud.caos_despierta()
	Sonido.efecto("caida", -2)
	var pos: Vector2 = p._punto_borde()
	heraldo = p.aparecer("heraldo_caos", pos, {"minuto": p.minuto()})
	if heraldo:
		heraldo.vida_max *= 1.0 + 0.5 * (despertares - 1)
		heraldo.vida = heraldo.vida_max
		heraldo._iniciar_aguante()

func _paso_liberado(dt: float) -> void:
	lib_t += dt
	var lib: Dictionary = D.get("liberado", {})
	_inv_t -= dt
	if _inv_t <= 0.0 and p.enemigos.size() < int(Datos.b("mundo", "tope_enemigos", 220)):
		_inv_t = float(lib.get("cada", 6.0))
		var tipos: Array = lib.get("invoca", ["acaro"])
		var base: Vector2 = p._punto_borde()
		for i in 3:
			p.aparecer(str(tipos[randi() % tipos.size()]), base + Vector2(randf_range(-60, 60), randf_range(-60, 60)))
	if heraldo == null or not is_instance_valid(heraldo) or not heraldo.vivo:
		retroceder()
	elif lib_t >= float(lib.get("plazo", 120)):
		p.terminar_por_caos()

func retroceder() -> void:
	liberado = false
	heraldo = null
	t = float(D.get("gana", {}).get("heraldo", 300))
	_msg = 0
	subir_nivel()
	p.hud.jefe(p.jefe_actual if is_instance_valid(p.jefe_actual) else null)
	p.hud.aviso(str(D.get("retrocede", "¡Has hecho retroceder al caos! Por ahora...")))
	Sonido.efecto("nivel", -2)

## Enemigo recién salido: más fuerte con el nivel de Caos y cuando el Caos está libre
func al_aparecer(e) -> void:
	if not activo:
		return
	var m := 1.0 + float(D.get("nivel_vida", 0.08)) * nivel
	var md := 1.0 + float(D.get("nivel_dano", 0.08)) * nivel
	if liberado and not bool(e.d.get("heraldo", false)):
		m *= float(D.get("liberado", {}).get("vida", 1.5))
		md *= float(D.get("liberado", {}).get("dano", 1.5))
	if m != 1.0:
		e.vida_max *= m
		e.vida = e.vida_max
		e._iniciar_aguante()
	e.dano *= md

func al_morir(e) -> void:
	if not activo:
		return
	var g: Dictionary = D.get("gana", {})
	if bool(e.d.get("grieta", false)):
		sumar(float(g.get("grieta", 30)), e.position)
	elif e.jefe and not bool(e.d.get("heraldo", false)):
		sumar(float(g.get("jefe", 120)), e.position)

## Multiplicador del premio por el nivel de Caos
func premio() -> float:
	return 1.0 + float(D.get("nivel_premio", 0.1)) * nivel

func _baba(dt: float) -> void:
	_baba_t -= dt
	if _baba_t > 0.0:
		return
	var b: Dictionary = D.get("baba", {})
	_baba_t = float(b.get("cada", 0.9))
	var n := 0
	for e in p.enemigos:
		if e.vivo and not e.quitado and str(e.d.get("sprite", "")) == "devorador" and n < 12:
			n += 1
			p.peligro(e.position, float(b.get("radio", 46)), float(b.get("dur", 4.0)), "caos", e.dano * float(b.get("dano", 0.3)))

func texto() -> String:
	if liberado:
		var q := maxi(0, int(float(D.get("liberado", {}).get("plazo", 120)) - lib_t))
		return "%d:%02d" % [q / 60, q % 60]
	var s := maxi(0, int(t))
	return "%d:%02d" % [s / 60, s % 60]

func foto() -> Dictionary:
	return {"t": maxf(t, 20.0) if liberado else t, "nivel": nivel, "despertares": despertares}

func cargar(d: Dictionary) -> void:
	t = float(d.get("t", t))
	nivel = int(d.get("nivel", 0))
	despertares = int(d.get("despertares", 0))
	_msg = 0
	var mens: Array = D.get("mensajes", [])
	while _msg < mens.size() and t <= float(mens[_msg][0]):
		_msg += 1
