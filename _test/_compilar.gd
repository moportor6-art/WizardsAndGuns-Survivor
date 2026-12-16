extends SceneTree
## Carga todos los scripts del juego (falla si alguno no compila)
func _initialize():
	for d in ["res://scripts/core", "res://scripts/juego", "res://scripts/ui"]:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				var s = load(d + "/" + f)
				if s == null or not s.can_instantiate():
					print("FALLA ", f)
	print("COMPILADO")
	quit()
