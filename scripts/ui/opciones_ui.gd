extends Control
## Ventana de Opciones con pestañas: Gráficos, Sonido, Guardado y Actualizador.

signal cerrada

var _lb_estado: Label
var _lb_version: Label
var _bt_descargar: Button
var _bt_completo: Button
var _bt_reiniciar: Button
var _barra: ProgressBar

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.02, 0.06, 0.78)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var vp := get_viewport().get_visible_rect().size
	var ancho := minf(760.0, vp.x - 30.0)
	var alto := minf(600.0, vp.y - 40.0)
	var panel := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.13, 0.1, 0.08, 0.98)
	st.border_color = Color(0.7, 0.55, 0.35)
	st.set_border_width_all(3)
	st.set_corner_radius_all(14)
	st.content_margin_left = 24; st.content_margin_right = 24; st.content_margin_top = 18; st.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", st)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -ancho / 2; panel.offset_right = ancho / 2; panel.offset_top = -alto / 2; panel.offset_bottom = alto / 2
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var cab := HBoxContainer.new()
	v.add_child(cab)
	var t := _texto("Opciones", 32)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(t)
	var cerrar := _boton("Cerrar", _cerrar)
	cerrar.custom_minimum_size = Vector2(140, 56)
	cab.add_child(cerrar)
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 22)
	v.add_child(tabs)
	tabs.add_child(_pestana_graficos())
	tabs.add_child(_pestana_sonido())
	tabs.add_child(_pestana_guardado())
	tabs.add_child(_pestana_actualizador())
	tabs.add_child(_pestana_partida())   # 0.5 (al final, para no mover la pestaña del actualizador)
	tabs.add_child(_pestana_mod_plus())  # 0.10 (de MagicCraft 2.1.9): todo lo que añade el port
	if Actualizador.aviso_arranque != "" or get_meta("abrir_actualizador", false):
		tabs.current_tab = 3

func _texto(s: String, t: int = 20) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", t)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _boton(s: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(0, 58)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(func():
		Sonido.efecto("clic", -6)
		f.call())
	return b

## 0.10.2: desplegable de una opción con varios valores
func _opcion(clave: String, valores: Array, etiquetas: Array) -> OptionButton:
	var o := OptionButton.new()
	o.add_theme_font_size_override("font_size", 20)
	o.custom_minimum_size = Vector2(0, 54)
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.clip_text = true
	for e in etiquetas:
		o.add_item(e)
	o.selected = maxi(0, valores.find(str(Opciones.v.get(clave, valores[0]))))
	o.item_selected.connect(func(i): Opciones.poner(clave, valores[i]))
	return o

func _check(s: String, clave: String) -> CheckButton:
	var c := CheckButton.new()
	c.text = s
	c.button_pressed = bool(Opciones.v.get(clave, false))
	c.add_theme_font_size_override("font_size", 22)
	c.toggled.connect(func(x): Opciones.poner(clave, x))
	return c

