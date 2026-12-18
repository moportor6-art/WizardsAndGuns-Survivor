extends RefCounted
## 1.0.4: guía de misión y materiales (Mod Plus, al estilo de Lineage 2).
## - Diario guiado: la primera misión sin cumplir (en el orden del original) y su paso, explicado.
## - Materiales clave en orden: lo que pide el encargo aceptado, luego lo que falta para el próximo edificio de la Torre.
## - Objetivo del halo: el del paso de la misión si está en este mapa; si no, el material elegido (se cambia tocando el panel).
## - «Ir solo»: sin joystick, el Gunmancer camina al objetivo y se para a pelear si lo rodean.
## Opciones: "guia" (halo, flecha, columna y minimapa), "guia_ir_solo".

const H := preload("res://scripts/core/historia.gd")
const T := preload("res://scripts/core/torre.gd")

## Jinete de cada misión -> región donde es el jefe final
const JINETE_REGION := {"isa": "imperium", "orion": "fell", "kolanna": "wastes", "talia": "barrenSea"}
const NOMBRE_REGION := {"imperium": "el Imperium", "fell": "la Ciénaga", "wastes": "los Yermos", "barrenSea": "el Mar Yermo"}

var p: Node2D
var eleccion := 0            # 0 = misión; 1.. = material n
var manual := false          # el jugador eligió el objetivo tocando el panel
var mision_txt := ""         # «Misión: paso»
var instruccion := ""        # qué hacer exactamente
var materiales: Array = []   # [[id, tengo, pide, motivo]]
var objetivo := Vector2.INF  # a dónde apunta el halo
var objetivo_txt := ""
var fuente_txt := ""        # de dónde sale el material elegido
var _t := 0.0

func _init(partida: Node2D) -> void:
	p = partida

static func activa() -> bool:
	return bool(Opciones.v.get("guia", false))

static func ir_solo_activo() -> bool:
	return activa() and bool(Opciones.v.get("guia_ir_solo", false))

func paso(dt: float) -> void:
	if not activa():
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.4
	_mision()
	materiales = materiales_necesarios()
	_elegir_objetivo()

## Toque en el panel: misión -> material 1 -> material 2 -> ... -> misión
func cambiar() -> void:
	eleccion = (eleccion + 1) % (materiales.size() + 1)
	manual = eleccion != 0
	_t = 0.0
	paso(0.0)
	if p.hud:
		p.hud.aviso("Guía: " + (objetivo_txt if objetivo_txt != "" else "sin objetivo en este mapa"))

# ---------------------------------------------------------------- misiones
func _mision() -> void:
	mision_txt = ""
	instruccion = ""
	for m in H.misiones():
		if bool(H.t().misiones.get(str(m.id), false)):
			continue
		var i := H.pasos_hechos(m)
		if i >= m.pasos.size():
			continue
		var pz: Dictionary = m.pasos[i]
		mision_txt = "%s: %s" % [str(m.nombre), str(pz.texto)]
		instruccion = explicar(str(pz.cond))
		return

## Qué hacer exactamente para cumplir una condición de misión
func explicar(cond: String) -> String:
	var c := cond.split(":")
	match c[0]:
		"stat":
			match c[1]:
				"partidas": return "Termina esta partida (ganando o perdiendo): se cumple al acabar."
				"escaneos": return "Quédate cerca de enemigos y edificios que no conozcas: el escáner los registra solo (%d/%s)." % [T.stat("escaneos"), c[2]]
				"edificios": return "Vuelve a la Torre y construye un edificio."
				"pruebas_canjeadas": return "Completa un cartel de «Se busca» del mapa y recoge la prueba."
			return "Avanza: %s." % c[1]
		"visto":
			var quien: String = c[1].split("-")[0].to_lower()
			quien = {"cryptomancer": "criptomante", "gunsmith": "armero", "bard": "bardo"}.get(quien, quien)
			return "Vuelve a la Torre y habla con %s." % H.nombre(quien).split(",")[0]
		"jinete":
			var reg: String = JINETE_REGION.get(c[1], "")
			return ("Mata al jefe final de %s (minuto 30)." % NOMBRE_REGION.get(reg, reg)).replace("de el ", "del ") + (" Estás en su región." if reg == Datos.region else " Elige esa región.")
		"encantado":
			return "Carga una bala de Encanto y dispárasela a la Mecantadora cuando le quede poca vida."
		"vencido":
			return "Derrota al Dios exiliado en el Oculus."
		"alma":
			return "Derrota al Heraldo del caos (se invoca tras vencer a los cuatro Jinetes)."
		"edificio":
			return "Vuelve a la Torre y construye: %s." % str(T.D().edificios.get(c[1], {}).get("nombre", c[1]))
		"encargo":
			var en: Dictionary = H.encargo(c[1])
			var falta: Array = []
			for a in H.avance(en):
				if int(a[0]) < int(a[1]):
					falta.append("%s %d/%d" % [a[2], a[0], a[1]])
			if falta.is_empty():
				return "Ya lo tienes: entrégalo a %s." % H.nombre(str(en.get("npc", ""))).split(",")[0]
			return "Consigue " + ", ".join(falta) + " y llévalo a %s." % H.nombre(str(en.get("npc", ""))).split(",")[0]
	return ""

