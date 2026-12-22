extends RefCounted
## 0.14 / 0.15: la Torre del original como campamento entre partidas (datos en data/torre.json, tools/torre_14.py).
## Todo se guarda en progreso["torre"]:
##   recursos {id: n} · conocidas {armas, balas, polvoras, encantamientos, pociones} (lo que ya encontraste jugando)
##   almacen {pociones: {id: n}, polvoras: {id: n}} (lo preparado en el caldero y el mortero)
##   baul [{id, n}] (pociones guardadas al acabar) · cosidos [encantamientos] · carga {arma, bala, encantamientos}
##   escaneado {clave: {tipo, nombre}} · stats {...} · edificios {id: nivel} · deco {huecos: [], tengo: []}
##   logros {id: true} · tienda {id: n}
## La partida llama a: aplicar_inicio, botin_enemigo, botin_objeto, botin_evento, paso_escaneo y fin_partida.

const CLAVE := "torre"

static func D() -> Dictionary:
	if not Engine.has_meta("torre_datos"):
		var f := FileAccess.open("res://data/torre.json", FileAccess.READ)
		Engine.set_meta("torre_datos", JSON.parse_string(f.get_as_text()) if f else {})
	return Engine.get_meta("torre_datos")

static func t() -> Dictionary:
	var p: Dictionary = Datos.progreso
	if not p.get(CLAVE) is Dictionary:
		p[CLAVE] = {}
	var x: Dictionary = p[CLAVE]
	for k in ["recursos", "escaneado", "stats", "edificios", "logros", "tienda", "almacen", "conocidas", "carga", "deco"]:
		if not x.get(k) is Dictionary:
			x[k] = {}
	for k in ["baul", "cosidos"]:
		if not x.get(k) is Array:
			x[k] = []
	for k in ["pociones", "polvoras"]:
		if not x.almacen.get(k) is Dictionary:
			x.almacen[k] = {}
	for k in ["armas", "balas", "polvoras", "encantamientos", "pociones"]:
		if not x.conocidas.get(k) is Array:
			x.conocidas[k] = []
	if not x.deco.get("huecos") is Array:
		x.deco["huecos"] = []
	if not x.deco.get("tengo") is Array:
		x.deco["tengo"] = []
	while x.deco.huecos.size() < int(D().get("deco_huecos", 8)):
		x.deco.huecos.append("")
	return x

static func guardar() -> void:
	Datos.guardar_progreso()

# ---------------------------------------------------------------- recursos
static func nombre_recurso(id: String) -> String:
	return str(D().recursos.get(id, {}).get("nombre", id))

static func icono_recurso(id: String) -> Texture2D:
	if id == "arcana":
		return load("res://scripts/ui/estilo.gd").tex("arcana")
	return Datos.textura(str(D().recursos.get(id, {}).get("icono", "")))

static func cantidad(id: String) -> int:
	if id == "arcana":
		return int(Datos.progreso.get("arcana", 0))
	return int(t().recursos.get(id, 0))

static func sumar(d: Dictionary) -> void:
	var r: Dictionary = t().recursos
	var total := 0
	for k in d:
		if k == "arcana":
			Datos.ganar_arcana(int(d[k]))
			continue
		r[k] = int(r.get(k, 0)) + int(d[k])
		total += int(d[k])
	sumar_stat("recursos", total)

static func puede_pagar(coste: Dictionary) -> bool:
	for k in coste:
		if cantidad(k) < int(coste[k]):
			return false
	return true

static func pagar(coste: Dictionary) -> bool:
	if not puede_pagar(coste):
		return false
	for k in coste:
		if k == "arcana":
			Datos.progreso["arcana"] = int(Datos.progreso.get("arcana", 0)) - int(coste[k])
		else:
			t().recursos[k] = int(t().recursos.get(k, 0)) - int(coste[k])
	return true

static func texto_coste(coste: Dictionary) -> String:
	var l: Array = []
	for k in coste:
		l.append("%d %s" % [int(coste[k]), "arcana" if k == "arcana" else nombre_recurso(k)])
	return ", ".join(l)

