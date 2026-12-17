extends Control
## 0.3: editor de tambor. Toca una bala o una pólvora y luego otra recámara (o la mochila) para moverla o cambiarla.
## Auto-cargar llena las recámaras vacías con lo que haya en la mochila.

signal cerrado

var jugador
var _sel: Dictionary = {}
var _lista: VBoxContainer
var _info: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var f := ColorRect.new()
	f.color = Color(0.03, 0.02, 0.02, 0.85)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	var vp := get_viewport().get_visible_rect().size
	var panel := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.13, 0.1, 0.08, 0.98)
	st.border_color = Color(0.7, 0.55, 0.35)
	st.set_border_width_all(3)
	st.set_corner_radius_all(14)
	st.content_margin_left = 18; st.content_margin_right = 18; st.content_margin_top = 12; st.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", st)
	var ancho := minf(vp.x - 20, 1180.0)
	var alto := vp.y - 30
	panel.position = Vector2((vp.x - ancho) / 2, 15)
	panel.size = Vector2(ancho, alto)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var cab := HBoxContainer.new()
	v.add_child(cab)
	var t := _texto("Tambor y mochila", 28)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(t)
	cab.add_child(_boton("Auto-cargar", func():
		jugador.auto_cargar()
		_sel = {}
		_refrescar()))
	cab.add_child(_boton("Listo", _cerrar))
	_info = _texto("Toca una bala o una pólvora y después otra recámara o la mochila.", 17)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(0, 48)
	_info.add_theme_color_override("font_color", Color(1, 0.88, 0.6))
	v.add_child(_info)
	var sc := ScrollContainer.new()
	preload("res://scripts/ui/arrastre.gd").activar(sc)   # 0.10: arrastrar la lista aunque el dedo empiece en un botón
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	v.add_child(sc)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 10)
	sc.add_child(_lista)
	_refrescar()

func _texto(s: String, tam: int) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", tam)
	return l

func _boton(s: String, fn: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(150, 56)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(func():
		Sonido.efecto("clic", -6)
		fn.call())
	return b

func _casilla(tx: Texture2D, tam: float, seleccionada: bool, fn: Callable, vacia: bool = false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(tam, tam)
	b.icon = tx
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.04, 0.03, 0.9) if not vacia else Color(0.05, 0.04, 0.03, 0.4)
	st.border_color = Color(1, 0.85, 0.3) if seleccionada else Color(0.6, 0.48, 0.32)
	st.set_border_width_all(4 if seleccionada else 2)
	st.set_corner_radius_all(10)
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, st)
	b.pressed.connect(fn)
	return b

func _refrescar() -> void:
	for c in _lista.get_children():
		c.queue_free()
	for i in jugador.armas.size():
		var a = jugador.armas[i]
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 8)
		_lista.add_child(fila)
		var cab := VBoxContainer.new()
		cab.custom_minimum_size = Vector2(150, 0)
		fila.add_child(cab)
		var ic := TextureRect.new()
		ic.texture = a.icono()
		ic.custom_minimum_size = Vector2(64, 64)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cab.add_child(ic)
		var nm := _texto("%s (%d)" % [a.nombre(), a.nivel], 15)
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.custom_minimum_size = Vector2(150, 0)
		cab.add_child(nm)
		for k in a.recamaras.size():
			var cam: Dictionary = a.recamaras[k]
			var col := VBoxContainer.new()
			fila.add_child(col)
			var vacia: bool = str(cam.bala) == ""
			var sel_b: bool = _sel.get("tipo") == "bala" and _sel.get("arma") == i and _sel.get("recamara") == k
			col.add_child(_casilla(null if vacia else Datos.icono_bala(str(cam.bala)), 86, sel_b, _tocar_recamara.bind(i, k), vacia))
			var pols := HBoxContainer.new()
			col.add_child(pols)
			for q in a.MAX_POLVORAS:
				if q < cam.polvoras.size():
					var sel_p: bool = _sel.get("tipo") == "polvora" and _sel.get("arma") == i and _sel.get("recamara") == k and _sel.get("indice") == q
					pols.add_child(_casilla(Datos.icono_polvora(str(cam.polvoras[q])), 40, sel_p, _tocar_polvora.bind(i, k, q)))
				else:
					pols.add_child(_casilla(null, 40, false, _tocar_recamara.bind(i, k), true))
	# mochila
	var tm := _texto("Mochila (%d/%d)" % [jugador.mochila.size(), jugador.mochila_max()], 20)
	_lista.add_child(tm)
	var mo := HFlowContainer.new()
	mo.add_theme_constant_override("h_separation", 8)
	_lista.add_child(mo)
	for q in jugador.mochila.size():
		var it: Dictionary = jugador.mochila[q]
		var tx: Texture2D = Datos.icono_bala(str(it.id)) if it.tipo == "bala" else Datos.icono_polvora(str(it.id))
		mo.add_child(_casilla(tx, 64, _sel.get("lugar") == "mochila" and _sel.get("indice") == q, _tocar_mochila.bind(q)))
	mo.add_child(_casilla(null, 64, false, _tocar_mochila.bind(-1), true))