## Posición en este mapa del paso de la misión (INF si no está aquí)
func _pos_mision() -> Vector2:
	if p.jefe_actual != null and is_instance_valid(p.jefe_actual):
		return p.jefe_actual.position
	var nm = p.get("npc_mapa")
	if nm != null and nm.activo():
		return nm.pos
	if mision_txt.find("Escanea") >= 0 or instruccion.find("escáner") >= 0:
		return _enemigo_cercano("")
	for ev in p.mapa.eventos:
		if str(ev.tipo) == "recompensa" and ev.estado != "hecho" and instruccion.find("Se busca") >= 0:
			return ev.pos
	return Vector2.INF

# ---------------------------------------------------------------- materiales
func _tengo(id: String) -> int:
	return T.cantidad(id) + int(p.recursos_partida.get(id, 0))

## En orden: lo que pide la misión/encargo aceptado, luego lo que falta para el edificio más barato por subir
func materiales_necesarios() -> Array:
	var r: Array = []
	var vistos := {}
	for en in H.D().encargos:
		if not H.aceptado(str(en.id)) or H.hecho_encargo(str(en.id)):
			continue
		for rid in en.get("pide", {}).get("recursos", {}):
			if rid == "arcana" or vistos.has(rid):
				continue
			var pide := int(en.pide.recursos[rid])
			if _tengo(rid) < pide:
				vistos[rid] = true
				r.append([rid, _tengo(rid), pide, str(en.nombre)])
	var mejor := ""
	var mc := 1e9
	for bid in T.D().edificios:
		var b: Dictionary = T.D().edificios[bid]
		if T.nivel_edificio(bid) >= int(b.get("max", 1)):
			continue
		var c := 0.0
		for k in b.coste:
			c += float(b.coste[k])
		if c < mc:
			mc = c
			mejor = bid
	if mejor != "":
		var b: Dictionary = T.D().edificios[mejor]
		for rid in b.coste:
			if rid == "arcana" or vistos.has(rid):
				continue
			if _tengo(rid) < int(b.coste[rid]):
				vistos[rid] = true
				r.append([rid, _tengo(rid), int(b.coste[rid]), str(b.nombre)])
	# primero lo que se puede conseguir en esta región (sin perder el orden de prioridad)
	var aqui: Array = r.filter(func(x): return bool(fuentes(str(x[0]))[1]))
	var fuera: Array = r.filter(func(x): return not bool(fuentes(str(x[0]))[1]))
	return aqui + fuera

## Lo más cercano que da ese material: depósito del mapa, enemigo que lo suelta, falla (caos) o cualquier enemigo (vitae)
func pos_material(id: String) -> Vector2:
	var jp: Vector2 = p.jugador.position
	var mejor := Vector2.INF
	var md := 1e12
	for ev in p.mapa.eventos:
		if ev.estado == "hecho":
			continue
		var da := ""
		if str(ev.tipo) == "objeto_recurso":
			for par in T.D().objetos_mapa:
				if str(par[0]) in str(ev.get("nombre", "")).to_lower():
					da = str(par[1])
		elif str(ev.tipo) == "falla":
			da = "caos"
		if da == id and ev.pos.distance_squared_to(jp) < md:
			md = ev.pos.distance_squared_to(jp)
			mejor = ev.pos
	if mejor != Vector2.INF:
		return mejor
	if id == "caos" and p.jefe_actual != null and is_instance_valid(p.jefe_actual):
		return p.jefe_actual.position
	return _enemigo_cercano("" if id == "vitae" else id)

## De dónde sale un material en la región actual: [texto, se_puede_aquí]
func fuentes(id: String) -> Array:
	var reg := Datos.region
	var partes: Array = []
	for par in T.D().objetos_mapa:
		if str(par[1]) == id:
			for o in _nombres_objetos():
				if str(par[0]) in o.to_lower() and (o.begins_with(reg) or o.begins_with("randomizer-" + reg)):
					partes.append("depósitos del mapa")
					break
	var ene: Array = []
	var desde := 99.0
	for o in Datos.regiones.get(reg, {}).get("oleadas", []):
		for eid in o.get("tipos", {}):
			if T._recurso_de(str(eid)) == id:
				var nom := str(Datos.enemigos.get(eid, {}).get("nombre", eid)).to_lower()
				if not nom in ene:
					ene.append(nom)
				desde = minf(desde, float(o.get("desde", 0)))
	if not ene.is_empty():
		partes.append("%s (desde el minuto %d; 5 %%, élites siempre)" % [", ".join(ene.slice(0, 3)), int(desde)])
	match id:
		"vitae": partes.append("cualquier enemigo (poco) y los jefes")
		"caos": partes.append("las fallas del Caos y los jefes")
	var proc: Array = []
	for est in T.D().procesado:
		for rc in T.D().procesado[est].recetas:
			if (rc.get("da", {}) as Dictionary).has(id):
				proc.append("en el %s de la Torre con %s" % [str(T.D().procesado[est].nombre), T.texto_coste(rc.coste)])
	var txt := ""
	var aqui := not partes.is_empty()
	if aqui:
		txt = "Sale de " + "; ".join(partes) + "."
	else:
		var otras: Array = []
		for r in T.D().region_defecto:
			if r != reg and (str(T.D().region_defecto[r]) == id or _region_suelta(r, id)):
				otras.append(str(NOMBRE_REGION.get(r, r)))
		txt = "No sale en esta región" + (": búscalo en " + ", ".join(otras) + "." if not otras.is_empty() else ".")
	if not proc.is_empty():
		txt += " Se procesa " + " o ".join(proc) + "."
	return [txt, aqui]

