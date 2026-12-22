extends Node2D
const Armeria := preload("res://scripts/core/armeria.gd")   # 1.0.10
## Partida survivor de 30 minutos en el Imperium: oleadas, jefes en los minutos 10, 20 y 30, balas del tambor y sus efectos.

const Animado := preload("res://scripts/juego/animado.gd")
const Jugador := preload("res://scripts/juego/jugador.gd")
const Enemigo := preload("res://scripts/juego/enemigo.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Mejora := preload("res://scripts/ui/mejora.gd")
const Fin := preload("res://scripts/ui/fin.gd")
const Progresion := preload("res://scripts/core/progresion.gd")   # 0.10.3
const Balistica := preload("res://scripts/juego/balistica.gd")
const Objetos := preload("res://scripts/juego/objetos.gd")
const Mapa := preload("res://scripts/juego/mapa.gd")                 # 0.9: mapas originales
const EventosMapa := preload("res://scripts/juego/eventos_mapa.gd")  # 0.9: eventos del mapa
const Efectos := preload("res://scripts/juego/efectos.gd")           # 0.10.2: partículas del original

class BalaEnemiga:
	var pos: Vector2
	var vel: Vector2
	var dano: float
	var vida: float
	var radio: float
	var color: Color
	var bomba := false
	var destino: Vector2
	var origen: Vector2
	var t := 0.0
	var dur := 1.0
	var area := 60.0
	var elemento := ""      # 0.8: fuego, frio, congelar, veneno, electrico, fuerza o caos

var jugador: Jugador
var camara: Camera2D
var hud: Hud
var capa: Node2D          # dibujo por lotes: balas, gemas, zonas, números
var entidades: Node2D     # orden por Y
var decor: Node2D          # sombras de los objetos del mapa (bajo las entidades)
var mapa                   # 0.9: suelo, objetos, obstáculos y eventos de la región
var ev_mapa                # 0.9: recompensas, campamentos, fallas, altares, emboscadas, recursos
var efx                    # 0.10.2: disparo, impacto y proyectil del original
var abierto: Array = []    # 0.10.3: lo que abrió esta victoria (región o dificultad)

var enemigos: Array = []
var balas: Array = []          # las balas del jugador (las mueve Balistica)
var bal                         # 0.3: Balistica
var obj                         # 0.6: cofres, Armero y pociones de área
var balas_enemigas: Array = []
var gemas: Array = []        # [pos, valor, tipo] tipo 0 experiencia / 1 oro / 2 vida
var zonas: Array = []        # {pos, r, t, dur, tipo, dano, color, cada, acum}
var avisos: Array = []       # {pos, r, t, dur, linea, dir, largo}
var numeros: Array = []      # [pos, texto, t, color]
var rayos: Array = []        # [desde, hasta, t, color]
var _grid: Dictionary = {}
const CELDA := 96.0

var tiempo := 0.0
var bajas := 0
var oro := 0
var nivel := 1
var experiencia := 0.0
var exp_sig := 6.0
var dano_total := 0.0
var en_pausa := false
var terminada := false
var victoria := false
var entrada_tactil := Vector2.ZERO
var apuntado_tactil := Vector2.ZERO   # 0.11: segundo joystick táctil
const Mando := preload("res://scripts/core/mando.gd")
const Auto := preload("res://scripts/juego/auto.gd")   # 0.12: mejoras y pociones automáticas
const Guardado := preload("res://scripts/core/guardado.gd")   # 0.13: partida a medias
var _guardar_t := 60.0
const Torre := preload("res://scripts/core/torre.gd")   # 0.14/0.15: la Torre
var recursos_partida: Dictionary = {}   # recursos conseguidos en esta partida (se suman al acabar)
var escaneos_partida: Array = []
var escaneo: Dictionary = {}            # objetivo del escáner
var resurrecciones := 0
var _escaneo_t := 0.0
var logros_nuevos: Array = []
const Recompensas := preload("res://scripts/core/recompensas.gd")   # 0.16
var desafios: Array = []           # desafíos de esta partida (elegidos y del contrato)
var mult_premio := 1.0             # multiplica la arcana y los recursos
var desafio_ef: Dictionary = {}    # efectos sumados de los desafíos
var contrato: Dictionary = {}      # contrato del Tablón para esta región
var contrato_avisado := false
var pruebas_partida: Dictionary = {}
var jefes_minutos: Array = []      # minutos de los jefes derrotados
var lineas_recompensas: Array = []
const Historia := preload("res://scripts/core/historia.gd")   # 0.20: NPC, historia, encanto y finales
const NpcMapa := preload("res://scripts/juego/npc_mapa.gd")
const Guia := preload("res://scripts/juego/guia.gd")   # 1.0.4: guía de misión y materiales
var guia = null
const Dialogo := preload("res://scripts/ui/dialogo.gd")
var npc_mapa = null
const LibrosMapa := preload("res://scripts/juego/libros_mapa.gd")   # 0.22
var libros_mapa = null
var final_historia := ""   # 0.20: "bueno" o "malo" al vencer al Dios exiliado
var jefe_final_id := ""
var esencia_partida := 0      # 1.0.10: Esencia del Caos ganada
var eco_listo := false        # 1.0.10: Eco del Caos
var _eco_bajas := 0
var aliento_usado := false    # 1.0.10: Segundo aliento
var sobrecarga_tiro := false  # 1.0.10: Tambor sobrecargado (lo lee la balística)
var _recomp_t := 0.0
const Caos := preload("res://scripts/juego/caos.gd")   # 0.17: el Caos
var caos
var dia                    # 0.23.2: día y noche y capas de la música
var sinfin = null          # 0.24: Modo Sin Fin
var fin_caos := false
const Jefes := preload("res://scripts/juego/jefes.gd")   # 0.18: jefes originales
var sala: Dictionary = {}   # sala del jefe final (círculo sin salida)   # la partida acabó porque el Caos devoró el mundo
var _auto_t := 0.0
var _esq_pulsado := false
var _esq_t_pulsado := 0.0
var mejoras_pendientes := 0
var jefe_actual: Node2D = null
var _jefes_hechos: Array = []
var _oleada_t: Array = []
var _encantados := 0
var jefes_vencidos := 0     # 0.5: para la arcana de la partida
var arcana := 0             # 0.5: arcana ganada al terminar
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	Datos.usar_region(Datos.region)   # 0.8: oleadas y jefes de la región elegida
	Jefes.preparar()   # 0.18: Isa, Orión y Kolanna como jefes finales, y los minijefes
	mapa = Mapa.new()
	add_child(mapa)
	mapa.iniciar(self, Datos.region)
	decor = Node2D.new()
	decor.z_index = -4
	add_child(decor)
	entidades = Node2D.new()
	entidades.y_sort_enabled = true
	add_child(entidades)
	capa = Node2D.new()
	capa.z_index = 5
	capa.draw.connect(_dibujar)
	add_child(capa)
	Mando.registrar()   # 0.11: mando y teclado
	bal = Balistica.new(self)
	balas = bal.balas
	efx = Efectos.new(self)
	if Jefes.modo_activo() == "sinfin":
		sinfin = load("res://scripts/juego/sin_fin.gd").new(self)
	caos = Caos.new(self)
	dia = load("res://scripts/juego/dia_noche.gd").new(self)
	obj = Objetos.new(self)
	jugador = Jugador.new()
	jugador.iniciar(self)
	mult_dot = float(load("res://scripts/core/cruce.gd").datos(jugador.personaje).get("dot_mult", 1.0))   # 1.0.12
	entidades.add_child(jugador)
	if has_meta("continuar"):   # 0.13: continuar una partida guardada
		Guardado.aplicar_mapa(self, get_meta("continuar"))
	mapa.cargar_todo_cerca()
	ev_mapa = EventosMapa.new(self)
	npc_mapa = NpcMapa.new(self)   # 0.20
	guia = Guia.new(self)   # 1.0.4
	_preparar_estaciones()   # 0.23
	libros_mapa = LibrosMapa.new(self)   # 0.22: atriles con libros
	camara = Camera2D.new()
	camara.zoom = Vector2.ONE * 0.85
	camara.position_smoothing_enabled = true
	camara.position_smoothing_speed = 9.0
	add_child(camara)
	camara.make_current()
	for o in Datos.oleadas:
		_oleada_t.append(randf() * float(o.cada))
	exp_sig = float(Datos.b("survivor", "exp_base", 6))
	hud = Hud.new()
	hud.partida = self
	add_child(hud)
	Sonido.musica_region(Datos.region)   # 0.10: los temas de la región del original
	Sonido.ambiente_region(Datos.region)
	if not has_meta("continuar"):
		Torre.aplicar_inicio(self)   # 0.14: lo preparado en la Torre
		Recompensas.aplicar_inicio(self)   # 0.16: desafíos y contrato
	else:
		jugador.torre_bono = Torre.bonos_partida()
		jugador.recalcular_bonos()
	if has_meta("continuar"):
		Guardado.aplicar(self, get_meta("continuar"))
		hud.aviso("Partida continuada (%02d:%02d)" % [int(tiempo) / 60, int(tiempo) % 60])
	elif Jefes.modo_activo() == "oculus" and Historia.mostrar_cinematica("oculus"):   # 0.20: cinemática del Oculus
		(func():
			var ci: Dictionary = Historia.D().cinematicas.oculus
			Dialogo.abrir(hud, Historia.lineas_cinematica("oculus"), func(): Historia.cinematica_vista("oculus"), {"titulo": str(ci.titulo), "fondo": str(ci.fondo)})).call_deferred()

func minuto() -> float:
	return tiempo / 60.0

var _resolver_par := false
var mult_dot := 1.0   # 1.0.12: daño de veneno y quemadura (Segadora de la Reaper: ×2)
func _process(dt: float) -> void:
	if en_pausa or terminada:
		if terminada and victoria and jugador.vivo:   # 0.11.2: el Gunmancer celebra (emote del original)
			jugador.spr.avanzar(minf(dt, 0.05))
		capa.queue_redraw()
		return
	dt = minf(dt, 1.0 / 20.0)
	tiempo += dt
	var entrada := entrada_tactil
	if entrada == Vector2.ZERO:
		entrada = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if entrada == Vector2.ZERO:   # 0.11: WASD y stick izquierdo
		entrada = Input.get_vector("mover_izq", "mover_der", "mover_arr", "mover_aba")
	if entrada == Vector2.ZERO and guia != null:   # 1.0.4: «Ir solo» hacia el objetivo de la guía
		entrada = guia.direccion_sola()
	_controles(dt, entrada)
	_guardar_t -= dt
	if _guardar_t <= 0.0:   # 0.13: guardado automático de la partida a medias
		_guardar_t = float(Datos.b("guardado", "cada_seg", 60.0))
		if bool(Opciones.v.get("autoguardado", true)):
			Guardado.guardar_partida(self)
	_auto_t -= dt
	if _auto_t <= 0.0:   # 0.12: pociones automáticas
		_auto_t = 0.25
		var ip: int = Auto.pocion_a_beber(self)
		if ip >= 0:
			jugador.usar_pocion(ip)
	jugador.paso(dt, entrada)
	jugador.position = mapa.resolver(jugador.position, jugador.radio * 0.8)   # 0.9: rocas, árboles, muros
	Jefes.paso_sala(self)   # 0.18
	camara.position = jugador.position
	mapa.paso(dt)
	_aparecer(dt)
	_reubicar(dt)
	_rehacer_grid()
	_separar(dt)
	var n := enemigos.size()
	for i in n:
		var e = enemigos[i]
		if not e.quitado:
			e.paso(dt)
	if _hay_quitados:
		_hay_quitados = false
		enemigos = enemigos.filter(func(x): return not x.quitado)
	if not mapa.obst.is_empty():
		# 1.0.11: cada enemigo se separa de rocas y árboles un cuadro de cada dos, y solo cerca de la pantalla
		_resolver_par = not _resolver_par
		var cerca2: float = float(Datos.b("mundo", "resolver_radio", 1300.0)) ** 2
		var jp := jugador.position
		for k in range(1 if _resolver_par else 0, enemigos.size(), 2):
			var e = enemigos[k]
			if e.vivo and (e.jefe or e.position.distance_squared_to(jp) < cerca2):
				e.position = mapa.resolver(e.position, e.radio * 0.7)
	ev_mapa.paso(dt)
	caos.paso(dt)   # 0.17: reloj del Caos
	dia.paso(dt)   # 0.23.2
	if sinfin:
		sinfin.paso(dt)   # 0.24
	_recomp_t += dt
	if _recomp_t >= 2.0:   # 0.16: aviso del contrato
		_recomp_t = 0.0
		Recompensas.paso(self)
	_escaneo_t += dt
	if _escaneo_t >= 0.1:   # 0.14: escáner
		Torre.paso_escaneo(self, _escaneo_t)
		_escaneo_t = 0.0
	efx.paso(dt)
	bal.mover(dt)
	_mover_balas_enemigas(dt)
	_mover_zonas(dt)
	_gemas(dt)
	obj.paso(dt)
	npc_mapa.paso(dt)   # 0.20
	guia.paso(dt)   # 1.0.4
	libros_mapa.paso(dt)   # 0.22
	_efimeros(dt)
	capa.queue_redraw()

	if not jugador.vivo and not terminada:
		_terminar(false)
	elif mejoras_pendientes > 0 and not en_pausa:
		_abrir_mejora()

# ---------------------------------------------------------------- mundo (0.9: el mapa lo lleva mapa.gd)
func _aparecer(dt: float) -> void:
	var m := minuto()
	# jefes
	for j in Datos.jefes:
		var mj := float(j.minuto)
		if m >= mj and not _jefes_hechos.has(mj):
			_jefes_hechos.append(mj)
			var e := aparecer(str(j.base), _punto_borde(), j)
			if e:
				e.set_meta("minuto_jefe", mj)   # 0.13: si guardas con él vivo, vuelve a salir al continuar
				if bool(j.get("final", false)) and e.d.has("jefe_id"):
					Jefes.abrir_sala(self, e)   # 0.18: la sala del jefe original
			if bool(j.get("elite", false)):
				e.hacer_elite(_mod_al_azar())   # 0.8: las élites de los minutos 15 y 25 llevan un modificador del original
			if not bool(j.get("elite", false)):
				jefe_actual = e
				Sonido.musica_jefe(Datos.region, str(j.get("jefe_id", "")))
			hud.aviso("¡%s!" % str(j.nombre))
	if enemigos.size() >= int(Datos.b("mundo", "tope_enemigos", 220)):
		return
	var limite := float(Datos.b("mundo", "duracion_min", 30))
	for i in Datos.oleadas.size():
		var o: Dictionary = Datos.oleadas[i]
		if m < float(o.desde) or m > float(o.hasta) + (999.0 if m >= limite else 0.0):
			continue
		_oleada_t[i] -= dt
		if _oleada_t[i] > 0:
			continue
		# la frecuencia sube con el tiempo
		_oleada_t[i] = float(o.cada) / (1.0 + m * 0.045)
		var tipos: Dictionary = o.tipos
		var total := 0
		for k in tipos:
			total += int(tipos[k])
		var base := _punto_borde()
		for g in int(o.grupo) + int(m / 8.0):
			var r := _rng.randi_range(1, total)
			var elegido := ""
			for k in tipos:
				r -= int(tipos[k])
				if r <= 0:
					elegido = k
					break
			var nuevo := aparecer(elegido, base + Vector2(_rng.randf_range(-70, 70), _rng.randf_range(-70, 70)))
			# 0.8: manadas (vulfs) y élites al azar con un modificador del original
			if nuevo and int(nuevo.d.get("manada", 0)) > 1 and g == 0:
				for k in mini(int(nuevo.d.manada), 1 + int(m / float(Datos.b("mundo", "manada_cada_min", 1.0)))) - 1:   # 1.0: manadas que crecen con los minutos
					aparecer(elegido, base + Vector2(_rng.randf_range(-90, 90), _rng.randf_range(-90, 90)))
			var el: Dictionary = Datos.balance.get("elites", {})
			if nuevo and m >= float(el.get("desde_min", 5)) and _rng.randf() < (float(el.get("prob", 0.012)) + m * float(el.get("prob_por_min", 0.0012))) * float(desafio_ef.get("elites", 1.0)):
				nuevo.vida_max *= float(el.get("vida", 3.0))
				nuevo.vida = nuevo.vida_max
				nuevo.spr.scale *= float(el.get("escala", 1.25))
				nuevo.radio *= 1.2
				nuevo.hacer_elite(_mod_al_azar())

func _mod_al_azar() -> String:
	var k: Array = Datos.enemigos_mods().keys()
	return str(k[_rng.randi() % k.size()]) if not k.is_empty() else ""

## Los enemigos que se quedan muy atrás vuelven a aparecer por delante (como en los survivor), así no se acumulan lejos
var _reubicar_t := 0.0
func _reubicar(dt: float) -> void:
	_reubicar_t -= dt
	if _reubicar_t > 0:
		return
	_reubicar_t = 1.0
	var lejos := float(Datos.b("mundo", "radio_aparicion", 760)) * 1.75
	var hacia := entrada_tactil if entrada_tactil != Vector2.ZERO else Vector2.RIGHT.rotated(_rng.randf() * TAU)
	for e in enemigos:
		if e.vivo and e.jefe and e.position.distance_to(jugador.position) > lejos * 0.85:
			# el jefe no se queda atrás: reaparece cerca
			e.position = jugador.position + Vector2(520, 0).rotated(_rng.randf() * TAU)
			aviso_area(e.position, e.radio * 2.0, 0.5)
		elif e.vivo and not e.jefe and e.position.distance_to(jugador.position) > lejos:
			var ang := hacia.angle() + _rng.randf_range(-1.2, 1.2)
			e.position = jugador.position + Vector2(float(Datos.b("mundo", "radio_aparicion", 760)), 0).rotated(ang)

func _punto_borde() -> Vector2:
	return mapa.resolver(jugador.position + Vector2(float(Datos.b("mundo", "radio_aparicion", 760)), 0).rotated(_rng.randf() * TAU), 24.0)

func aparecer(tipo: String, pos: Vector2, extra: Dictionary = {}) -> Node2D:
	var datos: Dictionary = Datos.enemigos.get(tipo, {}).duplicate()
	if datos.is_empty():
		return null
	for k in extra:
		datos[k] = extra[k]
	var e: Node2D
	if not _pool_e.is_empty():
		e = _pool_e.pop_back()
	else:
		e = Enemigo.new()
		entidades.add_child(e)
	e.position = pos
	e.iniciar(self, tipo, datos, minuto())
	Recompensas.al_aparecer(self, e)   # 0.16: desafíos
	if caos:
		caos.al_aparecer(e)   # 0.17: nivel de Caos
	enemigos.append(e)
	if e.jefe or e.elite or bool(datos.get("elite", false)):
		Sonido.voz(tipo, "alerta", -6, 0.6)
	if e.jefe:
		hud.jefe(e)
		jugador.vibrar(160, 0.6)   # 0.11
	return e

## 0.2: el enemigo no se borra: se esconde y vuelve al pool; la lista se compacta una vez por cuadro
var _pool_e: Array = []
var _hay_quitados := false
func quitar_enemigo(e: Node2D) -> void:
	if e.quitado:
		return
	e.quitado = true
	e.visible = false
	_hay_quitados = true
	_pool_e.append(e)

var _oro_resto := 0.0
func al_morir(e: Node2D) -> void:
	bajas += 1
	if e.jefe:   # 1.0.10: Esencia del Caos (jefes finales siempre; los demás jefes, en lo difícil)
		if bool(e.d.get("final", false)):
			esencia_partida += 10
		elif Armeria.extremo(self):
			esencia_partida += 3
	if not eco_listo and Armeria.tiene_pasiva("eco"):
		_eco_bajas += 1
		if _eco_bajas >= 10:
			_eco_bajas = 0
			eco_listo = true
	if randf() < float(jugador.torre_bono.get("robo", 0.0)):   # 1.0.9: robo de vida
		jugador.curar(jugador.vida_max * 0.02)
	if e.encantado > 0:
		_encantados = maxi(0, _encantados - 1)
	var valor := int(round(float(e.d.get("exp", 1)) * (1.0 + minuto() * float(Datos.b("survivor", "exp_por_minuto", 0.08)))))
	if e.jefe or e.elite:
		valor = 30
		for i in 8:
			_soltar(e.position + Vector2(40, 0).rotated(TAU * i / 8.0), 3, 0)
		_soltar(e.position, 1, 2)
	_soltar(e.position, valor, 0)
	Torre.botin_enemigo(self, e)   # 0.14: recursos para la Torre
	if e.jefe:
		Recompensas.al_morir_jefe(self, e)   # 0.16: prueba de caza de jefe
		Jefes.al_morir(self, e)   # 0.19: jefes vencidos, alma fracturada, manos
	elif e.elite and bool(e.d.get("minijefe", false)):
		Recompensas.dar_prueba_partida(self, Datos.region, e.position)   # 0.18: minijefe
		Jefes.al_morir(self, e)   # 0.20.1: los minijefes con IA propia cuentan para el Grimorio
	caos.al_morir(e)   # 0.17: grietas y jefes hacen retroceder el Caos
	if sinfin:
		sinfin.al_morir(e)   # 0.24
	# 0.10.3: economía en balance.json "economia" (el oro sale a medias y los decimales se acumulan)
	if _rng.randf() < float(Datos.b("economia", "prob_oro", 0.35)) or e.jefe:
		_oro_resto += float(e.d.get("oro", 1)) * (float(Datos.b("economia", "mult_oro_jefe", 10)) if e.jefe else float(Datos.b("economia", "mult_oro", 1.0)))
		if _oro_resto >= 1.0:
			_soltar(e.position + Vector2(12, 6), int(_oro_resto), 1)
			_oro_resto -= int(_oro_resto)
	if _rng.randf() < float(Datos.b("economia", "prob_corazon", 0.012)):
		_soltar(e.position + Vector2(-12, 6), 1, 2)
	var s := Sonido.voz_de(e.id, "muerte")   # 0.10: la muerte de cada enemigo del original
	if s == "":
		s = "muerte"
	match e.id:
		"mecana", "torreta": s = "muerte_mecana"
		"aojato": s = "muerte_aojato"
		"cria_cabricornio": s = "muerte_cria"
		"cabricornio": s = "muerte_bill"
		"mecaguardian", "mecaguardian_endeble", "constructora": s = "muerte_robot"
	Sonido.efecto(s, -8)
	obj.al_morir(e)
	if e.robado > 0:   # 0.8: el phibb suelta el oro que te robó, y algo más
		_soltar(e.position + Vector2(-14, 4), int(e.robado * 1.5), 1)
	if e.jefe:
		jefes_vencidos += 1
	if e == jefe_actual:
		jefe_actual = null
		hud.jefe(null)
		Sonido.musica_region(Datos.region)
		Sonido.fanfarria(str(e.d.get("jefe_id", "")))   # 1.0: fanfarria del original
		if bool(e.d.get("final", false)):
			jefe_final_id = str(e.d.get("jefe_id", ""))   # 0.20
			_terminar(true)

func _soltar(pos: Vector2, valor: int, tipo: int) -> void:
	# 1.0.11: con muchas gemas en el suelo, la nueva se suma a otra del mismo tipo que esté cerca (la más cercana de unas
	# pocas al azar y a menos de 220 px), para que la experiencia no se vaya lejos de donde cae.
	# Antes solo probaba una al azar y, si no era del mismo tipo, se añadía igual (llegaba a 800 gemas).
	var tope := int(Datos.b("mundo", "tope_gemas", 250))
	if gemas.size() > tope and tipo != 2:   # experiencia y oro; los corazones no
		var mejor = null
		var md := INF
		for k in 16:
			var g = gemas[_rng.randi_range(0, gemas.size() - 1)]
			if int(g[2]) == tipo and g.size() <= 3:
				var d2: float = g[0].distance_squared_to(pos)
				if d2 < md:
					md = d2
					mejor = g
		if mejor != null and md < 220.0 * 220.0:
			mejor[1] += valor
			return
	gemas.append([pos, valor, tipo])

## 0.2: clave entera de celda (más rápida que Vector2i en el diccionario)
static func _celda(x: int, y: int) -> int:
	return (x + 32768) * 65536 + (y + 32768)

func _rehacer_grid() -> void:
	_grid.clear()
	for e in enemigos:
		if not e.vivo or e.quitado:
			continue
		var k := _celda(int(floor(e.position.x / CELDA)), int(floor(e.position.y / CELDA)))
		var c = _grid.get(k)
		if c != null:
			c.append(e)
		else:
			_grid[k] = [e]

## 0.2: separación por lotes: los enemigos de una misma celda se empujan para no apilarse en un punto
func _separar(dt: float) -> void:
	for c in _grid.values():
		var m: int = mini(c.size(), 10)
		if m < 2:
			continue
		for i in m:
			var a = c[i]
			if a.jefe:
				continue
			for j in range(i + 1, m):
				var b = c[j]
				var dd: Vector2 = a.position - b.position
				var lim: float = (a.radio + b.radio) * 0.8
				var l2 := dd.length_squared()
				if l2 < lim * lim and l2 > 0.01:
					var l := sqrt(l2)
					var emp := dd / l * (lim - l) * 0.5 * minf(1.0, dt * 12.0)
					a.position += emp
					if not b.jefe:
						b.position -= emp

func vecinos(pos: Vector2, r: float) -> Array:
	var res: Array = []
	var a := Vector2i(int(floor((pos.x - r) / CELDA)), int(floor((pos.y - r) / CELDA)))
	var b := Vector2i(int(floor((pos.x + r) / CELDA)), int(floor((pos.y + r) / CELDA)))
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			var c = _grid.get(_celda(x, y))
			if c:
				for e in c:
					if e.position.distance_squared_to(pos) <= (r + e.radio) * (r + e.radio):
						res.append(e)
	return res

## 1.0: el jefe vivo más cercano (de partida, de evento del Caos o de Sin Fin) dentro de r; la lista se rehace cada 0,5 s
var _jefes_vivos: Array = []
var _jefes_t := 0.0
func jefe_cerca(pos: Vector2, r: float) -> Node2D:
	if tiempo - _jefes_t > 0.5:
		_jefes_t = tiempo
		_jefes_vivos = enemigos.filter(func(e): return e.vivo and e.jefe and e.encantado <= 0)
	var mejor: Node2D = null
	var md := r * r
	for e in _jefes_vivos:
		if is_instance_valid(e) and e.vivo:
			var d2: float = e.position.distance_squared_to(pos)
			if d2 <= md:
				md = d2
				mejor = e
	return mejor

func enemigo_cercano(pos: Vector2, r: float, excluir = null, solo_hostiles: bool = false) -> Node2D:
	var mejor: Node2D = null
	var md := r * r
	for e in (vecinos(pos, r) if r < 700 else enemigos):
		if e == excluir or not e.vivo or (solo_hostiles and e.encantado > 0):
			continue
		var dd: float = e.position.distance_squared_to(pos)
		if dd < md:
			md = dd
			mejor = e
	return mejor

# ---------------------------------------------------------------- balas del jugador
func mult_elemento(k: String) -> float:
	return 1.0 + jugador.pasiva(k) + float(_bono_estaciones.get(k, 0.0))

## 0.23: estaciones de investigación investigadas (recetas especiales): +6 % de daño de su elemento
var _bono_estaciones: Dictionary = {}
func _preparar_estaciones() -> void:
	_bono_estaciones = {}
	for r in Torre.D().get("estaciones_investigacion", {}):
		if Datos.investigada(r):
			var ei: Dictionary = Torre.D().estaciones_investigacion[r]
			_bono_estaciones[str(ei.elemento)] = float(_bono_estaciones.get(str(ei.elemento), 0.0)) + float(ei.bono)

func tope_balas() -> int:
	return int(Opciones.v.get("tope_proyectiles", Datos.b("mundo", "tope_proyectiles", 900)))

func disparar_bala(pos: Vector2, dir: Vector2, id: String, arma: Dictionary, polvoras: Array = [], destino: Vector2 = Vector2.ZERO) -> void:
	bal.disparar(pos, dir, id, arma, polvoras, destino)

## Pólvora de telequinesis: las gemas de alrededor del impacto vuelan hacia ti
func atraer_gemas(pos: Vector2, r: float) -> void:
	for g in gemas:
		if g[0].distance_squared_to(pos) < r * r:
			g.append(true)

# ---------------------------------------------------------------- ataques enemigos
func disparo_enemigo(pos: Vector2, dir: Vector2, vel: float, dano: float, color: Color, elemento: String = "", vida: float = 3.5) -> void:
	if balas_enemigas.size() >= int(Datos.b("mundo", "tope_balas_enemigas", 260)):
		return
	var b := BalaEnemiga.new()
	b.elemento = elemento
	b.pos = pos
	b.vel = dir * vel
	b.dano = dano * float(Datos.b("survivor", "dano_balas", 0.6))
	b.vida = vida
	b.radio = 9.0
	b.color = color if elemento == "" else COLOR_ELEMENTO.get(elemento, color)
	balas_enemigas.append(b)

## 0.8: color de los ataques de cada elemento
const COLOR_ELEMENTO := {"fuego": Color(1.0, 0.45, 0.1), "frio": Color(0.55, 0.85, 1.0), "congelar": Color(0.75, 0.95, 1.0), "veneno": Color(0.5, 0.95, 0.2),
	"electrico": Color(0.75, 0.6, 1.0), "fuerza": Color(0.9, 0.85, 0.7), "caos": Color(0.85, 0.2, 0.55)}

func bomba_enemiga(desde: Vector2, hacia: Vector2, dano: float, area: float, elemento: String = "") -> void:
	var b := BalaEnemiga.new()
	b.elemento = elemento
	b.bomba = true
	b.origen = desde
	b.destino = hacia
	b.pos = desde
	b.dano = dano
	b.dur = clampf(desde.distance_to(hacia) / 300.0, 0.6, 1.4)
	b.vida = b.dur
	b.radio = 12.0
	b.area = area
	b.color = COLOR_ELEMENTO.get(elemento, Color(0.55, 0.45, 0.35))
	balas_enemigas.append(b)
	aviso_area(hacia, area, b.dur)

func _mover_balas_enemigas(dt: float) -> void:
	var w := 0
	var centro := jugador.position + Vector2(0, -30)
	for i in balas_enemigas.size():
		var b: BalaEnemiga = balas_enemigas[i]
		var viva := true
		b.vida -= dt
		if b.bomba:
			b.t += dt
			var k := clampf(b.t / b.dur, 0.0, 1.0)
			b.pos = b.origen.lerp(b.destino, k) + Vector2(0, -sin(k * PI) * 140.0)
			if k >= 1.0:
				onda(b.destino, b.area, b.dano, b.color, b.elemento)
				if b.elemento in ["fuego", "veneno", "frio", "electrico", "caos"]:
					peligro(b.destino, b.area * 0.8, 3.0, b.elemento, b.dano * 0.15)
				viva = false
		else:
			b.pos += b.vel * dt
			if b.vida <= 0:
				viva = false
			elif b.pos.distance_squared_to(centro) < (b.radio + jugador.radio) * (b.radio + jugador.radio):
				herir_jugador(b.dano, b.pos, "bala", b.elemento)
				viva = false
		if viva:
			balas_enemigas[w] = b
			w += 1
	balas_enemigas.resize(w)

## Golpe en área (al jugador)
func onda(pos: Vector2, r: float, dano: float, color: Color, elemento: String = "") -> void:
	zonas.append({"pos": pos, "r": r, "t": 0.0, "dur": 0.35, "tipo": "destello", "color": Color(color, 0.5)})
	if jugador.position.distance_to(pos) < r + jugador.radio:
		herir_jugador(dano, pos, "area", elemento)
		if elemento == "fuerza":
			jugador.empujar((jugador.position - pos).normalized() * 600.0)
	Sonido.efecto("golpe", -6, 0.1)

func aviso_area(pos: Vector2, r: float, dur: float) -> void:
	avisos.append({"pos": pos, "r": r, "t": 0.0, "dur": dur, "linea": false})

func aviso_linea(pos: Vector2, dir: Vector2, largo: float, dur: float) -> void:
	avisos.append({"pos": pos, "dir": dir, "largo": largo, "t": 0.0, "dur": dur, "linea": true, "r": 40.0})

var registro_dano: Dictionary = {}   # para las pruebas: de dónde viene el daño

## 0.8: zona del suelo que daña al jugador (rastros de élites, charcos de las bombas de elemento)
func peligro(pos: Vector2, r: float, dur: float, elemento: String, dano: float) -> void:
	if zonas.size() < 120:
		zonas.append({"pos": pos, "r": r, "t": 0.0, "dur": dur, "tipo": "peligro", "elemento": elemento, "dano": dano, "cada": 0.5, "acum": 0.0,
			"color": Color(COLOR_ELEMENTO.get(elemento, Color.RED), 0.3)})

## Rayo enemigo: daña si el jugador está en la línea (ojo y testigo del Caos, autómatas, la Reina rape)
func rayo_enemigo(desde: Vector2, dir: Vector2, largo: float, ancho: float, dano: float, elemento: String) -> void:
	var fin := desde + dir * largo
	rayos.append([desde, fin, 0.3, COLOR_ELEMENTO.get(elemento, Color(1, 0.3, 0.3))])
	var cp := Geometry2D.get_closest_point_to_segment(jugador.position + Vector2(0, -30), desde, fin)
	if cp.distance_to(jugador.position + Vector2(0, -30)) < ancho + jugador.radio:
		herir_jugador(dano, desde, "rayo", elemento)

func herir_jugador(cant: float, _desde: Vector2, fuente: String = "", elemento: String = "") -> void:
	if terminada:
		return
	# 0.8: resistencias del equipo (encantamientos y pociones del original) y estados elementales
	if elemento != "":
		cant *= maxf(0.2, 1.0 - jugador.pasiva("res_" + {"congelar": "frio"}.get(elemento, elemento)))
	if jugador.herir(cant):
		if elemento != "":
			jugador.estado_elemental(elemento, cant)
		registro_dano[fuente] = float(registro_dano.get(fuente, 0.0)) + cant
		Sonido.efecto("dano_jugador", -4, 0.15)
		Opciones.vibrar(40)
		hud.golpe()
		numeros.append([jugador.position + Vector2(0, -90), str(int(cant)), 0.8, Color(1, 0.35, 0.3)])

func _mover_zonas(dt: float) -> void:
	var quitar: Array = []
	for z in zonas:
		z.t += dt
		match str(z.tipo):
			"estela":
				z.acum += dt
				if z.acum >= z.cada:
					z.acum = 0.0
					for e in vecinos(z.pos, z.r):
						if e.vivo and e.encantado <= 0:
							bal.efecto_estela(e, str(z.elemento))
					if str(z.elemento) == "order":   # 0.23: el rastro de orden borra el Caos del suelo
						bal._limpiar_caos(z.pos, z.r)
			"barro":   # 0.23: losa de suelo invocada: frena a quien la pisa
				for e in vecinos(z.pos, z.r):
					if e.vivo and not e.jefe:
						e.barro = maxf(e.barro, 0.3)
			"roca", "hielo":
				if z.get("rueda", false) and z.has("vel"):   # 0.23: pólvora de inercia: el pedrusco sale rodando
					z.pos += z.vel * dt
					z.vel = z.vel.move_toward(Vector2.ZERO, 120.0 * dt)
					for e in vecinos(z.pos, z.r):
						if e.vivo and not e.jefe and e.encantado <= 0 and z.vel.length() > 40.0:
							e.herir(18.0 * dt * 10.0, z.vel.normalized() * 120.0, "force", false)
				# bloquean el paso: empujan fuera a los enemigos (el muro de hielo además los congela poco a poco)
				var hielo: bool = z.tipo == "hielo"
				var centro: Vector2 = z.pos
				var r: float = z.r + (z.largo * 0.5 if hielo else 0.0)
				for e in vecinos(centro, r):
					if not e.vivo or e.jefe:
						continue
					var dd: Vector2
					if hielo:
						var rel: Vector2 = e.position - z.pos
						var a: float = clampf(rel.dot(z.dir), -z.largo * 0.5, z.largo * 0.5)
						dd = e.position - (z.pos + z.dir * a)
					else:
						dd = e.position - centro
					var lim: float = z.r + e.radio
					if dd.length() < lim:
						e.position += dd.normalized() * (lim - dd.length())
						if hielo:
							e.frio = minf(float(Datos.b("efectos", "frio_max", 0.6)), e.frio + dt * 0.5)
							e.frio_t = 2.0
			"esfera":
				# bola de metal: rueda, golpea y rebota hacia el siguiente enemigo
				z.pos += z.vel * dt
				z.vel = z.vel.move_toward(Vector2.ZERO, 60.0 * dt)
				for e in vecinos(z.pos, z.r):
					if e.vivo and e.encantado <= 0 and tiempo - float(z.golpes.get(e.get_instance_id(), -9.0)) > 0.5:
						z.golpes[e.get_instance_id()] = tiempo
						e.herir(z.dano, z.vel.normalized() * 220.0, "force")
						var otro = enemigo_cercano(z.pos, 260.0, e, true)
						z.vel = ((otro.position - z.pos).normalized() if otro else -z.vel.normalized()) * maxf(z.vel.length(), 220.0)
		if z.tipo == "charco":
			z.acum += dt
			if z.acum >= z.cada:
				z.acum = 0.0
				for e in vecinos(z.pos, z.r):
					if e.vivo and e.encantado <= 0:
						e.veneno = mini(70, e.veneno + int(z.pilas))
						e.veneno_t = maxf(e.veneno_t, 1.0)
		elif z.tipo == "peligro":
			z.acum += dt
			if z.acum >= z.cada:
				z.acum = 0.0
				if jugador.position.distance_to(z.pos) < z.r + jugador.radio:
					herir_jugador(float(z.dano), z.pos, "suelo", str(z.elemento))
		elif z.tipo == "espinas":
			z.acum += dt
			if z.acum >= z.cada:
				z.acum = 0.0
				for e in vecinos(z.pos, z.r):
					if e.vivo and e.encantado <= 0:
						e.herir(z.dano, Vector2.ZERO, "espinas")
		if z.t >= z.dur:
			quitar.append(z)
	for z in quitar:
		zonas.erase(z)
	var qa: Array = []
	for a in avisos:
		a.t += dt
		if a.t >= a.dur:
			qa.append(a)
	for a in qa:
		avisos.erase(a)

# ---------------------------------------------------------------- gemas, experiencia y mejoras
func _gemas(dt: float) -> void:
	var iman := float(Datos.b("jugador", "iman", 90)) * (1.0 + 0.15 * (nivel / 5)) * (1.0 + float(jugador.torre_bono.get("iman", 0.0)))
	var quitar: Array = []
	for g in gemas:
		var d: Vector2 = jugador.position - g[0]
		var l := d.length()
		if l < iman or g.size() > 3:
			g[0] += d / maxf(l, 1.0) * minf(l, 620.0 * dt)
		if l < jugador.radio + 12:
			quitar.append(g)
			match int(g[2]):
				0:
					experiencia += float(g[1]) * (1.0 + float(jugador.torre_bono.get("experiencia", 0.0))) * dia.mult_exp()
					Sonido.efecto("recoger", -14, 0.05)
				1:
					oro += int(round(float(g[1]) * (1.0 + float(jugador.torre_bono.get("oro", 0.0)))))
					Sonido.efecto("objeto", -12, 0.08)
				2:
					jugador.curar(jugador.vida_max * 0.2)
					Sonido.efecto("curar", -4)
	for g in quitar:
		gemas.erase(g)
	while experiencia >= exp_sig:
		experiencia -= exp_sig
		nivel += 1
		exp_sig = exp_sig * float(Datos.b("survivor", "exp_crece", 1.22)) + float(Datos.b("survivor", "exp_suma", 3))
		exp_sig = minf(exp_sig, float(Datos.b("survivor", "exp_tope_base", 24)) + nivel * float(Datos.b("survivor", "exp_tope_nivel", 7)))
		mejoras_pendientes += 1

func _abrir_mejora() -> void:
	var ops := opciones_mejora()
	if ops.is_empty():
		mejoras_pendientes = 0
		return
	en_pausa = true
	Sonido.efecto("nivel", -4)
	var m := Mejora.new()
	m.opciones = ops
	m.elegido.connect(_al_elegir.bind(m))
	if Auto.mejoras_activas():
		m.auto = Auto.elegir(ops, self)
	hud.add_child(m)
	Mando.enfocar(m)

func _al_elegir(op: Dictionary, m: Node) -> void:
	aplicar_mejora(op)
	m.queue_free()
	mejoras_pendientes -= 1
	en_pausa = false

## 0.6: elegir 1 de varias cosas fuera de la subida de nivel (cofres de hierro y piedra)
func abrir_eleccion(ops: Array, titulo: String) -> void:
	if ops.is_empty():
		return
	en_pausa = true
	var m := Mejora.new()
	m.opciones = ops
	m.titulo = titulo
	if Auto.mejoras_activas():
		m.auto = Auto.elegir(ops, self)
	m.elegido.connect(func(op):
		aplicar_mejora(op)
		m.queue_free()
		en_pausa = false)
	hud.add_child(m)
	Mando.enfocar(m)

## La teletransportadora solo sale si se puede apuntar a mano (0.11: segundo joystick o mando)
var BALAS_FUERA: Array:
	get: return [] if (bool(Opciones.v.get("joystick_apuntar", false)) or Mando.hay_mando()) else ["teleport"]

## Opciones de subida de nivel: armas, balas, recámaras, pólvoras o encantamientos (0.3/0.4)
func opciones_mejora() -> Array:
	var todas: Array = []
	var j = jugador
	var fams: Dictionary = Datos.mejoras.get("familias", {})
	var bloqueos := bool(Opciones.v.get("bloqueos_investigacion", false))   # 0.5: modo con los bloqueos del original
	# armas nuevas (hasta 3) y especiales a partir del nivel 18
	if j.armas.size() < j.MAX_ARMAS:
		for f in Datos.familias_armas:
			var fa: Dictionary = Datos.familias_armas[f]
			if j.tiene_arma(f) or not load("res://scripts/core/cruce.gd").familia_permitida(f, j.personaje):   # 1.0.12
				continue
			if bool(fa.get("rara", false)) or bool(fa.get("jefe", false)) and f != "wallace":
				# 0.23: armas raras y de jefe: solo las que conoces (planos de cofres, pruebas de caza), desde el nivel 12
				if nivel >= 12 and f in Torre.conocidas("armas"):
					todas.append({"tipo": "arma_nueva", "familia": f, "peso": 1})
			elif bool(fa.especial):
				if nivel >= 18:
					todas.append({"tipo": "arma_nueva", "familia": f, "peso": 1})
			else:
				todas.append({"tipo": "arma_nueva", "familia": f, "peso": 3})
	for i in j.armas.size():
		var a = j.armas[i]
		if a.nivel < a.max_nivel() and nivel >= a.nivel * 3:
			todas.append({"tipo": "arma", "indice": i, "nivel": a.nivel + 1, "peso": 3})
		if a.recamaras.size() < a.max_recamaras:
			todas.append({"tipo": "recamara", "indice": i, "peso": 4 if not j.hay_recamara_vacia() else 1})
	# balas
	var tengo := {}
	for id in j.balas_todas():
		tengo[Datos.familia_de(id)] = id
	if j.hay_recamara_vacia():
		for f in fams:
			if not tengo.has(f) and not f in BALAS_FUERA:
				var id := Datos.id_bala(f, 1)
				if Datos.balas.has(id) and (not bloqueos or Datos.bala_desbloqueada(id)):
					todas.append({"tipo": "bala", "id": id, "peso": 3})
	for f in tengo:
		var id: String = tengo[f]
		var n := int(Datos.balas.get(id, {}).get("nivel", 1))
		if n < Datos.nivel_max(f) and (not bloqueos or Datos.bala_desbloqueada(Datos.id_bala(f, n + 1))):
			todas.append({"tipo": "subir", "id": id, "nuevo": Datos.id_bala(f, n + 1), "peso": 5})
		# 0.5: investigación en la partida: la bala pasa a su nivel «+» siguiente (los proyectiles «+1..+4» del original)
		var mas: int = j.nivel_mas(id)
		if mas < Datos.mas_max(id):
			todas.append({"tipo": "investigar", "id": id, "mas": mas + 1, "peso": int(Datos.b("investigacion", "peso_carta", 3))})
	# pólvoras
	var pol := {}
	for pid in j.polvoras_cargadas():
		pol[Datos.familia_polvora(pid)] = pid
	if j.hay_hueco_polvora():
		var ofrecidas := 0
		var lista: Array = Datos.mejoras.get("polvoras", {}).get("jugables", []).duplicate()
		lista.shuffle()
		for f in lista:
			if pol.has(f) or ofrecidas >= 2:
				continue
			var pid := Datos.id_polvora(f, 1)
			if pid == "" or (bloqueos and not Datos.polvora_desbloqueada(pid)):
				continue
			# más peso si le va bien a alguna bala que llevas
			var afin := 0
			for bid in j.tambor:
				afin = maxi(afin, Datos.afinidad_polvora(pid, Datos.familia_de(bid)))
			todas.append({"tipo": "polvora", "id": pid, "peso": 2 + afin * 2})
			ofrecidas += 1
	for f in pol:
		var pid: String = pol[f]
		var n := int(Datos.polvoras.get(pid, {}).get("nivel", 1))
		if n < Datos.nivel_max_polvora(f) and (not bloqueos or Datos.polvora_desbloqueada(Datos.id_polvora(f, n + 1))):
			todas.append({"tipo": "subir_polvora", "id": pid, "nuevo": Datos.id_polvora(f, n + 1), "peso": 3})
	for k in Datos.mejoras.get("pasivas", {}):
		var pp: Dictionary = Datos.mejoras.pasivas[k]
		if j.nivel_pasiva(k) < int(pp.max):
			todas.append({"tipo": "pasiva", "id": k, "actual": j.nivel_pasiva(k), "peso": 2})
	var res: Array = []
	while res.size() < 3 and not todas.is_empty():
		var total := 0
		for o in todas:
			total += int(o.peso)
		var r := _rng.randi_range(1, total)
		for o in todas:
			r -= int(o.peso)
			if r <= 0:
				res.append(o)
				todas.erase(o)
				# no dos ofertas del mismo arma/bala
				todas = todas.filter(func(x): return not (x.tipo == o.tipo and x.get("id", x.get("familia", x.get("indice", -1))) == o.get("id", o.get("familia", o.get("indice", -2)))))
				break
	if res.is_empty():
		res.append({"tipo": "curar", "peso": 1})
	return res

func aplicar_mejora(op: Dictionary) -> void:
	var j = jugador
	match str(op.tipo):
		"arma_nueva":
			j.anadir_arma(str(op.familia))
			hud.aviso("¡%s!" % j.armas[-1].nombre())
		"arma":
			j.armas[int(op.indice)].poner_nivel(int(op.nivel))
		"recamara":
			j.armas[int(op.indice)].recamaras.append({"bala": "", "polvoras": []})
			j.auto_cargar()
		"bala":
			if not j.cargar_bala(str(op.id)):
				hud.aviso("Bala guardada en la mochila")
		"subir":
			j.subir_bala(str(op.id), str(op.nuevo))
		"polvora":
			if not j.cargar_polvora(str(op.id)):
				hud.aviso("Pólvora guardada en la mochila")
		"subir_polvora":
			j.subir_polvora(str(op.id), str(op.nuevo))
		"encantamiento", "pocion":
			obj.dar(op)
		"investigar":
			var fam := Datos.familia_de(str(op.id))
			j.mas_partida[fam] = int(j.mas_partida.get(fam, 0)) + 1
		"pasiva":
			j.pasivas[op.id] = j.nivel_pasiva(op.id) + 1
			if op.id == "vida":
				j.recalcular_vida()   # 0.6: suma también la salud del equipo
		"curar":
			j.curar(j.vida_max * 0.3)
			oro += 25
	Sonido.efecto("carga_bala", -6)

func contar_dano(c: float) -> void:
	dano_total += c

func numero(pos: Vector2, cant: float, fuente: String, critico: bool = false) -> void:
	if not bool(Opciones.v.get("numeros", true)) or numeros.size() > 80:
		return
	var col := Color.WHITE
	if fuente != "":
		col = Datos.color_familia(fuente) if fuente in Datos.mejoras.get("familias", {}) else Color(1, 0.9, 0.7)
	if critico:
		numeros.append([pos, "%d!" % int(round(cant)), 0.9, Color(1, 0.9, 0.2)])
		return
	numeros.append([pos, str(int(round(cant))), 0.7, col])

func _efimeros(dt: float) -> void:
	for n in numeros:
		n[2] -= dt
		n[0].y -= 40 * dt
	numeros = numeros.filter(func(n): return n[2] > 0)
	for r in rayos:
		r[2] -= dt
	rayos = rayos.filter(func(r): return r[2] > 0)

# ---------------------------------------------------------------- dibujo por lotes
# ---------------------------------------------------------------- 1.0.11: dibujo por lotes
## Círculos y gemas como texturas pequeñas: el motor junta en una sola llamada de dibujo todos los rectángulos con la
## misma textura, mientras que cada draw_circle o polígono era una llamada aparte con decenas de triángulos.
var _disco: Texture2D
var _tex_gema: Array = []   # rombo (se tiñe), moneda y corazón

static func _img_disco(n: int) -> Image:
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var r := n * 0.5
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - r, y + 0.5 - r).length()
			im.set_pixel(x, y, Color(1, 1, 1, clampf(r - d, 0.0, 1.0)))
	return im

