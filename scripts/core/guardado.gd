extends RefCounted
## 0.13: guardado. Va aparte de datos.gd para que la versión llegue como capa.
## - 3 ranuras: user://progreso.json es siempre la ranura activa (la que usa el juego); las otras viven en
##   user://ranura_N.json. Cambiar de ranura guarda la activa en su archivo y carga la elegida.
## - Respaldo automático: copia del progreso en user://respaldos/ al abrir el juego y al terminar cada partida
##   (se guardan las 8 últimas); se restauran desde Opciones > Guardado.
## - Exportar / importar: "WAG1:" solo la ranura activa (como antes) o "WAG2:" todo (3 ranuras, opciones y HUD).
## - Partida a medias: guardar y salir (pausa), cada minuto y al cerrar la app; "Continuar" en el menú.
##   Se guarda el jugador, su equipo, el tiempo, el mapa (semilla y lo recogido) y los jefes vencidos;
##   los enemigos vuelven a salir al continuar.

const RESPALDOS := "user://respaldos"
const MAX_RESPALDOS := 8
const ARCHIVO_HUD := "user://hud.json"
const VERSION_PARTIDA := 1

static func activa() -> int:
	return clampi(int(Opciones.v.get("ranura", 1)), 1, 3)

static func _archivo(n: int) -> String:
	return "user://ranura_%d.json" % n

static func _leer(ruta: String) -> Variant:
	if not FileAccess.file_exists(ruta):
		return null
	var f := FileAccess.open(ruta, FileAccess.READ)
	return JSON.parse_string(f.get_as_text()) if f else null

static func _escribir(ruta: String, d: Variant) -> bool:
	if Datos.sin_guardar:
		return true
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d, " "))
	return true

## Progreso de una ranura (la activa sale de Datos.progreso)
static func progreso_de(n: int) -> Dictionary:
	if n == activa():
		return Datos.progreso
	var d = _leer(_archivo(n))
	return d if d is Dictionary else {}

static func resumen(n: int) -> String:
	var p := progreso_de(n)
	if p.is_empty() or int(p.get("partidas", 0)) == 0:
		return "Ranura %d · vacía" % n
	var mt := int(p.get("mejor_tiempo", 0))
	var r := "Ranura %d · %d partidas · %d victorias · mejor %02d:%02d · arcana %d" % [n, int(p.partidas), int(p.get("victorias", 0)), mt / 60, mt % 60, int(p.get("arcana", 0))]
	if FileAccess.file_exists(archivo_partida(n)):
		r += " · partida a medias"
	return r

static func cambiar_ranura(n: int) -> void:
	n = clampi(n, 1, 3)
	if n == activa():
		return
	_escribir(_archivo(activa()), Datos.progreso)
	var d = _leer(_archivo(n))
	Datos.progreso = Datos.PROGRESO_NUEVO.duplicate(true)
	if d is Dictionary:
		for k in d:
			Datos.progreso[k] = d[k]
	Opciones.poner("ranura", n)
	Datos.guardar_progreso()

static func borrar_ranura(n: int) -> void:
	if n == activa():
		Datos.borrar_progreso()
	elif FileAccess.file_exists(_archivo(n)):
		DirAccess.remove_absolute(_archivo(n))
	borrar_partida(n)

# ---------------------------------------------------------------- respaldos
static func respaldar(motivo: String = "") -> void:
	if Datos.sin_guardar or int(Datos.progreso.get("partidas", 0)) == 0:
		return
	DirAccess.make_dir_recursive_absolute(RESPALDOS)
	var t := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	_escribir("%s/r%d_%s.json" % [RESPALDOS, activa(), t], {"ranura": activa(), "motivo": motivo, "fecha": Time.get_datetime_string_from_system(), "progreso": Datos.progreso})
	var lista := respaldos()
	for i in range(MAX_RESPALDOS, lista.size()):
		DirAccess.remove_absolute(RESPALDOS + "/" + str(lista[i].archivo))

