extends RefCounted
## 0.24: Modo Sin Fin (data/sinfin.json, tools/sinfin_24.py).
## - Oleadas del Caos que no acaban: cada oleada saca grupos de los desafíos del Caos del original (chaos-entitytable,
##   5 escalones: ácaros, ojos, devoradores, emisarios y testigos), más grupos y más fuertes con cada oleada.
## - Un jefe cada 5 oleadas (rota entre los jefes de evento y los propios; más vida en cada vuelta).
## - Los enemigos normales de la región siguen saliendo. No hay jefe final ni reloj del Caos: acaba al morir.
## - Récord por región y ranking local (los 10 mejores) en el progreso.

var p: Node2D
var D: Dictionary = {}
var oleada := 0
var t := 0.0
var en_descanso := true
var jefes_sf := 0
var _rng := RandomNumberGenerator.new()

static func datos() -> Dictionary:
	if not Engine.has_meta("sinfin_datos"):
		var f := FileAccess.open("res://data/sinfin.json", FileAccess.READ)
		Engine.set_meta("sinfin_datos", JSON.parse_string(f.get_as_text()) if f else {})
	return Engine.get_meta("sinfin_datos")

func _init(partida: Node2D) -> void:
	p = partida
	D = datos()
	t = float(D.get("descanso_seg", 6))
	_rng.randomize()

func paso(dt: float) -> void:
	t -= dt
	if t > 0.0:
		return
	if en_descanso:
		empezar_oleada()
	else:
		acabar_oleada()

func empezar_oleada() -> void:
	en_descanso = false
	oleada += 1
	t = float(D.get("oleada_seg", 40))
	var jc := int(D.get("jefe_cada", 5))
	if oleada % jc == 0:
		_jefe()
	else:
		p.hud.aviso("Oleada %d" % oleada)
	var n := mini(int(D.get("grupos_base", 2)) + int(oleada * float(D.get("grupos_por_oleada", 0.5))), int(D.get("grupos_max", 12)))
	for i in n:
		sacar_grupo()
	Sonido.efecto("u_portal", -6, 0.5)

func acabar_oleada() -> void:
	en_descanso = true
	t = float(D.get("descanso_seg", 6))
	p.ev_mapa.arcana += int(D.get("arcana_oleada", 6))

## Escalón de los grupos (1..5): sube cada «escalon_cada» oleadas; a veces sale uno más bajo
func escalon() -> int:
	var e := 1 + (oleada - 1) / int(D.get("escalon_cada", 4))
	return clampi(e - (1 if _rng.randf() < 0.3 else 0), 1, 5)

func mult_vida() -> float:
	return float(D.get("vida_inicio", 0.45)) + float(D.get("vida_por_oleada", 0.08)) * (oleada - 1)

func sacar_grupo() -> void:
	if p.enemigos.size() >= int(Datos.b("mundo", "tope_enemigos", 220)):
		return
	var esc := escalon()
	var gs: Array = D.get("grupos", []).filter(func(g): return int(g.escalon) == esc)
	if gs.is_empty():
		return
	var g: Dictionary = gs[_rng.randi() % gs.size()]
	var base: Vector2 = p._punto_borde()
	for en in g.enemigos:
		for i in _rng.randi_range(int(en.n[0]), int(en.n[1])):
			var e = p.aparecer(str(en.id), base + Vector2(_rng.randf_range(-70, 70), _rng.randf_range(-70, 70)), {"mult_vida": float(en.vida) * mult_vida()})
			if e:
				e.dano *= float(D.get("dano_inicio", 0.7)) + float(D.get("dano_por_oleada", 0.03)) * (oleada - 1)
				if float(en.vida) < 1.0:
					e.spr.scale *= 0.7
					e.radio *= 0.7

func _jefe() -> void:
	var l: Array = D.get("jefes", [])
	if l.is_empty():
		return
	var k := str(l[jefes_sf % l.size()])
	var vuelta := jefes_sf / l.size()
	jefes_sf += 1
	var Jefes = load("res://scripts/juego/jefes.gd")
	var e = Jefes.aparecer_jefe(p, k, p._punto_borde(), {"mult_vida": 1.0 + float(D.get("jefe_vida_ciclo", 0.35)) * vuelta + 0.03 * oleada, "sinfin": true})
	if e:
		p.jefe_actual = e
		p.hud.jefe(e)
		Sonido.musica_jefe(Datos.region)
		p.hud.aviso("Oleada %d: ¡%s!" % [oleada, str(e.d.get("nombre", ""))])

func al_morir(e) -> void:
	if bool(e.d.get("sinfin", false)):
		p.ev_mapa.arcana += int(D.get("arcana_jefe", 25))

## Para el HUD: «Oleada N» y lo que queda de ella
func texto() -> String:
	return ("Descanso" if en_descanso else "Oleada %d" % oleada)

func fraccion() -> float:
	return clampf(t / float(D.get("descanso_seg", 6) if en_descanso else D.get("oleada_seg", 40)), 0.0, 1.0)

func foto() -> Dictionary:
	return {"oleada": oleada, "t": t, "descanso": en_descanso, "jefes": jefes_sf}

func cargar(d: Dictionary) -> void:
	oleada = int(d.get("oleada", 0))
	t = float(d.get("t", 6.0))
	en_descanso = bool(d.get("descanso", true))
	jefes_sf = int(d.get("jefes", 0))

# ---------------------------------------------------------------- récord y ranking local
static func ranking() -> Array:
	return Datos.progreso.get("sinfin_ranking", [])

static func record(region: String) -> int:
	return int(Datos.progreso.get("sinfin_record", {}).get(region, 0))

## Apunta la partida. Devuelve las líneas para la pantalla final.
func registrar() -> Array:
	var lineas: Array = []
	var r := {"region": Datos.region, "dificultad": Datos.dificultad, "oleada": oleada, "tiempo": int(p.tiempo), "bajas": p.bajas,
		"fecha": Time.get_date_string_from_system()}
	var rec: Dictionary = Datos.progreso.get("sinfin_record", {})
	var antes := int(rec.get(Datos.region, 0))
	if oleada > antes:
		rec[Datos.region] = oleada
		lineas.append("¡Nuevo récord de Sin Fin en esta región: oleada %d!" % oleada)
	else:
		lineas.append("Sin Fin: oleada %d (récord %d)" % [oleada, antes])
	Datos.progreso["sinfin_record"] = rec
	var rk: Array = ranking().duplicate()
	rk.append(r)
	rk.sort_custom(func(a, b): return int(a.oleada) > int(b.oleada) or (int(a.oleada) == int(b.oleada) and int(a.tiempo) > int(b.tiempo)))
	rk = rk.slice(0, int(D.get("ranking_max", 10)))
	var pos := rk.find(r)
	if pos >= 0:
		lineas.append("Puesto %d del ranking de Sin Fin" % (pos + 1))
	Datos.progreso["sinfin_ranking"] = rk
	return lineas

static func texto_ranking() -> String:
	var rk := ranking()
	if rk.is_empty():
		return "Aún no hay partidas de Sin Fin."
	var l: Array = []
	for i in rk.size():
		var r: Dictionary = rk[i]
		l.append("%d. Oleada %d · %s · %d:%02d · %d bajas · %s" % [i + 1, int(r.oleada), str(Datos.regiones.get(str(r.region), {}).get("nombre", r.region)),
			int(r.tiempo) / 60, int(r.tiempo) % 60, int(r.bajas), str(r.get("fecha", ""))])
	return "\n".join(l)
