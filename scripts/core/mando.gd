extends RefCounted
## 0.11: mando Bluetooth (o USB) y teclado. Las acciones se crean al arrancar la partida y el menú, sin tocar
## project.godot (así la versión llega como capa).
##   Stick izquierdo / WASD / flechas: mover        Stick derecho: apuntar y disparar (al soltar, apuntan solas)
##   A / RT / Espacio: esquiva (mantener: correr)  Y / Q / Tab: cambiar de arma
##   LB, RB, X, B / 1-4: pociones 1 a 4            Start / Esc: pausa
## En los menús: cruceta o stick para elegir, A para aceptar, B para volver.

static func _accion(nombre: String, eventos: Array, zona := 0.25) -> void:
	if not InputMap.has_action(nombre):
		InputMap.add_action(nombre, zona)
	for e in eventos:
		if not InputMap.action_has_event(nombre, e):
			InputMap.action_add_event(nombre, e)

static func _boton(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	return e

static func _eje(a: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	return e

static func _tecla(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e

static func registrar() -> void:
	_accion("mover_izq", [_tecla(KEY_A), _eje(JOY_AXIS_LEFT_X, -1.0)])
	_accion("mover_der", [_tecla(KEY_D), _eje(JOY_AXIS_LEFT_X, 1.0)])
	_accion("mover_arr", [_tecla(KEY_W), _eje(JOY_AXIS_LEFT_Y, -1.0)])
	_accion("mover_aba", [_tecla(KEY_S), _eje(JOY_AXIS_LEFT_Y, 1.0)])
	_accion("apuntar_izq", [_eje(JOY_AXIS_RIGHT_X, -1.0)], 0.3)
	_accion("apuntar_der", [_eje(JOY_AXIS_RIGHT_X, 1.0)], 0.3)
	_accion("apuntar_arr", [_eje(JOY_AXIS_RIGHT_Y, -1.0)], 0.3)
	_accion("apuntar_aba", [_eje(JOY_AXIS_RIGHT_Y, 1.0)], 0.3)
	_accion("esquivar", [_boton(JOY_BUTTON_A), _eje(JOY_AXIS_TRIGGER_RIGHT, 1.0), _tecla(KEY_SPACE), _tecla(KEY_SHIFT)], 0.5)
	_accion("cambiar_arma", [_boton(JOY_BUTTON_Y), _tecla(KEY_Q), _tecla(KEY_TAB)])
	_accion("pocion_1", [_boton(JOY_BUTTON_LEFT_SHOULDER), _tecla(KEY_1)])
	_accion("pocion_2", [_boton(JOY_BUTTON_RIGHT_SHOULDER), _tecla(KEY_2)])
	_accion("pocion_3", [_boton(JOY_BUTTON_X), _tecla(KEY_3)])
	_accion("pocion_4", [_boton(JOY_BUTTON_B), _tecla(KEY_4)])
	_accion("pausa", [_boton(JOY_BUTTON_START)])
	# en los menús, B también vuelve (ui_cancel)
	_accion("ui_cancel", [_boton(JOY_BUTTON_B)])

static func hay_mando() -> bool:
	return not Input.get_connected_joypads().is_empty()

## Con mando, pone el foco en el primer botón activo de la ventana para elegir con la cruceta
static func enfocar(raiz: Node) -> void:
	if raiz == null or not hay_mando():
		return
	for b in raiz.find_children("*", "BaseButton", true, false):
		if b.is_visible_in_tree() and not b.disabled and b.focus_mode != Control.FOCUS_NONE:
			b.grab_focus.call_deferred()
			return