func _texturas_lote() -> void:
	_disco = ImageTexture.create_from_image(_img_disco(64))
	var n := 32
	var rombo := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var v := absf(x + 0.5 - n * 0.5) / (n * 0.35) + absf(y + 0.5 - n * 0.5) / (n * 0.5)
			rombo.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - v) * n * 0.25, 0.0, 1.0)))
	var moneda := _img_disco(n)
	var corazon := _img_disco(n)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length()
			var a: float = moneda.get_pixel(x, y).a
			moneda.set_pixel(x, y, Color(Color(0.6, 0.4, 0.1) if d > n * 0.5 - 2.5 else Color(1.0, 0.82, 0.25), a))
			var cruz := (absf(x + 0.5 - n * 0.5) < n * 0.1 and absf(y + 0.5 - n * 0.5) < n * 0.3) or (absf(y + 0.5 - n * 0.5) < n * 0.1 and absf(x + 0.5 - n * 0.5) < n * 0.3)
			corazon.set_pixel(x, y, Color(Color.WHITE if cruz else Color(1.0, 0.3, 0.35), a))
	_tex_gema = [ImageTexture.create_from_image(rombo), ImageTexture.create_from_image(moneda), ImageTexture.create_from_image(corazon)]

## Círculo relleno con la textura del disco (se junta con los demás en una llamada)
func disco(c: CanvasItem, pos: Vector2, r: float, col: Color) -> void:
	c.draw_texture_rect(_disco, Rect2(pos.x - r, pos.y - r, r * 2.0, r * 2.0), false, col)

