extends RefCounted
## 0.23.2: ciclo de día y noche ligero y capas de la música.
## - Día (dia_seg) y noche (noche_seg) con transición; la noche tiñe el mundo (CanvasModulate, el HUD no),
##   suena la señal de anochecer/amanecer del original, cambia a la versión de noche de los temas,
##   las grietas del Caos salen más a menudo y da algo más de experiencia. Va con el reloj de la partida
##   (así se guarda solo al continuar).
## - Capas de la música: tambores de combate según los enemigos cerca o un jefe; lamentos del Caos según el reloj del Caos.
## Ajustes en data/balance.json "noche" y "audio"; se apaga en Opciones (ciclo_noche, capas_musica).

var p: Node2D
var activo := true
var noche := false
var mezcla := 0.0         # 0 día, 1 noche
var mod: CanvasModulate
var _capas_t := 0.0

func _init(partida: Node2D) -> void:
	p = partida
	activo = bool(Opciones.v.get("ciclo_noche", true))
	mod = CanvasModulate.new()
	mod.color = Color.WHITE
	p.add_child(mod)
	Sonido.noche(false)

func cfg(k: String, def: Variant) -> Variant:
	return Datos.b("noche", k, def)

func ciclo() -> float:
	return float(cfg("dia_seg", 240.0)) + float(cfg("noche_seg", 90.0))

func paso(dt: float) -> void:
	if activo:
		var es := fmod(p.tiempo, ciclo()) >= float(cfg("dia_seg", 240.0))
		if es != noche:
			cambiar(es)
		mezcla = move_toward(mezcla, 1.0 if noche else 0.0, dt / maxf(float(cfg("transicion_seg", 6.0)), 0.1))
		var c: Array = cfg("color", [0.52, 0.56, 0.82])
		mod.color = Color.WHITE.lerp(Color(float(c[0]), float(c[1]), float(c[2])), mezcla)
		if noche and p.caos and p.caos.activo and not p.caos.liberado:   # más grietas del Caos de noche
			p.caos._grieta_t -= dt * (float(cfg("grietas_mult", 1.6)) - 1.0)
	_capas_t -= dt
	if _capas_t <= 0.0:
		_capas_t = 0.5
		Sonido.capas(combate(), caos())

func cambiar(si: bool) -> void:
	noche = si
	Sonido.noche(si)
	Sonido.efecto("u_anochece" if si else "u_amanece", -4, 1.0)
	if p.hud:
		p.hud.aviso("Cae la noche: el Caos se agita" if si else "Amanece")

## Multiplicador de experiencia (de noche, algo más)
func mult_exp() -> float:
	return 1.0 + (float(cfg("exp_mult", 1.1)) - 1.0) * mezcla

func combate() -> float:
	if p.jefe_actual != null and is_instance_valid(p.jefe_actual):
		return 1.0
	var n := 0
	var r := float(Datos.b("audio", "combate_radio", 420.0))
	var r2 := r * r
	var jp: Vector2 = p.jugador.position
	for e in p.enemigos:
		if e.vivo and not e.encantado and e.position.distance_squared_to(jp) < r2:
			n += 1
	return clampf(float(n) / float(Datos.b("audio", "combate_enemigos", 14.0)), 0.0, 1.0)

func caos() -> float:
	var c = p.caos
	if c == null or not c.activo:
		return 0.0
	if c.liberado:
		return 1.0
	return clampf(1.0 - c.t / 240.0, 0.0, 1.0) * 0.8 + 0.04 * c.nivel
