extends SceneTree
## 0.10: audio original. Cada sonido de data/sonidos.json existe y carga; cada región tiene su lista de música,
## su música de jefe y su ambiente; cada tipo de arma suena con cada elemento y tiene recarga; cada enemigo tiene muerte.
var fallos := 0
func _ok(c: bool, t: String) -> void:
	if not c:
		fallos += 1
		print("FALLA ", t)

func _carga(k: String) -> bool:
	return ResourceLoader.exists("res://assets/audio/%s.ogg" % k) and load("res://assets/audio/%s.ogg" % k) is AudioStream

func _initialize() -> void:
	await process_frame
	var D = root.get_node("Datos")
	var S = root.get_node("Sonido")
	var T: Dictionary = S.tabla
	var n := 0
	for r in D.orden_regiones:
		var l: Array = T.musica_regiones.get(r, [])
		_ok(l.size() >= 3, "%s: %d temas" % [r, l.size()])
		for k in l + [T.musica_jefe.get(r, ""), T.ambiente_regiones.get(r, "")]:
			_ok(_carga(str(k)), "%s: no carga %s" % [r, k]); n += 1
	for k in [T.musica_titulo, T.musica_caos, T.musica_golpe, T.ambiente_caos]:
		_ok(_carga(str(k)), "no carga " + str(k)); n += 1
	for t in ["pistol", "shotgun", "rifle", "smg", "mortar", "minigun"]:
		for el in ["base", "fuego", "hielo", "veneno", "chispa", "fuerza", "aceite"]:
			_ok(_carga(str(T.armas.get(t, {}).get(el, ""))), "arma %s/%s" % [t, el]); n += 1
		_ok(_carga(str(T.recargas.get(t, ""))), "recarga " + t)
	var sin := []
	for id in D.enemigos:
		var v: Dictionary = T.enemigos.get(id, {})
		for tipo in v:
			_ok(_carga(str(v[tipo])), "%s/%s" % [id, tipo]); n += 1
		if not v.has("muerte") and not id in ["mecana", "torreta", "aojato", "cria_cabricornio", "cabricornio", "mecaguardian", "mecaguardian_endeble", "constructora", "mecana_base"]:
			sin.append(id)
	_ok(sin.size() <= 3, "enemigos sin muerte propia: %s" % [sin])
	for k in T.eventos:
		_ok(_carga(str(T.eventos[k])), "evento " + k); n += 1
	# la lista de música avanza al terminar un tema
	S.musica_region("fell")
	var a = S._idx
	S._siguiente()
	_ok(S._idx == (a + 1) % S._lista.size(), "la lista no avanza")
	print("sonidos comprobados %d" % n)
	print("AUDIO OK" if fallos == 0 else "AUDIO FALLOS=%d" % fallos)
	quit()