func _dibujar() -> void:
	var c := capa
	if _disco == null:
		_texturas_lote()
	var vis := Rect2(camara.position - Vector2(900, 600), Vector2(1800, 1200))
	Jefes.dibujar_sala(self, c)   # 0.18
	# 0.14: el escáner del original (ojo sobre lo que escaneas y el progreso)
	var de: Array = Torre.dibujo_escaneo(self)
	if not de.is_empty():
		var pe: Vector2 = de[0] + Vector2(0, -70)
		var ojo: Texture2D = Datos.textura(str(Torre.D().get("icono_escaner", "")))
		c.draw_circle(pe, 22, Color(0.05, 0.03, 0.08, 0.6))
		c.draw_arc(pe, 22, -PI / 2, -PI / 2 + TAU * float(de[1]), 32, Color(0.55, 1.0, 0.85), 4.0, true)
		if ojo:
			c.draw_texture_rect(ojo, Rect2(pe - Vector2(15, 10), Vector2(30, 20)), false, Color(0.75, 1.0, 0.9))
	for a in avisos:
		var k: float = a.t / a.dur
		if a.linea:
			var fin: Vector2 = a.pos + a.dir * a.largo
			c.draw_line(a.pos, fin, Color(1, 0.2, 0.15, 0.25 + 0.3 * k), 46.0)
		else:
			c.draw_circle(a.pos, a.r, Color(1, 0.25, 0.15, 0.12 + 0.18 * k))
			c.draw_arc(a.pos, a.r, 0, TAU, 40, Color(1, 0.35, 0.2, 0.8), 2.5)
			c.draw_arc(a.pos, a.r * k, 0, TAU, 40, Color(1, 0.5, 0.3, 0.6), 2.0)
	for z in zonas:
		var k2: float = z.t / z.dur
		if z.tipo == "estela":
			disco(c, z.pos, z.r * (1.0 - k2 * 0.4), Color(z.color, z.color.a * (1.0 - k2)))
		elif z.tipo == "barro":   # 0.23
			var ab := 1.0 - maxf(0.0, (k2 - 0.8) / 0.2)
			c.draw_set_transform(z.pos, 0.0, Vector2(1.0, 0.6))
			c.draw_circle(Vector2.ZERO, z.r, Color(0.5, 0.38, 0.24, 0.55 * ab))
			c.draw_arc(Vector2.ZERO, z.r, 0, TAU, 32, Color(0.32, 0.22, 0.12, 0.8 * ab), 4.0)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		elif z.tipo == "roca":
			var desg: float = 1.0 - k2 * 0.35
			c.draw_circle(z.pos + Vector2(4, 6), z.r * desg, Color(0, 0, 0, 0.3))
			c.draw_circle(z.pos, z.r * desg, z.color)
			c.draw_circle(z.pos + Vector2(-z.r * 0.3, -z.r * 0.3) * desg, z.r * 0.35 * desg, z.color.lightened(0.25))
			c.draw_arc(z.pos, z.r * desg, 0, TAU, 24, Color(0.25, 0.2, 0.15), 3.0)
		elif z.tipo == "hielo":
			var a2 := 1.0 - maxf(0.0, (k2 - 0.8) / 0.2)
			var n_bloques := 6
			for bi in n_bloques:
				var pp: Vector2 = z.pos + z.dir * (-z.largo * 0.5 + z.largo * (bi + 0.5) / n_bloques)
				c.draw_rect(Rect2(pp - Vector2(16, 30), Vector2(32, 40)), Color(z.color, 0.8 * a2))
				c.draw_rect(Rect2(pp - Vector2(16, 30), Vector2(32, 40)), Color(1, 1, 1, 0.6 * a2), false, 2.0)
		elif z.tipo == "esfera":
			c.draw_circle(z.pos + Vector2(3, 8), z.r, Color(0, 0, 0, 0.3))
			c.draw_circle(z.pos, z.r, z.color)
			c.draw_circle(z.pos + Vector2(-8, -8), z.r * 0.35, Color(1, 1, 1, 0.55))
			c.draw_arc(z.pos, z.r, 0, TAU, 24, Color(0.3, 0.32, 0.36), 3.0)
		elif z.tipo == "charco":
			var a := 1.0 - maxf(0.0, (k2 - 0.7) / 0.3)
			c.draw_set_transform(z.pos, 0.0, Vector2(1.0, 0.55))
			disco(c, Vector2.ZERO, z.r, Color(0.35, 0.75, 0.15, 0.35 * a))
			disco(c, Vector2(z.r * 0.3, -z.r * 0.2), z.r * 0.35, Color(0.6, 0.95, 0.3, 0.3 * a))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		elif z.tipo == "espinas":
			c.draw_circle(z.pos, z.r, Color(0.2, 0.55, 0.2, 0.32))
			for i in 7:
				var p: Vector2 = z.pos + Vector2(z.r * 0.65, 0).rotated(i * 0.9 + float(i))
				c.draw_colored_polygon(PackedVector2Array([p + Vector2(-6, 4), p + Vector2(0, -16), p + Vector2(6, 4)]), Color(0.35, 0.7, 0.3))
		else:
			disco(c, z.pos, z.r * (0.6 + 0.4 * k2), Color(z.color, z.color.a * (1.0 - k2)))
	obj.dibujar(c)
	npc_mapa.dibujar(c)   # 0.20
	guia.dibujar(c)   # 1.0.4: halo y columna de luz
	libros_mapa.dibujar(c)   # 0.22
	# 0.8: aura de las élites con el color de su modificador
	for e in enemigos:
		if e.vivo and not e.mods.is_empty() and vis.has_point(e.position):
			var cm: Color = e.color_mod()
			c.draw_arc(e.position + Vector2(0, 6), e.radio + 14.0, 0, TAU, 28, Color(cm, 0.85), 4.0)
			c.draw_arc(e.position + Vector2(0, 6), e.radio + 22.0, 0, TAU, 28, Color(cm, 0.3 + 0.2 * sin(tiempo * 5.0)), 3.0)
	for tipo in 3:   # 1.0.11: por tipo y con textura, para que cada tipo sea una sola llamada de dibujo
		var tg: Texture2D = _tex_gema[tipo]
		for g in gemas:
			if int(g[2]) != tipo or not vis.has_point(g[0]):
				continue
			match tipo:
				0:
					var t := 5.0 + minf(float(g[1]), 30.0) * 0.25
					c.draw_texture_rect(tg, Rect2(g[0].x - t, g[0].y - t, t * 2.0, t * 2.0), false, Color(0.55, 0.85, 1.0) if g[1] < 5 else Color(0.85, 0.5, 1.0))
				1:
					c.draw_texture_rect(tg, Rect2(g[0].x - 6.0, g[0].y - 6.0, 12.0, 12.0), false)
				2:
					c.draw_texture_rect(tg, Rect2(g[0].x - 10.0, g[0].y - 10.0, 20.0, 20.0), false)
	var alta := str(Opciones.v.get("calidad", "alta")) == "alta"
	efx.dibujar_proyectiles(c)   # 0.10.2: proyectiles del original (estilo Original)
	for b in balas:
		var col: Color = b.color
		if efx.tiene_proyectil(b):
			# 1.0.1: varias partículas del original son casi invisibles (la bala básica es un punto de 6 px):
			# el cuerpo de la bala va siempre, sin la estela del Remaster (la pone la partícula)
			disco(c, b.pos, b.radio * 1.5, Color(col, 0.3))
			disco(c, b.pos, b.radio * 0.85, col)
			disco(c, b.pos, b.radio * 0.4, Color(1, 1, 1, 0.9))
			continue
		if alta:   # 1.0.11: la estela como dos discos detrás (antes una línea: rompía el lote)
			var atras: Vector2 = b.vel.normalized() * b.radio
			disco(c, b.pos - atras * 2.2, b.radio * 0.55, Color(col, 0.25))
			disco(c, b.pos - atras * 1.2, b.radio * 0.75, Color(col, 0.35))
			disco(c, b.pos, b.radio * 1.6, Color(col, 0.25))
		disco(c, b.pos, b.radio, col)
		if alta:
			disco(c, b.pos, b.radio * 0.45, Color(1, 1, 1, 0.85))
	for b in balas_enemigas:
		if b.bomba:
			c.draw_circle(b.pos, b.radio, b.color)
			c.draw_arc(b.pos, b.radio, 0, TAU, 14, Color(0.2, 0.15, 0.1), 2.0)
		else:
			disco(c, b.pos, b.radio * 1.6, Color(b.color, 0.3))
			disco(c, b.pos, b.radio, b.color)
			disco(c, b.pos, b.radio * 0.4, Color(1, 1, 0.9))
	efx.dibujar(c)   # 0.10.2: disparos e impactos del original (los aditivos van en su capa)
	for r in rayos:
		var pts := PackedVector2Array()
		var n := 7
		for i in n + 1:
			var p: Vector2 = r[0].lerp(r[1], float(i) / n)
			if i > 0 and i < n:
				p += Vector2(_rng.randf_range(-12, 12), _rng.randf_range(-12, 12))
			pts.append(p)
		c.draw_polyline(pts, r[3], 3.0)
		c.draw_polyline(pts, Color(1, 1, 1, 0.8), 1.2)
	# 0.3: las armas extra flotan junto al Gunmancer y apuntan a su objetivo
	# 1.0.8: aquí solo las de delante; las de atrás y las sombras van en una capa detrás del Gunmancer
	jugador.dibujar_armas_flotantes(c, true)
	# 0.4: estados visibles sobre los enemigos (fuego, veneno, frío, aceite, agua, miedo)
	if str(Opciones.v.get("calidad", "alta")) == "alta":
		for e in enemigos:
			if not e.vivo or e.quitado or not vis.has_point(e.position):
				continue
			if e.quema <= 0 and e.veneno <= 0 and e.frio <= 0.05 and e.congelado <= 0 and e.aceite <= 0 and e.mojado <= 0 and e.miedo <= 0:
				continue   # 1.0.11: sin estados, sin crear la lista
			var x := -12.0
			var y: float = e.position.y - e.radio * 2.6 - 10.0
			for par in [[e.quema > 0, Color(1, 0.5, 0.1)], [e.veneno > 0, Color(0.5, 0.9, 0.2)], [e.frio > 0.05 or e.congelado > 0, Color(0.6, 0.9, 1)], [e.aceite > 0, Color(0.35, 0.28, 0.15)], [e.mojado > 0, Color(0.3, 0.6, 1)], [e.miedo > 0, Color(0.7, 0.45, 1)]]:
				if par[0]:
					disco(c, Vector2(e.position.x + x, y), 4.0, par[1])
					x += 9.0
	var fuente := ThemeDB.fallback_font
	for n in numeros:
		var a: float = clampf(n[2] / 0.4, 0.0, 1.0)
		c.draw_string_outline(fuente, n[0], n[1], HORIZONTAL_ALIGNMENT_CENTER, -1, 22, 5, Color(0, 0, 0, a))
		c.draw_string(fuente, n[0], n[1], HORIZONTAL_ALIGNMENT_CENTER, -1, 22, Color(n[3], a))