## Los respaldos, del más nuevo al más viejo: [{archivo, fecha, ranura, motivo, partidas, victorias}]
static func respaldos() -> Array:
	var r: Array = []
	var d := DirAccess.open(RESPALDOS)
	if d == null:
		return r
	for f in d.get_files():
		if not f.ends_with(".json"):
			continue
		var x = _leer(RESPALDOS + "/" + f)
		if x is Dictionary and x.get("progreso") is Dictionary:
			r.append({"archivo": f, "fecha": str(x.get("fecha", "")), "ranura": int(x.get("ranura", 1)), "motivo": str(x.get("motivo", "")),
				"partidas": int(x.progreso.get("partidas", 0)), "victorias": int(x.progreso.get("victorias", 0))})
	r.sort_custom(func(a, b): return str(a.archivo) > str(b.archivo))
	return r

## Restaura un respaldo en la ranura activa (antes guarda un respaldo de lo que había)
static func restaurar(archivo: String) -> bool:
	var x = _leer(RESPALDOS + "/" + archivo)
	if not x is Dictionary or not x.get("progreso") is Dictionary:
		return false
	respaldar("antes de restaurar")
	Datos.progreso = Datos.PROGRESO_NUEVO.duplicate(true)
	for k in x.progreso:
		Datos.progreso[k] = x.progreso[k]
	Datos.guardar_progreso()
	return true

# ---------------------------------------------------------------- exportar / importar todo
static func exportar_todo() -> String:
	var d := {"activa": activa(), "ranuras": {}, "opciones": Opciones.v, "hud": _leer(ARCHIVO_HUD)}
	for n in range(1, 4):
		d.ranuras[str(n)] = progreso_de(n)
	return "WAG2:" + Marshalls.utf8_to_base64(JSON.stringify(d))

## Acepta "WAG1:" (solo la ranura activa) o "WAG2:" (todo). Devuelve "" si salió bien o el motivo del fallo.
static func importar(t: String) -> String:
	t = t.strip_edges()
	if t.begins_with("WAG1:"):
		respaldar("antes de importar")
		return "" if Datos.importar_progreso(t) else "El texto WAG1 no es un progreso válido."
	if not t.begins_with("WAG2:"):
		return "El portapapeles no tiene un guardado (empieza por WAG1: o WAG2:)."
	var d = JSON.parse_string(Marshalls.base64_to_utf8(t.substr(5)))
	if not d is Dictionary or not d.get("ranuras") is Dictionary:
		return "El texto WAG2 está dañado."
	respaldar("antes de importar")
	var act := clampi(int(d.get("activa", 1)), 1, 3)
	for n in range(1, 4):
		var p = d.ranuras.get(str(n), {})
		if n == act:
			Datos.progreso = Datos.PROGRESO_NUEVO.duplicate(true)
			if p is Dictionary:
				for k in p:
					Datos.progreso[k] = p[k]
		elif p is Dictionary and not p.is_empty():
			_escribir(_archivo(n), p)
	if d.get("opciones") is Dictionary:
		for k in d.opciones:
			Opciones.v[k] = d.opciones[k]
	Opciones.poner("ranura", act)
	if d.get("hud") is Dictionary:
		_escribir(ARCHIVO_HUD, d.hud)
	Datos.guardar_progreso()
	return ""

# ---------------------------------------------------------------- partida a medias
static func archivo_partida(n: int = -1) -> String:
	return "user://partida_%d.json" % (activa() if n < 0 else n)

static func hay_partida() -> bool:
	return FileAccess.file_exists(archivo_partida())

static func datos_partida() -> Dictionary:
	var d = _leer(archivo_partida())
	return d if d is Dictionary and int(d.get("v", 0)) == VERSION_PARTIDA else {}

static func borrar_partida(n: int = -1) -> void:
	if FileAccess.file_exists(archivo_partida(n)):
		DirAccess.remove_absolute(archivo_partida(n))