# ---------------------------------------------------------------- lo que ya conoces (se apunta jugando)
static func conocer(tipo: String, id: String) -> void:
	if id == "":
		return
	var l: Array = t().conocidas[tipo]
	if not id in l:
		l.append(id)

static func conocidas(tipo: String) -> Array:
	return t().conocidas[tipo]

## Recoge lo que lleva el jugador para apuntarlo como conocido (al acabar la partida)
static func apuntar_conocidas(j) -> void:
	for a in j.armas:
		conocer("armas", str(a.familia))
		for c in a.recamaras:
			if str(c.bala) != "":
				conocer("balas", Datos.familia_de(str(c.bala)))
			for pid in c.get("polvoras", []):
				conocer("polvoras", Datos.familia_polvora(str(pid)))
	for it in j.mochila:
		conocer("balas" if str(it.tipo) == "bala" else "polvoras", Datos.familia_de(str(it.id)) if str(it.tipo) == "bala" else Datos.familia_polvora(str(it.id)))
	for r in j.equipo:
		conocer("encantamientos", str(j.equipo[r]))
	for pc in j.pociones:
		conocer("pociones", str(pc.id))

# ---------------------------------------------------------------- estaciones
static func coste_pocion(id: String) -> Dictionary:
	return D().pociones.get(id, {})

static func coste_polvora(familia: String) -> Dictionary:
	for par in D().polvoras:
		if str(par[0]) == "" or str(par[0]) in familia:
			return par[1]
	return {"hierro": 2}

static func coste_coser(eid: String) -> Dictionary:
	var c: Dictionary = D().coser.base.duplicate()
	if Datos.valor_encantamiento(eid) > float(D().coser.get("valor_caro", 50)):
		for k in D().coser.caro:
			c[k] = int(c.get(k, 0)) + int(D().coser.caro[k])
	return c

static func capacidad_almacen() -> int:
	return int(D().baul.get("almacen", 6)) + int(bono_edificio("baul"))

static func capacidad_baul() -> int:
	return int(D().baul.get("pociones", 3)) + int(bono_edificio("baul"))

static func _cuenta(d: Dictionary) -> int:
	var n := 0
	for k in d:
		n += int(d[k])
	return n

static func preparar_pocion(id: String) -> bool:
	var al: Dictionary = t().almacen.pociones
	if _cuenta(al) >= capacidad_almacen() or not pagar(coste_pocion(id)):
		return false
	al[id] = int(al.get(id, 0)) + 1
	sumar_stat("pociones_hechas", 1)
	Sonido.efecto("t_pocion", -6)   # 0.23.2
	guardar()
	return true

static func moler_polvora(familia: String) -> bool:
	var pid := Datos.id_polvora(familia, 1)
	var al: Dictionary = t().almacen.polvoras
	if pid == "" or _cuenta(al) >= capacidad_almacen() or not pagar(coste_polvora(familia)):
		return false
	al[pid] = int(al.get(pid, 0)) + 1
	sumar_stat("polvoras_hechas", 1)
	guardar()
	return true

static func coser(eid: String) -> bool:
	if eid in t().cosidos or not pagar(coste_coser(eid)):
		return false
	t().cosidos.append(eid)
	Sonido.efecto("t_coser", -6)   # 0.23.2
	guardar()
	return true

static func max_encantamientos_inicio() -> int:
	return int(D().inicio.get("encantamientos", 1)) + int(bono_edificio("encantamientos"))

static func max_pociones_inicio() -> int:
	return int(D().inicio.get("pociones", 1)) + int(t().tienda.get("cinturon", 0))

static func max_polvoras_inicio() -> int:
	return int(D().inicio.get("polvoras", 1)) + int(t().tienda.get("polvorin", 0))

## La carga elegida en la Mesa de carga (con valores por defecto válidos)
static func carga() -> Dictionary:
	var c: Dictionary = t().carga
	if not c.has("arma"): c["arma"] = "pistol"
	if not c.has("bala"): c["bala"] = ""
	if not c.get("encantamientos") is Array: c["encantamientos"] = []
	c.encantamientos = c.encantamientos.filter(func(e): return e in t().cosidos).slice(0, max_encantamientos_inicio())
	return c