# ---------------------------------------------------------------- 0.11: controles avanzados
## Botón de esquiva (táctil o mando): al pulsar, esquiva; si se mantiene, corre.
## Bala teletransportadora: el jugador aparece donde cae (como mucho una vez por segundo)
var _tele_t := -10.0
func teletransportar(pos: Vector2) -> void:
	if tiempo - _tele_t < float(Datos.b("jugador", "teleport_cada", 1.0)) or not jugador.vivo:
		return
	_tele_t = tiempo
	efx.lanzar("teleport", "Muzzle", 1, jugador.position, 0.0, 1.0)
	jugador.position = mapa.resolver(pos, jugador.radio * 0.8)
	jugador.invulnerable = maxf(jugador.invulnerable, 0.3)
	jugador._especial("tele_in", 0.5, false)   # 0.11.2: aparición del original
	efx.lanzar("teleport", "Muzzle", 1, jugador.position, 0.0, 1.0)
	Sonido.efecto("teletransporte", -4, 0.2)

## 0.13: guardar al salir de la app o al mandarla al fondo
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if is_inside_tree() and jugador and not terminada and tiempo > 5.0:
			Guardado.guardar_partida(self)

## 0.17: el Caos devoró el mundo: vuelves a la Torre con lo que llevabas (no cuenta como victoria)
func terminar_por_caos() -> void:
	if terminada:
		return
	fin_caos = true
	_terminar(false)