static func _arma_a_dic(a) -> Dictionary:
	return {"familia": a.familia, "nivel": a.nivel, "recamaras": a.recamaras.duplicate(true)}

## Foto de la partida en curso
static func foto(p: Node2D) -> Dictionary:
	var j = p.jugador
	var hechos: Array = p._jefes_hechos.duplicate()
	# el jefe que estaba vivo vuelve a salir al continuar
	for e in p.enemigos:
		if e.vivo and e.has_meta("minuto_jefe"):
			hechos.erase(float(e.get_meta("minuto_jefe")))
	var armas: Array = []
	for a in j.armas:
		armas.append(_arma_a_dic(a))
	return {"v": VERSION_PARTIDA, "fecha": Time.get_datetime_string_from_system(), "region": Datos.region, "dificultad": Datos.dificultad,
		"semilla": p.mapa.semilla, "gastados": p.mapa._gastados.duplicate(), "tiempo": p.tiempo, "bajas": p.bajas, "oro": p.oro, "pasivas_armero": int(p.get_meta("pasivas_armero", 0)), "bonos_armero": _bonos_armero(p),
		"nivel": p.nivel, "experiencia": p.experiencia, "exp_sig": p.exp_sig, "dano_total": p.dano_total, "jefes_hechos": hechos,
		"jefes_vencidos": p.jefes_vencidos, "arcana_mapa": int(p.ev_mapa.arcana), "mejoras_pendientes": p.mejoras_pendientes,
		"recursos": p.get("recursos_partida") if p.get("recursos_partida") is Dictionary else {}, "escaneos": p.get("escaneos_partida") if p.get("escaneos_partida") is Array else [],
		"resurrecciones": int(p.get("resurrecciones")) if p.get("resurrecciones") != null else 0,
		"desafios": p.get("desafios") if p.get("desafios") is Array else [], "contrato": p.get("contrato") if p.get("contrato") is Dictionary else {},
		"caos": p.caos.foto() if p.get("caos") else {},
		"sinfin": p.sinfin.foto() if p.get("sinfin") else {},
		"pruebas": p.get("pruebas_partida") if p.get("pruebas_partida") is Dictionary else {}, "jefes_minutos": p.get("jefes_minutos") if p.get("jefes_minutos") is Array else [],
		"jugador": {"pos": [j.position.x, j.position.y], "vida": j.vida, "armas": armas, "mochila": j.mochila.duplicate(true),
			"pasivas": j.pasivas.duplicate(true), "mas": j.mas_partida.duplicate(true), "equipo": j.equipo.duplicate(true),
			"pociones": j.pociones.duplicate(true), "estados": j.estados.duplicate(true)}}

static func guardar_partida(p: Node2D) -> bool:
	if p.terminada or not p.jugador.vivo:
		return false
	return _escribir(archivo_partida(), foto(p))

## Antes de crear la partida: región, dificultad y semilla del mapa
static func preparar_continuar(p: Node2D, d: Dictionary) -> void:
	Datos.region = str(d.get("region", "imperium"))
	Datos.dificultad = clampi(int(d.get("dificultad", 1)), 1, 5)
	p.set_meta("semilla_mapa", int(d.get("semilla", 1)))
	p.set_meta("continuar", d)

## Con el mapa y el jugador recién creados (antes de cargar los trozos del mapa): lo recogido y la posición
static func aplicar_mapa(p: Node2D, d: Dictionary) -> void:
	for k in d.get("gastados", {}):
		p.mapa._gastados[k] = true
	var jd: Dictionary = d.get("jugador", {})
	if jd.has("pos"):
		p.jugador.position = Vector2(float(jd.pos[0]), float(jd.pos[1]))

