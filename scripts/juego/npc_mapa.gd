extends RefCounted
## 0.20: un NPC del original en el mapa por partida (el Bardo, Darnaby, la Abuela, el Tabernero, Faunaby,
## Marnaby, Barnaby, el Viejo bárbaro o, rara vez, el mago en ámbar). Aparece entre los minutos 2 y 7 a cierta
## distancia, con su flecha en el borde de la pantalla; al acercarte habla en viñeta de cómic (pausa la partida),
## da un poco de arcana y, si «se muda», pasa a vivir en la Torre.

const H := preload("res://scripts/core/historia.gd")
const Dialogo := preload("res://scripts/ui/dialogo.gd")

var p: Node2D
var id := ""
var pos := Vector2.INF
var t_aparece := 0.0
var hablado := false
var _tex: Texture2D

func _init(partida: Node2D) -> void:
	p = partida
	if not bool(Opciones.v.get("npc_mapa", true)):
		return
	id = H.npc_de_region(Datos.region)
	var en: Dictionary = H.D().get("encuentro", {})
	t_aparece = randf_range(float(en.get("desde_seg", 120)), float(en.get("hasta_seg", 420)))

func activo() -> bool:
	return id != "" and pos != Vector2.INF and not hablado

func paso(_dt: float) -> void:
	if id == "" or hablado:
		return
	if pos == Vector2.INF:
		if p.tiempo >= t_aparece and p.sala.is_empty():
			var en: Dictionary = H.D().get("encuentro", {})
			pos = p.mapa.resolver(p.jugador.position + Vector2(float(en.get("dist", 520)), 0).rotated(randf() * TAU), 40.0)
			_tex = load(str(H.npc(id).get("retrato", ""))) if ResourceLoader.exists(str(H.npc(id).get("retrato", ""))) else null
			p.hud.aviso("Alguien te espera: %s" % H.nombre(id).split(",")[0])
		return
	if p.jugador.position.distance_to(pos) < float(H.D().get("encuentro", {}).get("radio", 70)) + 30.0 and not p.en_pausa:
		hablar()

func hablar() -> void:
	hablado = true
	Sonido.efecto("u_npc", -6)   # 0.23.2
	var g := ""
	var cv: Dictionary = H.conversar(id)   # 0.20.1: con sus encargos
	var ls: Array = cv.lineas
	if ls.is_empty():
		ls = [[id, "..."]]
	if str(cv.aviso) != "":
		var lj: Array = p.get_meta("lineas_jefes", [])
		lj.append(str(cv.aviso))
		p.set_meta("lineas_jefes", lj)
	Dialogo.abrir(p.hud, ls, func():
		var arc := int(H.D().get("encuentro", {}).get("arcana", 25))
		p.ev_mapa.arcana += arc
		var txt := "%s: +%d arcana" % [H.nombre(id).split(",")[0], arc]
		var muda := H.al_hablar_mapa(id, g)
		if id == "mago_ambar":   # 0.23: Osiris te enseña su arma, la Acusación
			var T = load("res://scripts/core/torre.gd")
			if not "jefe_osiris" in T.conocidas("armas"):
				T.conocer("armas", "jefe_osiris")
				muda += (" · " if muda != "" else "") + "aprendes a cargar la Acusación"
		if muda != "":
			txt += " · " + muda
		p.hud.aviso(txt)
		var lineas: Array = p.get_meta("lineas_jefes", [])
		lineas.append(txt)
		p.set_meta("lineas_jefes", lineas))

func dibujar(c: Node2D) -> void:
	if not activo():
		return
	var bote := absf(sin(p.tiempo * 2.5)) * 6.0
	c.draw_circle(pos + Vector2(0, 8), 34, Color(0, 0, 0, 0.3))
	c.draw_arc(pos + Vector2(0, 8), 70, 0, TAU, 40, Color(0.6, 0.9, 1.0, 0.6 + 0.2 * sin(p.tiempo * 4.0)), 3.0)
	if _tex:
		var tam := Vector2(_tex.get_width(), _tex.get_height()) * (120.0 / maxf(_tex.get_width(), _tex.get_height()))
		c.draw_texture_rect(_tex, Rect2(pos - Vector2(tam.x / 2, tam.y - 10), tam), false)
	# bocadillo con «!»
	var b := pos + Vector2(0, -150 - bote)
	c.draw_circle(b, 22, Color(0.99, 0.97, 0.92))
	c.draw_arc(b, 22, 0, TAU, 24, Color.BLACK, 4.0)
	c.draw_string(ThemeDB.fallback_font, b + Vector2(-5, 10), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.1, 0.05, 0.05))

func senal() -> Array:
	return [[pos, "map-icon-npc-" + id]] if activo() else []