func _region_suelta(reg: String, id: String) -> bool:
	for o in Datos.regiones.get(reg, {}).get("oleadas", []):
		for eid in o.get("tipos", {}):
			if T._recurso_de(str(eid)) == id:
				return true
	return false

static var _objs: Array = []
func _nombres_objetos() -> Array:
	if _objs.is_empty():
		var m: Dictionary = Datos._json("res://data/mapas.json")
		for k in m.get("objetos", {}):
			_objs.append(str(k))
	return _objs

func _enemigo_cercano(recurso: String) -> Vector2:
	var jp: Vector2 = p.jugador.position
	var mejor := Vector2.INF
	var md := 1e12
	for e in p.enemigos:
		if not e.vivo:
			continue
		if recurso != "" and T._recurso_de(str(e.id)) != recurso:
			continue
		var d: float = e.position.distance_squared_to(jp)
		if d < md:
			md = d
			mejor = e.position
	return mejor

func _elegir_objetivo() -> void:
	eleccion = clampi(eleccion, 0, materiales.size())
	objetivo = Vector2.INF
	objetivo_txt = ""
	fuente_txt = ""
	if eleccion == 0:
		objetivo = _pos_mision()
		if objetivo != Vector2.INF:
			objetivo_txt = mision_txt
			return
		if materiales.is_empty():
			return
	var m: Array = materiales[maxi(0, eleccion - 1)]
	objetivo = pos_material(str(m[0]))
	objetivo_txt = "%s %d/%d" % [T.nombre_recurso(str(m[0])), m[1], m[2]]
	fuente_txt = str(fuentes(str(m[0]))[0])
	if objetivo == Vector2.INF and not manual:
		# sin elección del jugador: el siguiente material que ahora sí tiene dónde ir
		for k in materiales.size():
			var m2: Array = materiales[k]
			var q := pos_material(str(m2[0]))
			if q != Vector2.INF:
				objetivo = q
				objetivo_txt = "%s %d/%d" % [T.nombre_recurso(str(m2[0])), m2[1], m2[2]]
				fuente_txt = "(%s aún no aparece) %s" % [T.nombre_recurso(str(m[0])), str(fuentes(str(m2[0]))[0])]
				return
	if objetivo == Vector2.INF:
		fuente_txt += " Ahora no hay ninguno cerca."

# ---------------------------------------------------------------- «Ir solo»
## Hacia dónde caminar sin joystick (ZERO: quedarse a pelear o sin objetivo)
func direccion_sola() -> Vector2:
	if not ir_solo_activo() or objetivo == Vector2.INF:
		return Vector2.ZERO
	var jp: Vector2 = p.jugador.position
	if jp.distance_to(objetivo) < 60.0 or p.vecinos(jp, 260.0).size() >= 8:
		return Vector2.ZERO
	return (objetivo - jp).normalized()

# ---------------------------------------------------------------- dibujo en el mundo
## Halo: anillos de luz que avanzan del Gunmancer al objetivo; columna de luz sobre el objetivo
func dibujar(c: CanvasItem) -> void:
	if not activa() or objetivo == Vector2.INF:
		return
	var jp: Vector2 = p.jugador.position
	var d := objetivo - jp
	var largo := d.length()
	if largo < 30.0:
		return
	var dir := d / largo
	var col := Color(1.0, 0.82, 0.35) if eleccion > 0 or p.jefe_actual == null else Color(1.0, 0.35, 0.3)
	var tramo := minf(largo, 520.0)
	var fase := fmod(p.tiempo * 140.0, 60.0)
	var k := 0.0
	while k < tramo:
		var q := jp + dir * (40.0 + k + fase)
		if (q - jp).length() > tramo:
			break
		var a := 0.75 * (1.0 - (k / tramo))
		c.draw_arc(q + Vector2(0, 8), 16.0, 0, TAU, 20, Color(col, a), 4.0)
		c.draw_circle(q + Vector2(0, 8), 4.0, Color(col, a))
		k += 60.0
	# columna de luz sobre el objetivo
	var pul := 0.6 + 0.3 * sin(p.tiempo * 4.0)
	c.draw_rect(Rect2(objetivo + Vector2(-9, -220), Vector2(18, 220)), Color(col, 0.18 * pul))
	c.draw_rect(Rect2(objetivo + Vector2(-3, -220), Vector2(6, 220)), Color(col, 0.35 * pul))
	c.draw_arc(objetivo, 26.0 + 6.0 * pul, 0, TAU, 28, Color(col, 0.7), 4.0)
