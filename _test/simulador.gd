extends SceneTree
const Comun := preload("res://_test/bot_comun.gd")
## Simulador de balance: juega varias partidas con el bot (sin ser inmortal) y resume victorias, minuto de muerte,
## duración de cada jefe y nivel final. Uso: -- [partidas=4] [minutos=36] [clave=valor de balance...] (p. ej. survivor.vida_jefes=2.5)
func _initialize():
	await process_frame
	var D = root.get_node("Datos")
	D.sin_guardar = true
	var args := OS.get_cmdline_user_args()
	for a in args:   # 0.8: region=fell | wastes | barrenSea (por defecto, el Imperium)
		if str(a).begins_with("region="):
			root.get_node("Datos").region = str(a).substr(7)
		if str(a).begins_with("dif="):   # 0.10.3: dificultad 1..5
			D.dificultad = int(str(a).substr(4))
	var semilla := 1000
	for a in args:
		if str(a).begins_with("semilla="):
			semilla = int(str(a).substr(8))
	var partidas := int(args[0]) if args.size() > 0 else 4
	var minutos := float(args[1]) if args.size() > 1 else 36.0
	for a in args:
		if "=" in a and "." in a.split("=")[0]:
			var k: PackedStringArray = a.split("=")[0].split(".")
			D.balance[k[0]][k[1]] = float(a.split("=")[1])
			print("balance %s = %s" % [a.split("=")[0], a.split("=")[1]])
	var res: Array = []
	for n in partidas:
		seed(semilla + n)
		var r := await _partida(minutos)
		res.append(r)
		print("partida %d: %s" % [n + 1, r])
	var gan := res.filter(func(r): return r.victoria).size()
	var muertes := res.filter(func(r): return r.muerto).map(func(r): return r.tiempo / 60.0)
	var jefes := {}
	for r in res:
		for k in r.jefes:
			if r.jefes[k] >= 0:
				jefes[k] = jefes.get(k, []) + [r.jefes[k]]
	print("RESUMEN partidas=%d victorias=%d muertes_min=%s nivel_medio=%.0f" % [partidas, gan, str(muertes.map(func(x): return snappedf(x, 0.1))), res.map(func(r): return r.nivel).reduce(func(a, b): return a + b, 0) / float(partidas)])
	for k in jefes:
		var l: Array = jefes[k]
		print("JEFE %s: media %.0fs (%s)" % [k, l.reduce(func(a, b): return a + b, 0.0) / l.size(), str(l.map(func(x): return int(x)))])
	quit()

func _partida(minutos: float) -> Dictionary:
	var p: Node2D = load("res://escenas/partida.tscn").instantiate()
	root.add_child(p)
	await process_frame
	var i := 0
	var aparece := {}
	var dura := {}
	while p.tiempo < minutos * 60.0 and not p.terminada:
		i += 1
		Comun.turno(p)
		var cerca = p.enemigo_cercano(p.jugador.position, 220)
		var dir := Vector2(cos(i * 0.004), sin(i * 0.004))
		if cerca:
			dir = (dir + (p.jugador.position - cerca.position).normalized() * 1.5).normalized()
		for b in p.balas_enemigas:
			if not b.bomba and b.pos.distance_to(p.jugador.position) < 120 and randf() < 0.5:
				dir = (dir + b.vel.normalized().orthogonal()).normalized()
				break
		p.entrada_tactil = Comun.rumbo(p, dir)
		p._process(1.0 / 30.0)
		for e in p.enemigos:
			if e.jefe and e.vivo and not aparece.has(str(e.d.nombre)):
				aparece[str(e.d.nombre)] = p.tiempo
		for k in aparece:
			if not dura.has(k):
				var vivo := false
				for e in p.enemigos:
					if e.jefe and e.vivo and str(e.d.nombre) == k:
						vivo = true
				if not vivo:
					dura[k] = p.tiempo - aparece[k]
		if i % 300 == 0:
			await process_frame
	var r := {"victoria": p.victoria, "muerto": not p.jugador.vivo, "tiempo": int(p.tiempo), "nivel": p.nivel, "bajas": p.bajas, "jefes": {}}
	for k in aparece:
		r.jefes[k] = dura.get(k, -1.0)
	p.queue_free()
	await process_frame
	return r
