extends RefCounted
## 0.9: eventos del mapa original (las estructuras "region-*" del cliente):
##  recompensa  cartel de recompensas: al acercarte aparece el objetivo (élite con 2 modificadores); al vencerlo, cofre y arcana
##  fragmento   campamento de pistoleros del culto: al vaciarlo te llevas un fragmento de mundo (cofre y arcana)
##  falla       falla del Caos: al acercarte se abre y salen enemigos del Caos mientras dura; si la aguantas, arcana
##  altar       altar de mapa: el minimapa enseña los eventos de alrededor
##  emboscada   te rodean enemigos de la región; al vencerlos aparece un cofre
## y objetos: depósitos de recursos (oro al recogerlos), cofres del mapa.

var p: Node2D
var mapa
var fragmentos := 0
var recompensas := 0
var fallas := 0
const Torre := preload("res://scripts/core/torre.gd")   # 0.14
const Recompensas := preload("res://scripts/core/recompensas.gd")   # 0.16
var arcana := 0
var _rng := RandomNumberGenerator.new()

func _init(partida: Node2D) -> void:
	p = partida
	mapa = partida.mapa
	_rng.randomize()

func cfg(k: String, def: Variant) -> Variant:
	return Datos.balance.get("mapa", {}).get(k, def)

func paso(dt: float) -> void:
	var jp: Vector2 = p.jugador.position
	for ev in mapa.eventos.duplicate():
		if ev.estado == "hecho":
			continue
		var d: float = jp.distance_to(ev.pos)
		match str(ev.tipo):
			"objeto_recurso":
				if d < 56:
					ev.t = float(ev.t) + dt
					if ev.t >= float(cfg("recoger_seg", 0.7)):
						_recoger(ev)
				else:
					ev.t = 0.0
			"objeto_cofre":
				if d < 50:
					mapa.gastar(ev)
					p.obj.poner_cofre(ev.pos + Vector2(0, 8), "hierro" if "wealthy" in str(ev.nombre) or "gunSlinger" in str(ev.nombre) else "madera")
			"objeto_altar":
				if d < 70:
					mapa.marcar_hecho(ev)
					if ev.has("spr") and is_instance_valid(ev.spr):   # 0.23.1: se activa (Spine del original) y queda usado
						ev.spr.poner("altar_mapa", "activar", true)
						ev.spr.terminada.connect(func(_a): if is_instance_valid(ev.spr): ev.spr.poner("altar_mapa", "usado"), CONNECT_ONE_SHOT)
					revelar()
			"recompensa", "fragmento", "emboscada", "esqueletos":
				_combate(ev, d, dt)
			"falla":
				_falla(ev, d, dt)
			"altar":
				if ev.estado == "espera":
					ev.estado = "listo"   # el altar real es su objeto (objeto_altar)

func _recoger(ev: Dictionary) -> void:
	mapa.gastar(ev)
	var m: float = p.minuto()
	var oro := int(round((float(cfg("recurso_oro", 6)) + m * float(cfg("recurso_oro_min", 0.6))) * Datos.dificultad_premio()))
	p.oro += oro
	p.numero(ev.pos + Vector2(0, -30), oro, "oro")
	p._soltar(ev.pos + Vector2(10, 4), 2 + int(m * 0.3), 0)
	Torre.botin_objeto(p, str(ev.get("nombre", "")), ev.pos)   # 0.14: recursos para la Torre
	Sonido.efecto("curar", -10)

