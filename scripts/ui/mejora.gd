extends Control
## Subida de nivel: 3 opciones (bala nueva, mejorar bala, recámara, pistola o encantamiento) con iconos y textos originales.

signal elegido(op: Dictionary)
const Estilo := preload("res://scripts/ui/estilo.gd")   # 0.7: tarjetas con el marco del original

var opciones: Array = []
var titulo := "¡Subes de nivel! Elige una mejora"
var auto: Dictionary = {}       # 0.12: la que elegiría la mejora automática (se marca y se aplica sola)
var _hecho := false

func _ready() -> void:
	elegido.connect(func(_o): _hecho = true)   # 0.12: una sola elección aunque la automática y tú coincidáis
	theme = Estilo.tema()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.05, 0.72)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	var vp := get_viewport().get_visible_rect().size
	var vertical := vp.y > vp.x
	var cont: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	cont.add_theme_constant_override("separation", 16)
	cont.set_anchors_preset(Control.PRESET_CENTER)
	var ancho := minf(vp.x - 40, 1150.0)
	var alto := minf(vp.y - 120, 430.0) if not vertical else minf(vp.y - 160, 900.0)
	cont.offset_left = -ancho / 2; cont.offset_right = ancho / 2
	cont.offset_top = -alto / 2 + 30; cont.offset_bottom = alto / 2 + 30
	add_child(cont)
	var t := Estilo.titulo(titulo, 40)
	t.set_anchors_preset(Control.PRESET_CENTER_TOP)
	var mt := minf(500.0, vp.x / 2.0 - 12.0)   # 0.10: el título cabe en vertical
	t.offset_left = -mt; t.offset_right = mt; t.offset_top = maxf(10.0, vp.y / 2 - alto / 2 - 40)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(t)
	for op in opciones:
		var tj := _tarjeta(op)
		cont.add_child(tj)
		if not auto.is_empty() and op == auto:
			_marcar_auto(tj)
	if not auto.is_empty():
		get_tree().create_timer(float(Datos.b("auto", "espera_mejora", 0.9))).timeout.connect(func():
			if not _hecho and is_inside_tree():
				_hecho = true
				elegido.emit(auto))

## 0.12: la tarjeta elegida por la mejora automática brilla y lleva «AUTO»; si tocas otra antes, manda la tuya
func _marcar_auto(b: Control) -> void:
	var l := Label.new()
	l.text = "AUTO"
	l.add_theme_font_override("font", Estilo.fuente(true))
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.position = Vector2(12, -18)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	var tw := b.create_tween().set_loops(3)
	tw.tween_property(b, "modulate", Color(1.35, 1.2, 0.9), 0.15)
	tw.tween_property(b, "modulate", Color.WHITE, 0.15)

func _tarjeta(op: Dictionary) -> Control:
	var info := describir(op)
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var st := Estilo.marco("tooltip-background", 1.0, 16.0)
	st.modulate_color = Color(1, 1, 1, 0.97)
	b.add_theme_stylebox_override("normal", st)
	var st2 := st.duplicate()
	st2.modulate_color = Color(1.25, 1.1, 0.95)
	b.add_theme_stylebox_override("hover", st2)
	b.add_theme_stylebox_override("pressed", st2)
	b.add_theme_stylebox_override("focus", st2)   # 0.11: con mando se ve cuál está elegida
	b.pressed.connect(func():
		if _hecho:
			return
		_hecho = true
		Sonido.efecto("clic", -4)
		elegido.emit(op))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 14; v.offset_right = -14; v.offset_top = 12; v.offset_bottom = -12
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 8)
	b.add_child(v)
	var cab := Label.new()
	cab.text = info.tipo
	cab.add_theme_font_size_override("font_size", 18)
	cab.add_theme_color_override("font_color", info.color)
	cab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(cab)
	var fila := HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fila)
	if info.icono:
		var ic := TextureRect.new()
		ic.texture = info.icono
		ic.custom_minimum_size = Vector2(84, 84)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fila.add_child(ic)
	var nombre := Label.new()
	nombre.text = info.nombre
	nombre.add_theme_font_override("font", Estilo.fuente(true))
	nombre.add_theme_font_size_override("font_size", 26)
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nombre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nombre.custom_minimum_size = Vector2(150, 0)
	nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(nombre)
	var d := Label.new()
	d.text = info.desc
	d.add_theme_font_size_override("font_size", 18)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_color_override("font_color", Color(0.88, 0.85, 0.8))
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(d)
	return b

static func _jugador():
	var ml = Engine.get_main_loop()
	if ml and ml.current_scene and "jugador" in ml.current_scene:
		return ml.current_scene.jugador
	for n in ml.root.get_children():
		if "jugador" in n:
			return n.jugador
	return null