# ---------------------------------------------------------------- inicio de partida
## Arma y bala iniciales, recámaras de la Armería, pólvoras del almacén, encantamientos cosidos y pociones
## (primero las del baúl, luego las preparadas), y los bonos de los edificios y la decoración.
static func aplicar_inicio(p: Node2D) -> void:
	if Datos.sin_guardar and not Engine.has_meta("torre_prueba"):
		return
	var j = p.jugador
	var c := carga()
	var a0 = j.armas[0]
	var fam := str(c.arma)
	var gm: bool = str(j.get("personaje")) in ["gunmancer", "<null>"]   # 1.0.12: los crossover traen su arma y su tambor
	if gm and fam != "pistol" and fam in conocidas("armas") and Datos.familias_armas.has(fam):
		var rec: Array = a0.recamaras
		a0.iniciar(fam, 1)
		a0.recamaras = rec.slice(0, a0.max_recamaras)
	var bfam := str(c.bala)
	if gm and bfam != "" and bfam in conocidas("balas"):
		var bid := Datos.id_bala(bfam, 1)
		if Datos.balas.has(bid):
			a0.recamaras[0].bala = bid
	for i in int(bono_edificio("recamaras")):
		if a0.recamaras.size() < a0.max_recamaras:
			a0.recamaras.append({"bala": "", "polvoras": []})
	# pólvoras del almacén (se gastan)
	var al: Dictionary = t().almacen.polvoras
	var puestas := 0
	for pid in al.keys():
		while int(al[pid]) > 0 and puestas < max_polvoras_inicio():
			var cam: Dictionary = a0.recamaras[mini(puestas, a0.recamaras.size() - 1)]
			if cam.polvoras.size() >= 2:
				break
			cam.polvoras.append(pid)
			al[pid] = int(al[pid]) - 1
			puestas += 1
		if int(al[pid]) <= 0:
			al.erase(pid)
	# encantamientos cosidos
	for eid in c.encantamientos:
		j.equipar(str(eid))
	# pociones: el baúl primero, luego el almacén
	var quedan: int = max_pociones_inicio()
	for it in t().baul:
		j.anadir_pocion(str(it.id), int(it.get("n", 1)))
	t().baul.clear()
	quedan = max_pociones_inicio()
	var ap: Dictionary = t().almacen.pociones
	for pid in ap.keys():
		while int(ap[pid]) > 0 and quedan > 0:
			if not j.anadir_pocion(str(pid), 1):
				break
			ap[pid] = int(ap[pid]) - 1
			quedan -= 1
		if int(ap[pid]) <= 0:
			ap.erase(pid)
	# bonos de los edificios y la decoración
	j.torre_bono = bonos_partida()
	j.recalcular_bonos()
	j.vida = j.vida_max
	p.resurrecciones = int(bono_edificio("resurreccion"))
	j.auto_cargar()
	guardar()

static func bonos_partida() -> Dictionary:
	var deco := float(D().get("deco_bono", 0.005)) * deco_puestas()
	var r := {"vida_pct": bono_edificio("vida"), "experiencia": bono_edificio("experiencia") + deco, "oro": bono_edificio("oro") + deco}
	# 0.22 / 0.22.1: escuelas de libros completas y páginas del Grimorio
	for extra in [load("res://scripts/core/libros.gd").bonos(), load("res://scripts/core/grimorio.gd").bonos(), load("res://scripts/core/armeria.gd").bonos_gunmancer()]:   # 1.0.9: Gunmancer de la Armería
		for k in extra:
			r[k] = float(r.get(k, 0.0)) + float(extra[k])
	return r

# ---------------------------------------------------------------- botín de la partida
static func _recurso_de(id_enemigo: String) -> String:
	for par in D().fuentes:
		if str(par[0]) in id_enemigo:
			return str(par[1])
	return str(D().region_defecto.get(Datos.region, "hierro"))

static func _dar(p: Node2D, pos: Vector2, id: String, n: int) -> void:
	if n <= 0:
		return
	var r: Dictionary = p.recursos_partida
	r[id] = int(r.get(id, 0)) + n
	if bool(Opciones.v.get("numeros", true)) and p.numeros.size() < 80:
		p.numeros.append([pos + Vector2(0, -40), "+%d %s" % [n, nombre_recurso(id)], 1.1, Color(0.75, 1.0, 0.7)])