## Recompensas, campamentos y emboscadas: aparecen enemigos; al vencerlos todos, premio
func _combate(ev: Dictionary, d: float, _dt: float) -> void:
	var tipo := str(ev.tipo)
	if ev.estado == "espera":
		if p.minuto() < float(cfg("desde_min", {}).get(tipo, 0.0)):
			return   # los eventos fuertes llegan con la partida avanzada
		var dist := float(cfg("activar_" + tipo, {"recompensa": 300.0, "fragmento": 330.0, "emboscada": 90.0, "esqueletos": float(Datos.mapas.get("esqueletos", {}).get("radio", 220))}.get(tipo, 300.0)))
		if d > dist:
			return
		ev.estado = "activo"
		ev.vivos = []
		if tipo == "emboscada":
			_emboscada(ev)
		else:
			var hay := false
			for s in ev.spawns:
				if str(s[0]) == "@enemigo":
					hay = true
			if not hay:
				# estructuras del original sin enemigo propio: objetivo de las oleadas de ahora / pistoleros del culto de la región
				var culto: String = {"imperium": "hierro", "fell": "plomo", "wastes": "cobalto", "barrenSea": "acero"}.get(Datos.region, "hierro")
				if tipo == "recompensa":
					ev.spawns.append(["@enemigo", ev.pos, _tipo_oleada(), false])
				else:
					for i in 3:
						ev.spawns.append(["@enemigo", ev.pos + Vector2(50, 0).rotated(TAU * i / 3.0), "pistolero_%s_*" % culto, false])
			for s in ev.spawns:
				if str(s[0]) != "@enemigo":
					continue
				var id := _id(str(s[2]))
				if id == "":
					continue
				var extra := {}
				if tipo == "recompensa":
					extra = {"elite": true, "mult_vida": float(cfg("recompensa_vida_jefe", 0.3)) if bool(s[3]) or _es_jefe(id) else float(cfg("recompensa_vida", 3.5))}
				else:
					extra = {"mult_vida": float(cfg("guardia_vida", 1.6))}
				var e = p.aparecer(id, s[1], extra)
				if e == null:
					continue
				if tipo == "recompensa":
					e.hacer_elite(p._mod_al_azar())
					e.hacer_elite(p._mod_al_azar())
				e.evento = ev
				ev.vivos.append(e)
			if ev.vivos.is_empty():
				mapa.marcar_hecho(ev)
				return
			if tipo == "esqueletos":   # 0.23.1
				p.hud.aviso(str(Datos.mapas.get("esqueletos", {}).get("aviso", "¡Los huesos se levantan!")))
				var nh = ev.get("nodo")
				if nh != null and is_instance_valid(nh):
					nh.queue_free()
			elif tipo == "recompensa":
				p.hud.aviso("¡Recompensa! %s" % str(ev.vivos[0].d.get("nombre", "")))
				Sonido.evento("e_recompensa")
			else:
				p.hud.aviso("Campamento del culto: ¡derrótalos por el fragmento de mundo!")
				_musica_golpe(true)   # 0.10: la música del golpe al fragmento del original
		Sonido.efecto("grito_saqueador", -6)
	elif ev.estado == "activo":
		ev.vivos = ev.vivos.filter(func(e): return is_instance_valid(e) and e.vivo and not e.quitado and is_same(e.evento, ev))
		if ev.vivos.is_empty():
			_premio(ev)

func _emboscada(ev: Dictionary) -> void:
	var n := int(cfg("emboscada_n", 10)) + int(p.minuto() * float(cfg("emboscada_por_min", 0.35)))
	var tipos: Array = []
	for o in Datos.oleadas:
		if p.minuto() >= float(o.desde) and p.minuto() <= float(o.hasta) + 2:
			for t in o.tipos:
				tipos.append(t)
	if tipos.is_empty():
		tipos = Datos.oleadas[0].tipos.keys()
	# 0.23.1: emboscadas del original con su texto (mecaguardianes, phibbs, vulfs, cangrejos y el barco pirata)
	var eo: Dictionary = Datos.mapas.get("emboscadas_originales", {})
	var aviso := "¡Emboscada!"
	if _rng.randf() < float(eo.get("prob", 0.0)):
		var tema: Dictionary = eo.get(Datos.region, {})
		if eo.has("barco") and _rng.randf() < float(eo.barco.get("prob", 0.25)):
			tema = eo.barco
		var vale: Array = tema.get("tipos", []).filter(func(t): return Datos.enemigos.has(str(t)))
		if not vale.is_empty():
			tipos = vale
			aviso = str(tema.get("texto", aviso))
	for i in n:
		var pos: Vector2 = p.jugador.position + Vector2(260 + _rng.randf() * 60, 0).rotated(TAU * i / n)
		var e = p.aparecer(str(tipos[_rng.randi() % tipos.size()]), mapa.resolver(pos, 18))
		if e:
			e.evento = ev
			ev.vivos.append(e)
	p.hud.aviso(aviso)
	Sonido.evento("e_emboscada")