const NOMBRE_RANURA := {"sombrero": "Sombrero", "tunica": "Túnica", "guantes": "Guantes", "botas": "Botas", "amuleto": "Amuleto", "mochila": "Mochila"}

static func _campo(d: Dictionary, ruta: String) -> float:
	var x: Variant = d
	for k in ruta.split("."):
		if not x is Dictionary or not x.has(k):
			return 0.0
		x = x[k]
	return float(x)

static func _num(x: float) -> String:
	return str(int(x)) if absf(x - roundf(x)) < 0.05 else "%.1f" % x

static func ficha_arma(a: Dictionary) -> String:
	var t := "Tambor %d · entre tiros %.2f s · recarga %.2f s · alcance %.1f" % [int(a.get("tambor", 12)), float(a.get("entre_tiros", 0.5)), float(a.get("recarga", 1.2)), float(a.get("alcance", 11))]
	if int(a.get("balas_por_tiro", 1)) > 1:
		t += " · %d balas por tiro" % int(a.balas_por_tiro)
	if float(a.get("mult_efecto", 1.0)) != 1.0:
		t += " · efecto x%.2f" % float(a.mult_efecto)
	if bool(a.get("mortero", false)):
		t += " · cae y explota"
	return t

static func describir(op: Dictionary) -> Dictionary:
	var r := {"tipo": "", "nombre": "", "desc": "", "icono": null, "color": Color(0.9, 0.75, 0.5)}
	match str(op.tipo):
		"bala":
			var b: Dictionary = Datos.balas.get(op.id, {})
			r.tipo = "Bala nueva para el tambor"
			r.nombre = str(b.get("nombre", op.id))
			r.desc = str(b.get("desc", ""))
			r.icono = Datos.icono_bala(op.id)
			r.color = Datos.color_familia(str(b.get("familia", "")))
		"subir":
			var b2: Dictionary = Datos.balas.get(op.nuevo, {})
			r.tipo = "Mejorar bala (nivel %d)" % int(b2.get("nivel", 2))
			r.nombre = str(b2.get("nombre", op.nuevo))
			var antes := float(Datos.balas.get(op.id, {}).get("dano", 0))
			var ahora := float(b2.get("dano", 0))
			r.desc = str(b2.get("desc", ""))
			if ahora > antes:
				r.desc += "\nDaño %d → %d" % [int(antes), int(ahora)]
			r.icono = Datos.icono_bala(op.nuevo)
			r.color = Datos.color_familia(str(b2.get("familia", "")))
		"investigar":
			# 0.5: el «+» siguiente de una bala que llevas (proyectil del original de ese nivel)
			var mas := int(op.mas)
			var b0: Dictionary = Datos.bala_nivel(str(op.id), mas - 1)
			var b3: Dictionary = Datos.bala_nivel(str(op.id), mas)
			r.tipo = "Investigación (+%d)" % mas
			r.nombre = "%s +%d" % [str(Datos.balas.get(op.id, {}).get("nombre", op.id)), mas]
			r.desc = "La bala pasa a su versión mejorada del original durante esta partida."
			for c in [["Daño", "dano", ""], ["Rayo", "efectos.arco.dano", ""], ["Encanto", "efectos.encanto.potencia", ""], ["Charco", "efectos.charco_veneno.potencia", ""],
					["Rotura", "efectos.congelar.rotura", ""], ["Calma", "efectos.calma.cantidad", ""], ["Curación", "efectos.curar.cantidad", ""]]:
				var x0 := _campo(b0, str(c[1]))
				var x1 := _campo(b3, str(c[1]))
				if x1 != x0:
					r.desc += "\n%s %s → %s" % [c[0], _num(x0), _num(x1)]
			r.icono = Datos.icono_bala(str(op.id))
			r.color = Color(0.75, 0.55, 1.0)
		"recamara":
			var jug = _jugador()
			var a0 = jug.armas[int(op.get("indice", 0))] if jug else null
			r.tipo = "Tambor"
			r.nombre = "Recámara extra" + (" (%s)" % a0.nombre() if a0 else "")
			r.desc = "Una recámara más para cargar otra bala con sus pólvoras. Cada pulso dispara las balas de todas las recámaras."
			r.icono = a0.icono() if a0 else null
			r.color = Color(1.0, 0.85, 0.45)
		"arma":
			var jug2 = _jugador()
			var fam := "pistol"
			if jug2:
				fam = jug2.armas[int(op.get("indice", 0))].familia
			var niveles: Array = Datos.familias_armas.get(fam, {}).get("niveles", [])
			var aid: String = str(niveles[int(op.nivel) - 1]) if niveles.size() >= int(op.nivel) else Datos.id_pistola(int(op.nivel))
			var a: Dictionary = Datos.armas.get(aid, {})
			r.tipo = "Arma mejor (nivel %d)" % int(op.nivel)
			r.nombre = str(a.get("nombre", "Arma"))
			r.desc = "%s\n%s" % [str(a.get("desc", "")), ficha_arma(a)]
			r.icono = Datos.textura("res://assets/iconos/armas/%s.png" % aid)
			r.color = Color(0.95, 0.7, 0.35)
		"arma_nueva":
			var niv: Array = Datos.familias_armas.get(op.familia, {}).get("niveles", [])
			var a2: Dictionary = Datos.armas.get(str(niv[0]) if niv.size() > 0 else "", {})
			r.tipo = "Arma nueva" + (" (especial)" if bool(Datos.familias_armas.get(op.familia, {}).get("especial", false)) else "")
			r.nombre = str(a2.get("nombre", op.familia))
			r.desc = "%s\n%s" % [str(a2.get("desc", "")), ficha_arma(a2)]
			r.icono = Datos.textura("res://assets/iconos/armas/%s.png" % (str(niv[0]) if niv.size() > 0 else ""))
			r.color = Color(1.0, 0.6, 0.3)
		"polvora", "subir_polvora":
			var pid: String = str(op.id if op.tipo == "polvora" else op.nuevo)
			var pd: Dictionary = Datos.polvoras.get(pid, {})
			r.tipo = "Pólvora nueva" if op.tipo == "polvora" else "Mejorar pólvora (nivel %d)" % int(pd.get("nivel", 2))
			r.nombre = str(pd.get("nombre", pid))
			r.desc = str(pd.get("desc", ""))
			if float(pd.get("cadencia", 0.0)) > 0:
				r.desc += "\nCadencia de esa recámara -%d %%" % int(float(pd.cadencia) * 100 / (1.0 + float(pd.cadencia)))
			r.icono = Datos.icono_polvora(pid)
			r.color = Color(0.9, 0.85, 0.6)
		"pasiva":
			var p: Dictionary = Datos.mejoras.get("pasivas", {}).get(op.id, {})
			r.tipo = "Encantamiento (nivel %d)" % (int(op.get("actual", 0)) + 1)
			r.nombre = str(p.get("nombre", op.id))
			var pn := float(p.get("por_nivel", 0))
			match str(op.id):
				"regen": r.desc = "+%d de salud por segundo." % int(pn)
				"vida": r.desc = "+%d%% de salud máxima." % int(pn * 100)
				_: r.desc = "+%d%%." % int(pn * 100)
			r.icono = Datos.textura("res://assets/iconos/pasivas/%s.png" % op.id)
			r.color = Color(0.6, 0.85, 1.0)
		"bono_armero":   # 1.0.9: pasivas de partida del Armero
			var bd: Dictionary = load("res://scripts/juego/objetos.gd").BONOS_ARMERO.get(op.id, {})
			r.tipo = "Pasiva del Armero (%d/%d)" % [int(op.get("actual", 0)) + 1, int(bd.get("tope", 5))]
			r.nombre = str(bd.get("nombre", op.id))
			r.desc = str(bd.get("desc", ""))
			r.icono = Datos.textura("res://assets/iconos/pasivas/%s.png" % str(bd.get("icono", "vida")))
			r.color = Color(0.6, 0.85, 1.0)
		"encantamiento":
			# 0.6: encantamiento del original en su ranura de equipo
			var e: Dictionary = Datos.objetos.encantamientos.get(op.id, {})
			var jug3 = _jugador()
			var ranura: String = jug3.ranura_para(str(op.id)) if jug3 else ""
			r.tipo = "Encantamiento · " + NOMBRE_RANURA.get(ranura, ranura)
			r.nombre = str(e.get("nombre", op.id))
			r.desc = Datos.texto_encantamiento(str(op.id))
			if jug3 and jug3.equipo.has(ranura):
				r.desc += "\nReemplaza: %s" % str(Datos.objetos.encantamientos.get(jug3.equipo[ranura], {}).get("nombre", ""))
			r.icono = Datos.icono_objeto("encantamiento", str(op.id))
			r.color = Color(0.55, 0.9, 0.75)
		"pocion":
			var po: Dictionary = Datos.objetos.pociones.get(op.id, {})
			r.tipo = "Poción"
			r.nombre = str(po.get("nombre", op.id))
			r.desc = Datos.texto_pocion(str(op.id))
			r.icono = Datos.icono_objeto("pocion", str(op.id))
			r.color = Color(1.0, 0.5, 0.45)
		"bala_suelta":
			r = describir({"tipo": "bala", "id": op.id})
			r.tipo = "Bala de la mochila"
		"polvora_suelta":
			r = describir({"tipo": "polvora", "id": op.id})
			r.tipo = "Pólvora de la mochila"
		"curar":
			r.tipo = "Todo al máximo"
			r.nombre = "Poción de salud"
			r.desc = "Recuperas el 30% de la salud y 25 de oro."
			r.color = Color(1.0, 0.45, 0.45)
	return r
