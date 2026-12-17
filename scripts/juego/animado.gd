extends Sprite2D
## Animación de hojas pre-renderizadas desde los Spine 4.1 originales (assets/sprites/<sprite>/<anim>.png + meta.json).
## El pivote del esqueleto (los pies) queda en el origen del nodo. Los sprites del original miran a la izquierda.

signal terminada(anim: String)

var sprite_id := ""
var anim := ""
var hoja: Dictionary = {}
var cuadro := 0.0
var velocidad := 1.0
var a_derecha := false
var _terminada := false

func _init() -> void:
	centered = true
	region_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func poner(sprite: String, nombre: String, reiniciar: bool = false) -> bool:
	if sprite == sprite_id and nombre == anim and not reiniciar:
		return true
	var h: Dictionary = Datos.hoja(sprite, nombre)
	if h.is_empty():
		return false
	sprite_id = sprite
	anim = nombre
	hoja = h
	texture = h.tex
	cuadro = 0.0
	_terminada = false
	_aplicar()
	return true

func tiene_en(sprite: String, nombre: String) -> bool:
	return not Datos.hoja(sprite, nombre).is_empty()

func tiene(nombre: String) -> bool:
	return not Datos.hoja(sprite_id, nombre).is_empty()

func avanzar(d: float) -> void:
	if hoja.is_empty():
		return
	var n := int(hoja.frames)
	cuadro += d * float(hoja.fps) * velocidad
	if cuadro >= n:
		if bool(hoja.get("loop", true)):
			cuadro = fmod(cuadro, n)
		else:
			cuadro = n - 0.001
			if not _terminada:
				_terminada = true
				terminada.emit(anim)
	_aplicar()

func mirar(derecha: bool) -> void:
	if derecha != a_derecha:
		a_derecha = derecha
		_aplicar()

var _ult_i := -1
var _ult_flip := false
var _ult_hoja: Dictionary = {}

func _aplicar() -> void:
	if hoja.is_empty():
		return
	var i := int(cuadro)
	# 0.2: solo se toca el sprite cuando cambia el cuadro (ahorra mucho con cientos de enemigos)
	if i == _ult_i and a_derecha == _ult_flip and is_same(hoja, _ult_hoja):
		return
	_ult_i = i
	_ult_flip = a_derecha
	_ult_hoja = hoja
	var cols := int(hoja.cols)
	var w := float(hoja.w)
	var h := float(hoja.h)
	region_rect = Rect2((i % cols) * w, (i / cols) * h, w, h)
	flip_h = a_derecha
	var px := float(hoja.pivot[0])
	var py := float(hoja.pivot[1])
	var ox := w / 2.0 - px
	offset = Vector2(-ox if a_derecha else ox, h / 2.0 - py)