func _tipo_oleada() -> String:
	var tipos: Array = []
	for o in Datos.oleadas:
		if p.minuto() >= float(o.desde) - 1 and p.minuto() <= float(o.hasta) + 2:
			for t in o.tipos:
				tipos.append(t)
	if tipos.is_empty():
		tipos = Datos.oleadas[0].tipos.keys()
	return str(tipos[_rng.randi() % tipos.size()])

func _musica_golpe(si: bool) -> void:
	if p.jefe_actual != null:
		return
	if si:
		Sonido.musica(str(Sonido.tabla.get("musica_golpe", "")))
	else:
		Sonido.musica_region(Datos.region)

func _premio(ev: Dictionary) -> void:
	mapa.marcar_hecho(ev)
	var tipo := str(ev.tipo)
	if tipo == "fragmento":
		_musica_golpe(false)
	var pos: Vector2 = ev.pos
	match tipo:
		"recompensa":
			recompensas += 1
			arcana += int(cfg("arcana_recompensa", 6))
			p.obj.poner_cofre(p.jugador.position + Vector2(40, 0), "hierro")
			_oro(pos, int(cfg("oro_recompensa", 40)))
			p.hud.aviso("Recompensa cobrada")
			Recompensas.al_cobrar_recompensa(p, pos)   # 0.16: prueba de caza
			p.caos.sumar(float(p.caos.D.get("gana", {}).get("recompensa", 45)), pos)   # 0.17
		"fragmento":
			fragmentos += 1
			arcana += int(cfg("arcana_fragmento", 10))
			Torre.botin_evento(p, ev.pos)
			p.caos.subir_nivel()   # 0.17: cada fragmento sube el nivel de Caos
			p.caos.sumar(float(p.caos.D.get("gana", {}).get("fragmento", 30)), ev.pos)
			p.obj.poner_cofre(pos, "hierro")
			_oro(pos, int(cfg("oro_fragmento", 30)))
			p.hud.aviso("¡Fragmento de mundo! (%d)" % fragmentos)
			Sonido.efecto("u_fragmento", -4)   # 0.23.2
		"emboscada":
			p.obj.poner_cofre(p.jugador.position + Vector2(40, 0), "madera")
			p.hud.aviso("Emboscada superada")
		"esqueletos":   # 0.23.1
			p.obj.poner_cofre(pos, "madera")
			_oro(pos, 20)
			p.hud.aviso("Los huesos vuelven a descansar")
	Sonido.efecto("nivel", -4)

func _oro(pos: Vector2, base: int) -> void:
	var cant := int(round((base + p.minuto() * 2.0) * Datos.dificultad_premio()))
	for i in 5:
		p._soltar(pos + Vector2(30, 0).rotated(TAU * i / 5.0), maxi(1, cant / 5), 1)

