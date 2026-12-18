extends Node
## Opciones guardadas en el teléfono (user://opciones.json).

signal cambiado

var v := {
	"fps_max": 0,            # 0 = sin tope
	"musica": 0.7,
	"efectos": 0.9,
	"numeros": true,
	"vibracion": true,
	"buscar_al_iniciar": true,
	"mostrar_fps": false,
	# 0.2
	"tope_proyectiles": 900,   # tope de seguridad de balas del jugador en pantalla
	"calidad": "alta",         # alta: brillo y estela en las balas / baja: solo el núcleo
	"muertes": true,           # animación de muerte original de cada enemigo
	"decorado": true,          # 0.9: árboles, rocas y ruinas del mapa original (los cofres, recursos y eventos salen siempre)
	"minimapa": true,              # 0.9: minimapa con eventos y flecha al jefe
	"suelo_detallado": true,       # 0.9: bordes entintados entre terrenos (desactivar en móviles modestos)
	"estilo_efectos": "original",  # 0.10.2: original (partículas del juego) o remaster (dibujado del port)
	"particulas": "alta",          # 0.10.2: alta, media, baja o no (cuántos efectos a la vez)
	"joystick_apuntar": false,     # 0.11: segundo joystick táctil para apuntar (mitad derecha)
	"modo_libre": false,
	"reloj_caos": true,            # 0.17: reloj del Caos, grietas y el Heraldo
	"ciclo_noche": true,           # 0.23.2: ciclo de día y noche
	"capas_musica": true,          # 0.23.2: capas de combate y del Caos en la música
	"armas_al_jefe": true,         # 1.0: las armas flotantes apuntan al jefe
	"cinematicas": true,           # 0.20: cinemáticas del Oculus y de los finales
	"cinematicas_una_vez": false,  # 0.20: verlas solo la primera vez
	"npc_mapa": true,
	"estilo_vineta": "original",   # 0.20.1: viñeta con el marco del original o de cómic blanca (MagicCraft)
	"voces_npc": true,             # 0.20.1: sílabas de voz de los NPC al hablar              # 0.20: NPC del original en el mapa (Bardo, Darnaby, la Abuela...)
	"ranura": 1,                   # 0.13: ranura de guardado activa (1..3)
	"autoguardado": true,          # 0.13: guardar la partida a medias cada minuto
	# 0.12: automatización
	"auto_mejoras": false,         # elegir solo las mejoras (subida de nivel y cofres)
	"auto_estilo": "equilibrado",  # equilibrado, elementos, potencia, invocaciones o defensa
	"auto_pociones": "inteligente",  # inteligente, emergencias o no
	"auto_adaptativo": false,      # 1.0.2: el estilo cambia según la situación (botón ADAPT en la partida)
	"auto_tienda": false,          # 1.0.2: al tocar la forja del Armero compra sola sin abrir la tienda
	"hud_dinamico": false,         # 1.0.3: el arma cambia sola, botón de cambio oculto y tambor que solo aparece cuando importa
	"guia": false,                 # 1.0.4: guía de misión y materiales (halo, flecha, columna de luz y minimapa)
	"guia_ir_solo": false,         # 1.0.4: sin joystick, camina solo al objetivo de la guía
	"armas_distancia": 1.7,        # 1.0.7: distancia de las armas flotantes al Gunmancer (1 = pegadas, como antes)
	"auto_umbral": 0.4,            # vida (fracción) por debajo de la cual se cura
	"boton_auto": true,            # botón flotante AUTO en el HUD           # 0.10.3: abre todas las regiones y dificultades (Mod Plus > Pruebas)
	# 0.5
	"bloqueos_investigacion": false,   # true: solo salen las balas y pólvoras investigadas (como en el original)
}
const ARCHIVO := "user://opciones.json"

func _ready() -> void:
	# 0.2: en vertical la base de la interfaz pasa a 720x1280 (si no, todo sale a la mitad de tamaño)
	get_tree().root.size_changed.connect(_ajustar_orientacion)
	# 0.7: estilo de la interfaz original (fuente y marcos del cliente) para todo el juego
	get_tree().root.theme = load("res://scripts/ui/estilo.gd").tema()
	_ajustar_orientacion()
	if FileAccess.file_exists(ARCHIVO):
		var d = JSON.parse_string(FileAccess.open(ARCHIVO, FileAccess.READ).get_as_text())
		if d is Dictionary:
			for k in d:
				v[k] = d[k]
	aplicar()

func poner(k: String, valor: Variant) -> void:
	v[k] = valor
	aplicar()
	var f := FileAccess.open(ARCHIVO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(v, " "))
	cambiado.emit()

func aplicar() -> void:
	Engine.max_fps = int(v.fps_max)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if int(v.fps_max) == 0 else DisplayServer.VSYNC_ENABLED)
	Sonido.volumen_musica = linear_to_db(maxf(0.001, float(v.musica))) + float(Datos.b("audio", "musica_db", -8))
	Sonido.volumen_efectos = linear_to_db(maxf(0.001, float(v.efectos))) + float(Datos.b("audio", "efectos_db", -6))
	Sonido.ajustar_musica()

func _ajustar_orientacion() -> void:
	var r := get_tree().root
	var t := DisplayServer.window_get_size() if DisplayServer.get_name() != "headless" else Vector2i(r.size)
	var vertical := t.y > t.x
	var base := Vector2i(720, 1280) if vertical else Vector2i(1280, 720)
	if r.content_scale_size != base:
		r.content_scale_size = base

func vibrar(ms: int) -> void:
	if bool(v.vibracion) and OS.get_name() == "Android":
		Input.vibrate_handheld(ms)