func guardar_y_salir() -> void:
	Guardado.guardar_partida(self)
	get_tree().change_scene_to_file("res://escenas/menu.tscn")

func boton_esquiva(pulsado: bool) -> void:
	if pulsado and not _esq_pulsado:
		jugador.esquivar(entrada_tactil if entrada_tactil != Vector2.ZERO else Input.get_vector("mover_izq", "mover_der", "mover_arr", "mover_aba"))
		_esq_t_pulsado = 0.0
	_esq_pulsado = pulsado
	if not pulsado:
		jugador.corriendo = false

func _controles(dt: float, _entrada: Vector2) -> void:
	# apuntado: segundo joystick táctil o stick derecho; cero = apuntan solas
	var ap := apuntado_tactil
	if ap == Vector2.ZERO:
		ap = Input.get_vector("apuntar_izq", "apuntar_der", "apuntar_arr", "apuntar_aba")
	jugador.apuntado = ap
	if Input.is_action_just_pressed("esquivar"):
		boton_esquiva(true)
	elif Input.is_action_just_released("esquivar"):
		boton_esquiva(false)
	if _esq_pulsado:
		_esq_t_pulsado += dt
		jugador.corriendo = _esq_t_pulsado > float(Datos.b("jugador", "carrera_tras", 0.25))
	if Input.is_action_just_pressed("cambiar_arma"):
		jugador.cambiar_arma()
	for i in 4:
		if Input.is_action_just_pressed("pocion_%d" % (i + 1)):
			jugador.usar_pocion(i)