func _describir(tipo: String, id: String) -> void:
	var d: Dictionary = Datos.balas.get(id, {}) if tipo == "bala" else Datos.polvoras.get(id, {})
	_info.text = "%s: %s" % [str(d.get("nombre", id)), str(d.get("desc", ""))]

# ---------------------------------------------------------------- acciones
func _tocar_recamara(i: int, k: int) -> void:
	var cam: Dictionary = jugador.armas[i].recamaras[k]
	if _sel.is_empty():
		if str(cam.bala) != "":
			_sel = {"tipo": "bala", "lugar": "recamara", "arma": i, "recamara": k}
			_describir("bala", str(cam.bala))
	elif _sel.tipo == "bala":
		if _sel.lugar == "recamara":
			var otra: Dictionary = jugador.armas[_sel.arma].recamaras[_sel.recamara]
			var tmp: String = otra.bala
			otra.bala = cam.bala
			cam.bala = tmp
		else:
			var it: Dictionary = jugador.mochila[_sel.indice]
			var vieja: String = cam.bala
			cam.bala = it.id
			if vieja != "":
				it.id = vieja
			else:
				jugador.mochila.remove_at(_sel.indice)
		_sel = {}
	elif _sel.tipo == "polvora":
		if str(cam.bala) == "":
			_info.text = "Las pólvoras van en una recámara con bala."
			return
		var pid := _sacar_polvora_sel()
		if cam.polvoras.size() < jugador.armas[i].MAX_POLVORAS:
			cam.polvoras.append(pid)
		else:
			var vieja: String = cam.polvoras[0]
			cam.polvoras[0] = pid
			jugador.mochila.append({"tipo": "polvora", "id": vieja})
		_sel = {}
	Sonido.efecto("carga_bala", -10, 0.05)
	_refrescar()

func _tocar_polvora(i: int, k: int, q: int) -> void:
	if not _sel.is_empty() and _sel.tipo == "polvora":
		_tocar_recamara(i, k)
		return
	if not _sel.is_empty():
		_tocar_recamara(i, k)
		return
	_sel = {"tipo": "polvora", "lugar": "recamara", "arma": i, "recamara": k, "indice": q}
	_describir("polvora", str(jugador.armas[i].recamaras[k].polvoras[q]))
	_refrescar()

func _sacar_polvora_sel() -> String:
	if _sel.lugar == "mochila":
		var pid: String = jugador.mochila[_sel.indice].id
		jugador.mochila.remove_at(_sel.indice)
		return pid
	var cam: Dictionary = jugador.armas[_sel.arma].recamaras[_sel.recamara]
	var pid2: String = cam.polvoras[_sel.indice]
	cam.polvoras.remove_at(_sel.indice)
	return pid2

func _tocar_mochila(q: int) -> void:
	if _sel.is_empty():
		if q >= 0:
			var it: Dictionary = jugador.mochila[q]
			_sel = {"tipo": it.tipo, "lugar": "mochila", "indice": q}
			_describir(it.tipo, str(it.id))
	elif _sel.lugar == "mochila":
		_sel = {}
	elif jugador.mochila.size() < jugador.mochila_max():
		# guardar en la mochila lo seleccionado
		if _sel.tipo == "bala":
			var cam: Dictionary = jugador.armas[_sel.arma].recamaras[_sel.recamara]
			if jugador.tambor.size() <= 1:
				_info.text = "Deja al menos una bala cargada."
				return
			jugador.mochila.append({"tipo": "bala", "id": cam.bala})
			cam.bala = ""
		else:
			jugador.mochila.append({"tipo": "polvora", "id": _sacar_polvora_sel()})
		_sel = {}
	else:
		_info.text = "La mochila está llena."
	_refrescar()

func _cerrar() -> void:
	cerrado.emit()
	queue_free()