## Falla del Caos: se abre al acercarte; mientras dura salen enemigos del Caos a su alrededor
func _falla(ev: Dictionary, d: float, dt: float) -> void:
	if ev.estado == "espera":
		if not ev.has("nodo"):
			ev.nodo = _dibujo_falla(ev.pos)
		if d < float(cfg("activar_falla", 260.0)) and p.minuto() >= float(cfg("desde_min", {}).get("falla", 0.0)):
			ev.estado = "activo"
			ev.t = float(cfg("falla_seg", 25.0))
			ev.cada = 0.0
			ev.vivos = []
			p.hud.aviso("¡Se abre una falla del Caos!")
			Sonido.efecto("caida", -4)
			Sonido.evento("e_falla_abre", -2)
			Sonido.ambiente(str(Sonido.tabla.get("ambiente_caos", "")))
	elif ev.estado == "activo":
		ev.t = float(ev.t) - dt
		ev.cada = float(ev.cada) - dt
		if ev.cada <= 0 and float(ev.t) > 0:
			ev.cada = float(cfg("falla_cada", 1.1))
			var caos: Array = cfg("falla_tipos", ["acaro", "acaro", "ojo_caos", "devorador", "emisario", "testigo"])
			var id := str(caos[_rng.randi() % caos.size()])
			if p.minuto() < 8 and id in ["devorador", "emisario", "testigo"]:
				id = "acaro"
			var e = p.aparecer(id, mapa.resolver(ev.pos + Vector2(_rng.randf_range(40, 120), 0).rotated(_rng.randf() * TAU), 16), {"mult_vida": float(cfg("falla_vida", 0.6))})
			if e:
				e.evento = ev
		if float(ev.t) <= 0:
			mapa.marcar_hecho(ev)
			fallas += 1
			arcana += int(cfg("arcana_falla", 8))
			Torre.botin_evento(p, ev.pos)
			p.caos.sumar(float(p.caos.D.get("gana", {}).get("falla", 90)), ev.pos)   # 0.17: la grieta latente implosiona y frena el Caos
			_oro(ev.pos, 25)
			for i in 6:
				p._soltar(ev.pos + Vector2(36, 0).rotated(TAU * i / 6.0), 4 + int(p.minuto()), 0)
			p.hud.aviso("Falla del Caos cerrada")
			Sonido.evento("e_falla_cierra", -2)
			Sonido.ambiente_region(Datos.region)
			if ev.has("nodo") and is_instance_valid(ev.nodo):
				var tw: Tween = ev.nodo.create_tween()
				tw.tween_property(ev.nodo, "scale", Vector2.ZERO, 0.6)
				tw.tween_callback(ev.nodo.queue_free)

func _dibujo_falla(pos: Vector2) -> Node2D:
	var o: Dictionary = Datos.mapas.objetos.get("chaosRift-eventRift-01-Eye", {})
	var s := Sprite2D.new()
	if not o.is_empty():
		var sp: Dictionary = o.sprites[0]
		s.texture = Datos.textura(str(sp.png))
		s.centered = false
		s.offset = -Vector2(float(sp.ancla[0]), float(sp.ancla[1]))
		s.scale = Vector2.ONE * 32.0 / float(Datos.mapas.get("ppu_props", 48))
	s.position = pos
	p.entidades.add_child(s)
	var tw := s.create_tween().set_loops()
	tw.tween_property(s, "modulate", Color(1.3, 0.8, 1.3), 0.8)
	tw.tween_property(s, "modulate", Color.WHITE, 0.8)
	return s

## Altar de mapa: marca en el minimapa los eventos de los trozos de alrededor
func revelar() -> void:
	mapa.revelado = true
	var t = mapa.tile_de(p.jugador.position)
	var c := Vector2i(floori(float(t.x) / mapa.CHUNK), floori(float(t.y) / mapa.CHUNK))
	var r := int(cfg("altar_trozos", 6))
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var k := c + Vector2i(dx, dy)
			var pl: Dictionary = mapa.plan(k)
			if pl.is_empty() or str(pl.tipo) == "decor":
				continue
			var clave := "ev%d_%d" % [k.x, k.y]
			if not mapa.vistos.has(clave):
				mapa.vistos[clave] = {"tipo": str(pl.tipo), "clave": clave, "estado": "espera",
					"pos": mapa.centro(Vector2i(int(pl.ox) + int(pl.w) / 2, int(pl.oy) + int(pl.h) / 2))}
	p.hud.aviso("Altar de mapa: los eventos cercanos salen en el minimapa")
	Sonido.efecto("u_mapa", -4)   # 0.23.2

func _id(s: String) -> String:
	if s.ends_with("*"):
		var base := s.trim_suffix("*")
		var c: Array = Datos.enemigos.keys().filter(func(k): return str(k).begins_with(base))
		return str(c[_rng.randi() % c.size()]) if c.size() > 0 else ""
	return s if Datos.enemigos.has(s) else ""

func _es_jefe(id: String) -> bool:
	for j in Datos.jefes:
		if str(j.get("base", "")) == id:
			return true
	return false