# ---------------------------------------------------------------- fin
func _terminar(gano: bool) -> void:
	if terminada:
		return
	terminada = true
	victoria = gano
	Sonido.capas(0.0, 0.0)   # 0.23.2
	if gano:
		jugador.spr.poner("gunmancer", "victoria", true)
	Sonido.musica("victoria" if gano else "menu")
	Sonido.ambiente("")
	if not gano:
		Sonido.efecto("caida", -2)
	Guardado.borrar_partida()   # 0.13: la partida acabó, ya no hay nada que continuar
	escaneo.clear()
	if gano and not Datos.sin_guardar:   # 0.10.3: la victoria abre la región siguiente o la dificultad siguiente
		abierto = Progresion.ganar(Datos.region, Datos.dificultad)
	var lineas_sf: Array = sinfin.registrar() if sinfin and not Datos.sin_guardar else []   # 0.24: récord y ranking
	if gano and not Datos.sin_guardar:   # 1.0.12: crossover que se desbloquean al ganar (la Reaper: el Dios exiliado en ★★★★+)
		lineas_sf.append_array(load("res://scripts/core/cruce.gd").al_ganar(jefe_final_id))
	Datos.registrar_partida(tiempo, bajas, oro, gano)
	arcana = int(round((Datos.arcana_partida(tiempo, bajas, jefes_vencidos, gano) + ev_mapa.arcana) * Datos.dificultad_premio()))   # 0.9: eventos y dificultad
	mult_premio *= caos.premio()   # 0.17: el nivel de Caos da más premio
	arcana = int(round(arcana * mult_premio))   # 0.16: los desafíos multiplican la arcana y los recursos
	for k in recursos_partida:
		recursos_partida[k] = int(round(int(recursos_partida[k]) * mult_premio))
	if not Datos.sin_guardar:
		Datos.ganar_arcana(arcana)
	if gano and Armeria.extremo(self):   # 1.0.10: bono de esencia al ganar en lo difícil
		esencia_partida += 10 * maxi(1, int(Datos.dificultad) - 3)
	if esencia_partida > 0 and not Datos.sin_guardar:
		Armeria.ganar_esencia(esencia_partida)
	Torre.fin_partida(self)   # 0.14: recursos, lo conocido y estadísticas
	lineas_recompensas = Recompensas.fin_partida(self)   # 0.16: pruebas, contrato y misiones
	lineas_recompensas.append_array(lineas_sf)
	lineas_recompensas.append_array(Jefes.lineas(self))   # 0.19
	if esencia_partida > 0:
		lineas_recompensas.append("+%d Esencia del Caos" % esencia_partida)
	if not Datos.sin_guardar:
		logros_nuevos = Torre.revisar_logros()   # 0.15
	Guardado.respaldar("fin de partida")
	lineas_recompensas.append_array(Historia.revisar_misiones())   # 0.20
	# 0.20: el Dios exiliado vencido: final bueno (los cuatro Jinetes encantados y el Batel reparado) o malo
	if gano and str(jefe_final_id) == "dios":
		final_historia = "bueno" if Historia.listo_final_bueno() else "malo"
		Sonido.musica_final(final_historia)   # 1.0: One Horizon o Hard Pill
		lineas_recompensas.append("Final %s de la historia" % final_historia)
		var cid := "final_" + final_historia
		if Historia.mostrar_cinematica(cid):
			var ci: Dictionary = Historia.D().cinematicas[cid]
			Dialogo.abrir(hud, Historia.lineas_cinematica(cid), func():
				Historia.cinematica_vista(cid)
				_mostrar_fin(), {"titulo": str(ci.titulo), "fondo": str(ci.fondo)})
			return
	_mostrar_fin()

func _mostrar_fin() -> void:
	var f := Fin.new()
	f.partida = self
	hud.add_child(f)
	Mando.enfocar(f)

## 0.20: bala de Encanto contra un Jinete con poca vida: dice sus líneas y se une a Hilda (cuenta como vencido)
func encantar_jinete(e) -> void:
	e.invulnerable_t = 99.0
	var k := str(e.d.get("jefe_id", ""))
	var ls: Array = Historia.lineas_encanto(k)
	var lineas: Array = get_meta("lineas_jefes", [])
	lineas.append("%s se une a Hilda (encantada con la bala de Encanto)" % Historia.nombre(k))
	set_meta("lineas_jefes", lineas)
	Dialogo.abrir(hud, ls if not ls.is_empty() else [[k, "..."]], func():
		if is_instance_valid(e) and e.vivo:
			e.invulnerable_t = 0.0
			e._aguante = 1e12
			e.herir(e.vida_max * 10.0, Vector2.ZERO, "encanto", false))

func salir_al_menu() -> void:
	get_tree().change_scene_to_file("res://escenas/menu.tscn")