func _caja(nombre: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	preload("res://scripts/ui/arrastre.gd").activar(sc)   # 0.10: arrastrar la lista aunque el dedo empiece en un botón
	sc.name = nombre
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_constant_override("separation", 12)
	sc.add_child(c)
	return c

func _pestana_graficos() -> Control:
	var c := _caja("Gráficos")
	c.add_child(_texto("Límite de FPS"))
	var fps := OptionButton.new()
	fps.add_theme_font_size_override("font_size", 22)
	fps.custom_minimum_size = Vector2(0, 54)
	var valores := [0, 144, 120, 90, 60, 30]
	for x in valores:
		fps.add_item("Sin tope" if x == 0 else "%d FPS" % x)
	fps.selected = maxi(0, valores.find(int(Opciones.v.fps_max)))
	fps.item_selected.connect(func(i): Opciones.poner("fps_max", valores[i]))
	c.add_child(fps)
	c.add_child(_texto("Calidad de los efectos"))
	var cal := OptionButton.new()
	cal.add_theme_font_size_override("font_size", 22)
	cal.custom_minimum_size = Vector2(0, 54)
	var calidades := ["alta", "baja"]
	for x in ["Alta: brillo y estela en las balas", "Baja: solo el núcleo (más FPS)"]:
		cal.add_item(x)
	cal.selected = maxi(0, calidades.find(str(Opciones.v.get("calidad", "alta"))))
	cal.item_selected.connect(func(i): Opciones.poner("calidad", calidades[i]))
	c.add_child(cal)
	c.add_child(_texto("Tope de seguridad de balas en pantalla"))
	var tope := HBoxContainer.new()
	var sl := HSlider.new()
	sl.min_value = 200; sl.max_value = 2000; sl.step = 50
	sl.value = float(Opciones.v.get("tope_proyectiles", 900))
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.custom_minimum_size = Vector2(0, 44)
	var lt := _texto(str(int(sl.value)))
	lt.custom_minimum_size = Vector2(80, 0)
	sl.value_changed.connect(func(x):
		lt.text = str(int(x))
		Opciones.poner("tope_proyectiles", int(x)))
	tope.add_child(sl)
	tope.add_child(lt)
	c.add_child(tope)
	c.add_child(_check("Números de daño", "numeros"))
	c.add_child(_check("Animación de muerte de los enemigos", "muertes"))
	c.add_child(_check("Decorado del mapa (árboles, rocas y ruinas del original)", "decorado"))
	c.add_child(_check("Bordes entintados del suelo (más lento en móviles modestos)", "suelo_detallado"))
	c.add_child(_texto("Lo que añade el port y no está en el juego original (minimapa, FPS, vibración, editor de HUD...) está en la pestaña Mod Plus.", 18))
	return c.get_parent()

## 0.10 (de MagicCraft Survivors 2.1.9): en un solo sitio, todo lo que añade el port y no viene del original
func _pestana_mod_plus() -> Control:
	var c := _caja("Mod Plus")
	c.add_child(_texto("Funciones del port que no están en Wizard with a Gun:", 18))
	# 0.10.2: efectos de partículas
	c.add_child(_texto("Estilo de los efectos (disparos, balas e impactos)"))
	c.add_child(_opcion("estilo_efectos", ["original", "remaster"], ["Original: las partículas del juego", "Remaster: el dibujado del port (más ligero)"]))
	c.add_child(_texto("Calidad de partículas (cuántos efectos a la vez)"))
	c.add_child(_opcion("particulas", ["alta", "media", "baja", "no"], ["Alta", "Media", "Baja (más FPS)", "Sin partículas"]))
	# 0.17: el Caos
	c.add_child(_texto("El Caos"))
	c.add_child(_check("Reloj del Caos (grietas, niveles de Caos y el Heraldo)", "reloj_caos"))
	c.add_child(_check("Ciclo de día y noche (la noche trae más grietas)", "ciclo_noche"))
	c.add_child(_check("Música por capas (tambores en combate, lamentos del Caos)", "capas_musica"))
	c.add_child(_check("NPC del original en el mapa (Bardo, Darnaby, la Abuela...)", "npc_mapa"))
	c.add_child(_opcion("estilo_vineta", ["original", "comic"], ["Diálogos: marco del original", "Diálogos: viñeta de cómic blanca"]))
	c.add_child(_check("Voces de los NPC al hablar", "voces_npc"))
	c.add_child(_check("Cinemáticas (el Oculus y los finales)", "cinematicas"))
	c.add_child(_check("Cinemáticas solo la primera vez", "cinematicas_una_vez"))
	c.add_child(_texto("El reloj cuenta atrás; las grietas, recompensas, fragmentos, jefes y sifones lo hacen retroceder. A cero, el Caos despierta: derrota al Heraldo del caos en 2 minutos o el mundo se acaba y vuelves a la Torre con lo que llevabas.", 18))
	# 0.12: automatización
	c.add_child(_texto("Automático"))
	c.add_child(_check("Botón AUTO en la partida", "boton_auto"))
	c.add_child(_check("Elegir las mejoras solo (subida de nivel y cofres)", "auto_mejoras"))
	c.add_child(_texto("Estilo de las mejoras automáticas", 18))
	c.add_child(_opcion("auto_estilo", ["equilibrado", "elementos", "potencia", "invocaciones", "defensa"], ["Equilibrado", "Elementos (fuego, hielo, veneno, rayo...)", "Potencia (daño y fuerza)", "Invocaciones", "Defensa (vida y resistencias)"]))
	c.add_child(_check("Estilo adaptativo (botón ADAPT)", "auto_adaptativo"))
	c.add_child(_texto("Defensa con poca vida, potencia con el jefe cerca y elementos si te rodean; si no, tu estilo. Prefiere combos de elementos (aceite y fuego, agua y rayo, agua y frío).", 18))
	c.add_child(_check("Tienda sola (Armero)", "auto_tienda"))
	c.add_child(_texto("Al tocar la forja del Armero compra lo que te conviene sin abrir la tienda ni parar la partida.", 18))
	c.add_child(_texto("Distancia de las armas flotantes (izquierda: pegadas, como antes; derecha: más lejos)", 18))
	var sd := HSlider.new()
	sd.min_value = 1.0; sd.max_value = 2.5; sd.step = 0.1
	sd.value = float(Opciones.v.get("armas_distancia", 1.7))
	sd.custom_minimum_size = Vector2(0, 44)
	sd.value_changed.connect(func(x): Opciones.poner("armas_distancia", x))
	c.add_child(sd)
	c.add_child(_check("HUD dinámico", "hud_dinamico"))
	c.add_child(_texto("El arma cambia sola (a la mano la que tiene balas, o la más fuerte con el jefe), el botón de cambio de arma se oculta y el tambor solo aparece al recargar, cambiar o cargar balas. El editor de tambor sigue en la pausa.", 18))
	c.add_child(_check("Guía de misión y materiales", "guia"))
	c.add_child(_texto("Un halo de luz te lleva al paso de tu misión o al material que te falta (lo que pide tu encargo, luego el próximo edificio de la Torre). Toca el panel de la guía para cambiar de objetivo. También sale en el minimapa y con una flecha en el borde.", 18))
	c.add_child(_check("Ir solo al objetivo de la guía", "guia_ir_solo"))
	c.add_child(_texto("Sin tocar el joystick, el Gunmancer camina al objetivo y se para a pelear si lo rodean. Tocar el joystick devuelve el control.", 18))
	c.add_child(_texto("Pociones automáticas", 18))
	c.add_child(_opcion("auto_pociones", ["inteligente", "emergencias", "no"], ["Inteligente: curación, velocidad, agua y antídoto cuando conviene", "Solo emergencias (curarse con muy poca vida)", "No: solo las bebo yo"]))
	c.add_child(_texto("Curarse por debajo de", 18))
	c.add_child(_opcion("auto_umbral", ["0.25", "0.4", "0.55", "0.7"], ["25 % de vida", "40 % de vida", "55 % de vida", "70 % de vida"]))
	# 0.11: controles
	c.add_child(_texto("Controles"))
	c.add_child(_check("Segundo joystick para apuntar (mitad derecha de la pantalla)", "joystick_apuntar"))
	c.add_child(_check("Las armas flotantes apuntan al jefe", "armas_al_jefe"))
	c.add_child(_texto("Con él, la mitad izquierda mueve y la derecha apunta y dispara; al soltarlo, las armas apuntan solas. Botón de esquiva: tocar = esquivar (cargas del original); mantener = correr sin disparar. Botón de cambio de arma con 2 armas o más.", 18))
	c.add_child(_texto("Mando Bluetooth: stick izquierdo mueve, stick derecho apunta, A o RT esquiva (mantener: correr), Y cambia de arma, LB/RB/X/B beben las pociones 1 a 4, Start pausa. En los menús, cruceta y A. Teclado: WASD, Espacio, Q, 1-4 y Esc.", 18))
	c.add_child(_check("Minimapa con eventos y flecha al jefe", "minimapa"))
	c.add_child(_check("Mostrar FPS", "mostrar_fps"))
	c.add_child(_check("Vibración", "vibracion"))
	c.add_child(_texto("Editor de HUD: desde la pausa de la partida (Editar HUD). Cada pieza (vida, nivel, reloj, cronómetro, bajas, oro...) se mueve por separado; flechas para el ajuste fino, Centrar, imán a guías y Pegar al grupo. Hay un perfil para horizontal y otro para vertical.", 18))
	c.add_child(_texto("Dificultad ★ a ★★★★★: se elige en la ventana de región al pulsar Jugar. Cada región se abre al ganar la anterior, y cada dificultad al ganar la anterior en esa región.", 18))
	c.add_child(_texto("Pruebas"))
	c.add_child(_check("Modo libre: todas las regiones y dificultades abiertas", "modo_libre"))
	c.add_child(_texto("Editor del tambor: desde la pausa.", 18))
	return c.get_parent()

## 0.5: cómo se juega la investigación
func _pestana_partida() -> Control:
	var c := _caja("Partida")
	c.add_child(_check("Bloqueos de investigación del original", "bloqueos_investigacion"))
	c.add_child(_texto("Activado: en la subida de nivel solo salen las balas y pólvoras que ya investigaste en los árboles (como en el original). Desactivado: sale todo, como hasta la 0.4. Los niveles «+» de las balas cuentan siempre.", 18))
	return c.get_parent()   # 0.10: devolvía la caja interior (ya tenía padre) y la pestaña no salía

func _pestana_guardado() -> Control:
	# 0.13: ranuras, respaldos y exportar/importar todo
	var G = load("res://scripts/core/guardado.gd")
	var c := _caja("Guardado")
	var info := _texto("")
	info.add_theme_color_override("font_color", Color(1, 0.85, 0.5))
	c.add_child(_texto("Ranuras"))
	var botones: Array = []
	var refrescar := func():
		for n in 3:
			botones[n].text = ("» " if n + 1 == G.activa() else "") + G.resumen(n + 1)
	for n in range(1, 4):
		var b := _boton("", func():
			if n != G.activa():
				G.cambiar_ranura(n)
				info.text = "Ahora juegas en la ranura %d." % n
			refrescar.call())
		b.clip_text = true
		botones.append(b)
		c.add_child(b)
	refrescar.call()
	c.add_child(_check("Guardar la partida a medias cada minuto (y al salir de la app)", "autoguardado"))
	c.add_child(_texto("En la pausa: «Guardar y salir». En el menú sale «Continuar» con la partida guardada de la ranura.", 18))
	c.add_child(_texto("Respaldos automáticos"))
	c.add_child(_texto("Se copia el progreso al abrir el juego y al terminar cada partida (los 8 últimos).", 18))
	var lista := VBoxContainer.new()
	c.add_child(lista)
	var pintar_respaldos := [null]
	pintar_respaldos[0] = func():
		for h in lista.get_children():
			h.queue_free()
		var rs: Array = G.respaldos()
		if rs.is_empty():
			lista.add_child(_texto("Aún no hay respaldos.", 18))
		for r in rs:
			var b := _boton("Restaurar %s · ranura %d · %d partidas · %d victorias" % [str(r.fecha).replace("T", " "), int(r.ranura), int(r.partidas), int(r.victorias)], func():
				if G.restaurar(str(r.archivo)):
					info.text = "Respaldo restaurado en la ranura %d (lo que había quedó en otro respaldo)." % G.activa()
					refrescar.call()
					pintar_respaldos[0].call())
			b.clip_text = true
			lista.add_child(b)
	pintar_respaldos[0].call()
	c.add_child(_texto("Pasar a otro teléfono"))
	c.add_child(_boton("Copiar TODO al portapapeles (3 ranuras, opciones y HUD)", func():
		DisplayServer.clipboard_set(G.exportar_todo())
		info.text = "Copiado (WAG2). Pégalo en otro teléfono con «Importar»."))
	c.add_child(_boton("Copiar solo esta ranura", func():
		DisplayServer.clipboard_set(Datos.exportar_progreso())
		info.text = "Copiado (WAG1)."))
	c.add_child(_boton("Importar del portapapeles", func():
		var e: String = G.importar(DisplayServer.clipboard_get())
		info.text = "Importado. (Lo que tenías quedó en un respaldo.)" if e == "" else e
		refrescar.call()))
	var borrar := _boton("Borrar esta ranura", func(): pass)
	var confirmar := [false]
	for cx in borrar.pressed.get_connections():
		borrar.pressed.disconnect(cx.callable)
	borrar.pressed.connect(func():
		if not confirmar[0]:
			confirmar[0] = true
			borrar.text = "¿Seguro? Toca otra vez para borrar la ranura %d" % G.activa()
		else:
			G.respaldar("antes de borrar")
			G.borrar_ranura(G.activa())
			borrar.text = "Borrar esta ranura"
			confirmar[0] = false
			info.text = "Ranura borrada (queda un respaldo por si acaso)."
			refrescar.call())
	c.add_child(borrar)
	c.add_child(info)
	return c.get_parent()

func _pestana_sonido() -> Control:
	var c := _caja("Sonido")
	for par in [["Música", "musica"], ["Efectos", "efectos"]]:
		c.add_child(_texto(par[0]))
		var s := HSlider.new()
		s.min_value = 0.0; s.max_value = 1.0; s.step = 0.05
		s.value = float(Opciones.v.get(par[1], 0.8))
		s.custom_minimum_size = Vector2(0, 44)
		var clave: String = par[1]
		s.value_changed.connect(func(x): Opciones.poner(clave, x))
		c.add_child(s)
	return c.get_parent()

func _pestana_actualizador() -> Control:
	var c := _caja("Actualizador")
	_lb_version = _texto("")
	c.add_child(_lb_version)
	c.add_child(_check("Buscar actualización al abrir el juego", "buscar_al_iniciar"))
	_lb_estado = _texto(Actualizador.aviso_arranque)
	_lb_estado.add_theme_color_override("font_color", Color(1, 0.85, 0.5))
	c.add_child(_lb_estado)
	_barra = ProgressBar.new()
	_barra.custom_minimum_size = Vector2(0, 20)
	_barra.visible = false
	c.add_child(_barra)
	c.add_child(_boton("Buscar actualización", _buscar))
	var C = Datos.capas   # 0.10.1: actualizaciones por capas (solo lo que cambia)
	_bt_descargar = _boton("Descargar e instalar", C.descargar)
	_bt_completo = _boton("Descargar el juego completo (APK)", Actualizador.abrir_descarga_completa)
	_bt_reiniciar = _boton("Cerrar el juego para aplicar (vuelve a abrirlo)" if Actualizador.es_android() else "Reiniciar ahora (se vuelve a abrir solo)", C.reiniciar)
	for b in [_bt_descargar, _bt_completo, _bt_reiniciar]:
		b.visible = false
		c.add_child(b)
	c.add_child(_boton("Volver a la versión de la APK", func():
		Actualizador.volver_a_apk()
		_refrescar_version()))
	var nota := _texto("Las actualizaciones descargan solo lo que cambió. Si solo cambian datos, texturas o sonidos se aplican al momento; si cambia el código, hay que reiniciar el juego.", 15)
	nota.modulate = Color(1, 1, 1, 0.7)
	c.add_child(nota)
	C.estado.connect(_al_estado)
	C.resultado.connect(_al_resultado)
	C.progreso.connect(_al_progreso)
	_refrescar_version()
	if not C.manifiesto.is_empty():
		_al_resultado(C.evaluar(C.manifiesto))
	return c.get_parent()

## Si la búsqueda automática del arranque sigue en curso, se cancela antes de buscar otra vez
## (antes salía "No se pudo conectar (44)": ERR_BUSY).
func _buscar() -> void:
	if not Actualizador._descargando:
		Actualizador._http.cancel_request()
	Datos.capas.buscar()

func _refrescar_version() -> void:
	var t := "Versión instalada: %s   ·   APK base: %s" % [Actualizador.version_actual, Actualizador.VERSION_APK]
	if Actualizador.parche_cargado != "":
		t += "\nParche activo: " + Actualizador.parche_cargado
	_lb_version.text = t

func _al_estado(t: String) -> void:
	_lb_estado.text = t

func _al_resultado(tipo: String) -> void:
	_bt_descargar.visible = tipo == "disponible"
	_bt_completo.visible = tipo == "apk"
	_bt_reiniciar.visible = tipo == "listo_reinicio"
	_barra.visible = false
	if tipo.begins_with("listo"):
		_refrescar_version()

func _al_progreso(rec: int, total: int) -> void:
	if total > 0:
		_barra.visible = true
		_barra.max_value = total
		_barra.value = rec
		_lb_estado.text = "Descargando... %s de %s" % [Actualizador.tam_texto(rec), Actualizador.tam_texto(total)]

func _cerrar() -> void:
	for s in [[Datos.capas.estado, _al_estado], [Datos.capas.resultado, _al_resultado], [Datos.capas.progreso, _al_progreso]]:
		if s[0].is_connected(s[1]):
			s[0].disconnect(s[1])
	cerrada.emit()
	queue_free()
