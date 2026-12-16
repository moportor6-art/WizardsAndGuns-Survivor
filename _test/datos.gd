extends SceneTree
## Comprueba los datos sacados del cliente: balas, armas, enemigos, textos en español y sprites.
func _initialize():
	await process_frame
	var D = root.get_node("Datos")
	var fallos := 0
	var fams: Dictionary = D.mejoras.familias
	var n := 0
	for f in fams:
		for i in range(1, D.nivel_max(f) + 1):
			var id: String = D.id_bala(f, i)
			if not D.balas.has(id): print("FALTA bala ", id); fallos += 1; continue
			n += 1
			if D.icono_bala(id) == null: print("FALTA icono ", id); fallos += 1
			if str(D.balas[id].nombre).begins_with("Name/"): print("SIN TEXTO ", id); fallos += 1
	print("balas jugables: ", n)
	if n < 20: fallos += 1
	for k in range(1, 6):
		if not D.armas.has(D.id_pistola(k)) or (k > 1 and D.id_pistola(k) == "pistol-1-crafted"): print("FALTA pistola ", k); fallos += 1
	for e in D.enemigos:
		var d: Dictionary = D.enemigos[e]
		for a in ["idle"]:
			if D.hoja(str(d.sprite), a).is_empty() and D.hoja(str(d.sprite), "mover").is_empty(): print("SIN SPRITE ", e); fallos += 1
		if int(d.vida) <= 0: print("SIN VIDA ", e); fallos += 1
	for j in D.jefes:
		if D.hoja(str(j.sprite), "mover").is_empty() and D.hoja(str(j.sprite), "idle").is_empty(): print("SIN SPRITE jefe ", j.nombre); fallos += 1
	if D.hoja("gunmancer", "mover_atras").is_empty(): fallos += 1
	for k in D.mejoras.pasivas:
		if D.textura("res://assets/iconos/pasivas/%s.png" % k) == null: print("SIN ICONO ", k); fallos += 1
	# todas las tarjetas de mejora se pueden describir
	var M = load("res://scripts/ui/mejora.gd")
	for op in [{"tipo": "bala", "id": "fire-1"}, {"tipo": "subir", "id": "fire-1", "nuevo": "fire-2"}, {"tipo": "recamara"}, {"tipo": "arma", "nivel": 3}, {"tipo": "pasiva", "id": "regen", "actual": 0}, {"tipo": "curar"}]:
		var r: Dictionary = M.describir(op)
		if str(r.nombre) == "": print("SIN DESCRIPCIÓN ", op); fallos += 1
	print("DATOS ", "OK" if fallos == 0 else "FALLOS %d" % fallos)
	quit()
