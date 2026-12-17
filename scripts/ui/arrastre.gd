extends Node
## 0.10 (de MagicCraft Survivors 2.1.4): arrastrar para desplazar las listas en el móvil aunque el dedo empiece encima de un botón o una tarjeta.
## El ScrollContainer de Godot solo se arrastra si el toque cae en un hueco libre; en las listas llenas de tarjetas
## y botones (Personajes, Aspectos, Tienda...) casi nunca pasa. Este nodo mira los toques de toda la pantalla:
## si el dedo se mueve más de unos píxeles dentro de la lista, la desplaza (con inercia) y anula el toque del botón,
## para que soltar no "pulse" lo que había debajo.
## Uso: Arrastre.activar(scroll)   (sin class_name)

const UMBRAL := 14.0

var sc: ScrollContainer
var _activo := false
var _arrastrando := false
var _inicio := Vector2.ZERO
var _scroll0 := Vector2.ZERO
var _ultimo := Vector2.ZERO
var _vel := Vector2.ZERO
var _t_ultimo := 0
const FUERA := Vector2(-10000, -10000)

static func activar(s: ScrollContainer) -> Node:
	var a = load("res://scripts/ui/arrastre.gd").new()
	a.sc = s
	a.name = "Arrastre"
	s.add_child(a, false, Node.INTERNAL_MODE_FRONT)   # interno: get_child(0) sigue siendo el contenido
	return a

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _dentro(p: Vector2) -> bool:
	return sc.is_visible_in_tree() and sc.get_global_rect().has_point(p)

func _input(ev: InputEvent) -> void:
	if sc == null or not is_instance_valid(sc):
		return
	# los eventos falsos "fuera de la pantalla" que mandamos nosotros pasan tal cual
	# (llegan ya escalados a la pantalla del juego, así que se reconocen por estar muy a la izquierda)
	if (ev is InputEventMouse) and ev.position.x < -1000.0:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			if _dentro(ev.position):
				_activo = true
				_arrastrando = false
				_inicio = ev.position
				_ultimo = ev.position
				_scroll0 = Vector2(sc.scroll_horizontal, sc.scroll_vertical)
				_vel = Vector2.ZERO
				_t_ultimo = Time.get_ticks_msec()
		elif _activo:
			_activo = false
			if _arrastrando:
				_arrastrando = false
				get_viewport().set_input_as_handled()
				# soltar "fuera": el botón que recibió el toque no se pulsa
				var e2: InputEventMouseButton = ev.duplicate()
				e2.position = FUERA
				e2.global_position = FUERA
				Input.parse_input_event(e2)
	elif ev is InputEventMouseMotion and _activo:
		var d: Vector2 = ev.position - _inicio
		if not _arrastrando:
			var eje := absf(d.y) if sc.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED else absf(d.x)
			if eje < UMBRAL:
				return
			_arrastrando = true
			_inicio = ev.position
			d = Vector2.ZERO
			# el botón que recibió el toque "ve" salir el dedo: así al soltar no se pulsa
			var m := InputEventMouseMotion.new()
			m.position = FUERA
			m.global_position = FUERA
			m.button_mask = MOUSE_BUTTON_MASK_LEFT
			Input.parse_input_event(m)
		var ahora := Time.get_ticks_msec()
		var dt := maxf(0.001, (ahora - _t_ultimo) / 1000.0)
		_vel = _vel.lerp((ev.position - _ultimo) / dt, 0.5)
		_ultimo = ev.position
		_t_ultimo = ahora
		if sc.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			sc.scroll_vertical = int(_scroll0.y - d.y)
		if sc.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			sc.scroll_horizontal = int(_scroll0.x - d.x)
		get_viewport().set_input_as_handled()
	elif ev is InputEventScreenDrag and _arrastrando:
		get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if _activo or _vel.length() < 20.0:
		if not _activo:
			_vel = Vector2.ZERO
		return
	# inercia al soltar
	if sc.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		sc.scroll_vertical = int(sc.scroll_vertical - _vel.y * dt)
	if sc.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		sc.scroll_horizontal = int(sc.scroll_horizontal - _vel.x * dt)
	_vel *= pow(0.04, dt)