static func botin_enemigo(p: Node2D, e) -> void:
	var d := D()
	if e.jefe:
		_dar(p, e.position, _recurso_de(str(e.id)), int(d.get("jefe_recursos", 6)))
		_dar(p, e.position + Vector2(0, -20), "caos", int(d.get("jefe_caos", 2)))
		_dar(p, e.position + Vector2(0, -40), "vitae", 2)
		return
	var rng: RandomNumberGenerator = p._rng
	if e.elite:
		_dar(p, e.position, _recurso_de(str(e.id)), int(d.get("elite_recursos", 2)))
		if rng.randf() < 0.3:
			_dar(p, e.position + Vector2(0, -20), "caos", 1)
	elif rng.randf() < float(d.get("prob_recurso", 0.05)):
		_dar(p, e.position, _recurso_de(str(e.id)), 1)
	if rng.randf() < float(d.get("prob_vitae", 0.015)):
		_dar(p, e.position + Vector2(0, -20), "vitae", 1)

static func botin_objeto(p: Node2D, nombre: String, pos: Vector2) -> void:
	for par in D().objetos_mapa:
		if str(par[0]) in nombre.to_lower():
			_dar(p, pos, str(par[1]), 2 + p._rng.randi_range(0, 2))
			return

static func botin_evento(p: Node2D, pos: Vector2) -> void:
	_dar(p, pos, "caos", int(D().get("evento_caos", 1)))

# ---------------------------------------------------------------- escáner
## El Gunmancer escanea solo lo que tiene cerca y aún no conoce: enemigos, jefes y objetos del mapa.
## Hay que quedarse cerca 1,5 s; da arcana al acabar la partida y lo apunta en el Escáner de la Torre.
static func nombre_objeto(n: String) -> String:
	var partes := n.split("-")
	if partes.size() > 1 and partes[0] in ["imperium", "fell", "wastes", "barrenSea", "randomizer", "chaosRift"]:
		partes.remove_at(0)
	return " ".join(partes).capitalize()

static func paso_escaneo(p: Node2D, dt: float) -> void:
	var cfg: Dictionary = D().escaneo
	var esc: Dictionary = t().escaneado
	var jp: Vector2 = p.jugador.position
	var obj: Dictionary = p.escaneo
	# el objetivo actual sigue valiendo?
	if not obj.is_empty():
		var sigue := not esc.has(str(obj.clave)) and jp.distance_to(_pos_objetivo(obj)) < float(obj.radio) * 1.15
		if obj.has("nodo") and not (is_instance_valid(obj.nodo) and obj.nodo.vivo):
			sigue = false
		if not sigue:
			obj.clear()
	if obj.is_empty():
		var mejor := float(cfg.radio_enemigo)
		for e in p.vecinos(jp, float(cfg.radio_enemigo)):
			if e.vivo and not esc.has("enemigo:" + str(e.id)):
				var dd: float = jp.distance_to(e.position)
				if dd < mejor:
					mejor = dd
					obj.merge({"clave": "enemigo:" + str(e.id), "tipo": "jefe" if e.jefe else "enemigo", "nombre": str(e.d.get("nombre", e.id)), "nodo": e, "radio": cfg.radio_enemigo, "t": 0.0}, true)
		if obj.is_empty() and Engine.get_process_frames() % 4 == 0:   # los objetos, solo en el trozo del jugador y sus vecinos
			mejor = float(cfg.radio_objeto)
			var tl: Vector2i = p.mapa.tile_de(jp)
			var ch := Vector2i(floori(float(tl.x) / p.mapa.CHUNK), floori(float(tl.y) / p.mapa.CHUNK))
			for c in [ch, ch + Vector2i(1, 0), ch + Vector2i(-1, 0), ch + Vector2i(0, 1), ch + Vector2i(0, -1), ch + Vector2i(1, 1), ch + Vector2i(-1, -1), ch + Vector2i(1, -1), ch + Vector2i(-1, 1)]:
				if not p.mapa._cargados.has(c):
					continue
				for it in p.mapa._cargados[c].get("escan", []):
					if not esc.has("objeto:" + str(it[1])):
						var dd: float = jp.distance_to(it[0])
						if dd < mejor:
							mejor = dd
							obj.merge({"clave": "objeto:" + str(it[1]), "tipo": "objeto", "nombre": nombre_objeto(str(it[1])), "pos": it[0], "radio": cfg.radio_objeto, "t": 0.0}, true)
	if obj.is_empty():
		return
	obj.t = float(obj.t) + dt
	if float(obj.t) >= float(cfg.seg) * (1.0 - float(load("res://scripts/core/historia.gd").bono("escaneo"))):   # 0.20.1: cañón de mobiliario de Hilda
		var tipo := str(obj.tipo)
		esc[str(obj.clave)] = {"tipo": tipo, "nombre": str(obj.nombre)}
		var ar := int(cfg.get("arcana_" + tipo, 3)) * (1.0 + bono_edificio("escaneo"))
		p.ev_mapa.arcana += int(round(ar))
		p.escaneos_partida.append(str(obj.clave))
		sumar_stat("escaneos", 1)
		p.hud.aviso("Escaneado: %s (+%d arcana)" % [str(obj.nombre), int(round(ar))])
		Sonido.efecto("clic", -6)
		obj.clear()