## Al final de crear la partida: el resto del estado guardado
static func aplicar(p: Node2D, d: Dictionary) -> void:
	var Arma = load("res://scripts/juego/arma.gd")
	for k in d.get("gastados", {}):
		p.mapa._gastados[k] = true
	p.tiempo = float(d.tiempo)
	p.bajas = int(d.bajas)
	p.oro = int(d.oro)
	p.set_meta("pasivas_armero", int(d.get("pasivas_armero", 0)))   # 1.0.5
	var BA: Dictionary = load("res://scripts/juego/objetos.gd").BONOS_ARMERO   # 1.0.9: pasivas de partida del Armero
	for k in (d.get("bonos_armero", {}) as Dictionary):
		if BA.has(k):
			var n := int(d.bonos_armero[k])
			p.set_meta("bono_" + k, n)
			p.jugador.torre_bono[k] = float(p.jugador.torre_bono.get(k, 0.0)) + float(BA[k].cant) * n
	p.nivel = int(d.nivel)
	p.experiencia = float(d.experiencia)
	p.exp_sig = float(d.exp_sig)
	p.dano_total = float(d.get("dano_total", 0.0))
	p._jefes_hechos.clear()
	for m in d.get("jefes_hechos", []):
		p._jefes_hechos.append(float(m))
	p.jefes_vencidos = int(d.get("jefes_vencidos", 0))
	p.ev_mapa.arcana = int(d.get("arcana_mapa", 0))
	p.mejoras_pendientes = int(d.get("mejoras_pendientes", 0))
	if p.get("recursos_partida") is Dictionary:
		p.recursos_partida = (d.get("recursos", {}) as Dictionary).duplicate()
	if p.get("escaneos_partida") is Array:
		p.escaneos_partida = (d.get("escaneos", []) as Array).duplicate()
	if p.get("resurrecciones") != null:
		p.resurrecciones = int(d.get("resurrecciones", 0))
	if p.get("caos") and d.get("caos") is Dictionary:   # 0.17
		p.caos.cargar(d.caos)
	if p.get("sinfin") and d.get("sinfin") is Dictionary:   # 0.24
		p.sinfin.cargar(d.sinfin)
	if p.get("desafios") is Array:   # 0.16
		p.contrato = (d.get("contrato", {}) as Dictionary).duplicate(true)
		p.pruebas_partida = (d.get("pruebas", {}) as Dictionary).duplicate()
		p.jefes_minutos = (d.get("jefes_minutos", []) as Array).duplicate()
		load("res://scripts/core/recompensas.gd")._poner(p, (d.get("desafios", []) as Array).duplicate())
	var jd: Dictionary = d.jugador
	var j = p.jugador
	j.armas.clear()
	for ad in jd.armas:
		var a = Arma.new()
		a.iniciar(str(ad.familia), int(ad.nivel))
		a.recamaras = (ad.recamaras as Array).duplicate(true)
		a.tiros = a.tam_tambor()
		j.armas.append(a)
	j.mochila = (jd.get("mochila", []) as Array).duplicate(true)
	j.pasivas = (jd.get("pasivas", {}) as Dictionary).duplicate(true)
	j.mas_partida = (jd.get("mas", {}) as Dictionary).duplicate(true)
	j.equipo = (jd.get("equipo", {}) as Dictionary).duplicate(true)
	j.pociones = (jd.get("pociones", []) as Array).duplicate(true)
	j.estados = (jd.get("estados", []) as Array).duplicate(true)
	j.recalcular_bonos()
	j.vida = minf(float(jd.vida), j.vida_max)
	j.position = Vector2(float(jd.pos[0]), float(jd.pos[1]))
	p.mapa.cargar_todo_cerca()
	p.camara.position = j.position
	p.camara.reset_smoothing()
	borrar_partida()   # se continúa una vez; vuelve a guardarse cada minuto y al salir


static func _bonos_armero(p: Node2D) -> Dictionary:   # 1.0.9
	var r := {}
	for k in load("res://scripts/juego/objetos.gd").BONOS_ARMERO:
		if int(p.get_meta("bono_" + k, 0)) > 0:
			r[k] = int(p.get_meta("bono_" + k))
	return r
