extends SceneTree
## 0.23.2: capas de la música (noche, combate, Caos), ciclo de día y noche y sonidos de la Torre y del mapa.
var fallos := 0
func _ok(c: bool, t: String) -> void:
	if not c:
		fallos += 1
		print("FALLO ", t)

func _initialize() -> void:
	await process_frame
	var D = root.get_node("Datos")
	var O = root.get_node("Opciones")
	var S = root.get_node("Sonido")
	D.sin_guardar = true
	O.v["npc_mapa"] = false
	# tabla
	var n := 0
	for base in S.tabla.get("capas", {}):
		for k in S.tabla.capas[base]:
			n += 1
			_ok(S._stream(str(S.tabla.capas[base][k])) != null, "capa %s %s" % [base, k])
	_ok(n >= 38, "capas (%d)" % n)
	for k in ["t_construir", "t_construir2", "t_horno", "t_compost", "t_evap", "t_pocion", "t_coser", "t_investigar", "t_caos_despierta", "t_caos_baja", "u_mapa", "u_fragmento", "u_libro", "u_npc", "u_anochece", "u_amanece", "u_portal"]:
		_ok(S._stream(k) != null, "efecto " + k)
	for e in ["esqueleto_rompedor", "esqueleto_constructor", "bomba_baba"]:
		_ok(S.voz_de(e, "muerte") != "", "voz " + e)
	# capas sincronizadas
	S.musica_region("fell")
	_ok(S._base.begins_with("m_fell"), "tema de región (%s)" % S._base)
	_ok(S._capa_c.stream != null and S._capa_x.stream != null, "capas arrancadas")
	S.capas(1.0, 0.0)
	S._process(5.0)
	_ok(S._capa_c.volume_db > -20.0 and S._capa_x.volume_db < -60.0, "fundido de combate (%.1f / %.1f)" % [S._capa_c.volume_db, S._capa_x.volume_db])
	S.noche(true)
	_ok(S._musica.stream == S._stream(S.capa_de(S._base, "noche")), "versión de noche")
	S.noche(false)
	_ok(S._musica.stream == S._stream(S._base), "vuelve el día")
	# partida: día y noche
	D.region = "imperium"
	var p = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	for i in 3: await process_frame
	p.en_pausa = true
	var dn = p.dia
	_ok(dn != null and not dn.noche, "empieza de día")
	p.tiempo = float(D.b("noche", "dia_seg", 240)) + 1.0
	var gt: float = p.caos._grieta_t
	dn.paso(0.5)
	_ok(dn.noche and S.es_noche, "cae la noche")
	_ok(p.caos._grieta_t < gt, "más grietas de noche")
	for i in 30: dn.paso(0.5)
	_ok(dn.mod.color.b > dn.mod.color.r + 0.15 and dn.mult_exp() > 1.05, "tinte y experiencia de noche")
	for i in 20:
		p.aparecer("anarquista", p.jugador.position + Vector2(60 + i * 5, 0))
	_ok(dn.combate() >= 1.0, "tambores con enemigos cerca (%.2f)" % dn.combate())
	p.caos.t = 10.0
	_ok(dn.caos() > 0.7, "lamentos con el Caos a punto (%.2f)" % dn.caos())
	p.tiempo = dn.ciclo() + 1.0
	dn.paso(0.5)
	_ok(not dn.noche and not S.es_noche, "amanece")
	O.v["ciclo_noche"] = false
	p.queue_free()
	await process_frame
	O.v["ciclo_noche"] = true
	S.musica_titulo()
	_ok(not S.es_noche, "título sin noche")
	O.v["npc_mapa"] = true
	print("AUDIO232 OK" if fallos == 0 else "AUDIO232 FALLOS=%d" % fallos)
	quit()