static func _pos_objetivo(obj: Dictionary) -> Vector2:
	if obj.has("nodo") and is_instance_valid(obj.nodo):
		return obj.nodo.position
	return obj.get("pos", Vector2.ZERO)

## Para dibujar: [posición, fracción] o vacío
static func dibujo_escaneo(p: Node2D) -> Array:
	var obj: Dictionary = p.escaneo
	if obj.is_empty():
		return []
	return [_pos_objetivo(obj), clampf(float(obj.t) / float(D().escaneo.seg), 0.0, 1.0)]

# ---------------------------------------------------------------- fin de partida
static func fin_partida(p: Node2D) -> void:
	if Datos.sin_guardar and not Engine.has_meta("torre_prueba"):
		return
	sumar(p.recursos_partida)
	apuntar_conocidas(p.jugador)
	sumar_stat("bajas", p.bajas)
	sumar_stat("jefes", p.jefes_vencidos)
	poner_max("nivel_max", p.nivel)
	if p.victoria:
		poner_max("region_" + Datos.region, 1)
		poner_max("mejor_dificultad", Datos.dificultad)
	guardar()

## Al terminar: guardar en el baúl lo que quepa (el resto se vende) o venderlo todo
static func guardar_en_baul(p: Node2D) -> Array:
	var guardadas: Array = []
	var cap := capacidad_baul()
	for pc in p.jugador.pociones:
		var n := mini(int(pc.n), cap - guardadas.size())
		if n > 0:
			t().baul.append({"id": str(pc.id), "n": n})
			for i in n: guardadas.append(str(pc.id))
	var vendidas := 0
	for pc in p.jugador.pociones:
		vendidas += int(pc.n)
	vendidas -= guardadas.size()
	var ar := vendidas * int(D().venta.pocion)
	if ar > 0:
		Datos.ganar_arcana(ar)
	p.jugador.pociones.clear()
	guardar()
	return [guardadas.size(), ar]

static func vender_todo(p: Node2D) -> int:
	var n := 0
	for pc in p.jugador.pociones:
		n += int(pc.n)
	var ar: int = n * int(D().venta.pocion) + mini(int(p.oro) / int(D().venta.oro_por_arcana), int(D().venta.oro_max))
	p.jugador.pociones.clear()
	Datos.ganar_arcana(ar)
	guardar()
	return ar

# ---------------------------------------------------------------- estadísticas (para los logros)
static func stat(k: String) -> int:
	match k:
		"partidas": return int(Datos.progreso.get("partidas", 0))
		"victorias": return int(Datos.progreso.get("victorias", 0))
		"arcana_total": return int(Datos.progreso.get("arcana_total", 0))
		"deco_puestas": return deco_puestas()
		"edificios_max": return 1 if edificios_al_maximo() else 0
	return int(t().stats.get(k, 0))

