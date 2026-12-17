extends SceneTree
## 0.5: guardado seguro (temporal + .bak) y recuperación si el archivo se daña
func _initialize() -> void:
	await process_frame
	var D = root.get_node("Datos")
	var A: String = D.ARCHIVO
	var copia := {}
	for r in [A, A + ".bak"]:
		if FileAccess.file_exists(r):
			copia[r] = FileAccess.get_file_as_string(r)
	D.sin_guardar = false
	D.progreso.partidas = 41
	D.guardar_progreso()
	D.progreso.partidas = 42
	D.guardar_progreso()          # ahora .bak tiene 41 y el principal 42
	var f := FileAccess.open(A, FileAccess.WRITE)
	f.store_string("{\"partidas\": 4")   # guardado cortado a medias
	f.close()
	D.progreso.partidas = 0
	D._cargar_progreso()
	var ok: bool = int(D.progreso.partidas) == 41 and int(D.progreso.get("version_guardado", 0)) == D.VERSION_GUARDADO and not FileAccess.file_exists(A + ".tmp")
	print("recuperado partidas=", D.progreso.partidas, " version=", D.progreso.get("version_guardado"))
	for r in [A, A + ".bak"]:
		if copia.has(r):
			var g := FileAccess.open(r, FileAccess.WRITE)
			g.store_string(copia[r])
			g.close()
		elif FileAccess.file_exists(r):
			DirAccess.remove_absolute(r)
	print("GUARDADO ", "OK" if ok else "FALLA")
	quit()