static func sumar_stat(k: String, n: int) -> void:
	if n != 0:
		t().stats[k] = int(t().stats.get(k, 0)) + n

static func poner_max(k: String, n: int) -> void:
	t().stats[k] = maxi(int(t().stats.get(k, 0)), n)

# ---------------------------------------------------------------- 0.15: edificios, decoración, logros y tienda
static func nivel_edificio(id: String) -> int:
	return int(t().edificios.get(id, 0))

static func coste_edificio(id: String) -> Dictionary:
	var e: Dictionary = D().edificios.get(id, {})
	var n := nivel_edificio(id) + 1
	var c := {}
	for k in e.get("coste", {}):
		c[k] = int(e.coste[k]) * n
	return c

static func construir(id: String) -> bool:
	var e: Dictionary = D().edificios.get(id, {})
	if e.is_empty() or nivel_edificio(id) >= int(e.max) or not pagar(coste_edificio(id)):
		return false
	t().edificios[id] = nivel_edificio(id) + 1
	sumar_stat("edificios", 1)
	Sonido.efecto("t_construir" if randf() < 0.5 else "t_construir2", -4)   # 0.23.2
	guardar()
	return true

static func bono_edificio(bono: String) -> float:
	var r := 0.0
	for id in D().get("edificios", {}):
		var e: Dictionary = D().edificios[id]
		if str(e.bono) == bono:
			r += float(e.por_nivel) * nivel_edificio(id)
	return r

static func edificios_al_maximo() -> bool:
	for id in D().get("edificios", {}):
		if nivel_edificio(id) < int(D().edificios[id].max):
			return false
	return true

static func deco_info(id: String) -> Dictionary:
	for d in D().get("deco", []):
		if str(d.id) == id:
			return d
	return {}

static func deco_puestas() -> int:
	return t().deco.huecos.filter(func(x): return str(x) != "").size()

static func tiene_deco(id: String) -> bool:
	return id in t().deco.tengo

static func poner_deco(hueco: int, id: String) -> void:
	var h: Array = t().deco.huecos
	if hueco < 0 or hueco >= h.size() or (id != "" and not tiene_deco(id)):
		return
	if id != "":
		for i in h.size():
			if str(h[i]) == id:
				h[i] = ""
	h[hueco] = id
	guardar()

static func comprar(item: Dictionary) -> bool:
	var tid := str(item.id)
	if item.has("sprite"):   # decoración
		if tiene_deco(tid) or int(item.get("precio", 0)) <= 0 or not pagar({"arcana": int(item.precio)}):
			return false
		t().deco.tengo.append(tid)
	else:
		var n := int(t().tienda.get(tid, 0))
		if item.has("max") and n >= int(item.max):
			return false
		if not pagar({"arcana": int(item.precio)}):
			return false
		t().tienda[tid] = n + 1
		if item.has("recursos"):
			sumar(item.recursos)
	guardar()
	return true

static func logro_hecho(id: String) -> bool:
	return bool(t().logros.get(id, false))

## Comprueba los logros y da sus premios. Devuelve los nombres de los conseguidos ahora.
static func revisar_logros() -> Array:
	var nuevos: Array = []
	for l in D().get("logros", []):
		if logro_hecho(str(l.id)) or stat(str(l.stat)) < int(l.cantidad):
			continue
		t().logros[str(l.id)] = true
		var pr: Dictionary = l.premio
		if pr.has("arcana"):
			Datos.ganar_arcana(int(pr.arcana))
		if pr.has("recursos"):
			sumar(pr.recursos)
		if pr.has("deco") and not tiene_deco(str(pr.deco)):
			t().deco.tengo.append(str(pr.deco))
		nuevos.append(str(l.nombre))
	if not nuevos.is_empty():
		guardar()
	return nuevos

static func texto_premio(pr: Dictionary) -> String:
	var l: Array = []
	if pr.has("arcana"): l.append("%d arcana" % int(pr.arcana))
	if pr.has("recursos"): l.append(texto_coste(pr.recursos))
	if pr.has("deco"): l.append("decoración: " + str(deco_info(str(pr.deco)).get("nombre", pr.deco)))
	return ", ".join(l)
