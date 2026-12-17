extends SceneTree
## Prueba manual (necesita las capas de prueba que hace tools/hacer_capa.py en /tmp/cp/a, b, c)
## 2.1.13: actualizaciones por capas. Uso: ... -- preparar <dir_pruebas> | comprobar | caliente <dir_pruebas>
func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var C = root.get_node("Datos").capas
	var A = root.get_node("Actualizador")
	match args[0]:
		"preparar":
			# base instalada (2.1.13) y manifiesto de la 2.1.15: deben bajar solo las 2 capas
			var d: String = args[1]
			DirAccess.copy_absolute(d + "/a/parche-2.1.13.pck", "user://actualizador/parche-2.1.13.pck")
			A.estado_guardado = {"activo": "parche-2.1.13.pck", "activo_version": "2.1.13", "base_apk": A.VERSION_APK, "nativo": A.huella_nativa(), "pendiente": false}
			A._guardar()
			C._borrar_capas()
			A.version_actual = "2.1.13"
			var m = JSON.parse_string(FileAccess.get_file_as_string(d + "/c/manifiesto.json"))
			m["nativo"] = A.huella_nativa()
			var tipo: String = C.evaluar(m)
			print("plan: ", tipo, " pasos ", C.plan.size(), " tamaño ", C.tam_plan)
			var res := []
			C.resultado.connect(func(t): res.append(t))
			C._nuevas = []
			for i in C.plan.size():
				var v: String = C.plan[i].c.version
				DirAccess.copy_absolute(d + ("/b/" if v == "2.1.14" else "/c/") + "capa-%s.pck" % v, C.DIR + "descarga.tmp")
				C._i = i
				C._modo = "capa"
				C._al_completar(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), PackedByteArray())
			print("resultado: ", res, " estado ", C._leer_estado().get("lista", []).size(), " capas")
			print("PREPARAR ", "OK" if tipo == "disponible" and C.plan.size() == 2 and C.tam_plan < 50000 and res.has("listo_reinicio") else "FALLA")
		"comprobar":
			var AM = load("res://scripts/juego/auto_mejoras.gd")
			var mult = root.get_node("Datos").balance.oro.get("mult_monedas")
			print("versión ", A.version_actual, " · perfil ", AM.PERFILES[1].nombre, " · mult_monedas ", mult, " · ", A.parche_cargado)
			print("COMPROBAR ", "OK" if A.version_actual == "2.1.15" and AM.PERFILES[1].nombre == "Equilibrado CAPA" and is_equal_approx(float(mult), 0.77) else "FALLA")
		"caliente":
			# solo la capa de datos: se aplica sin reiniciar
			var d: String = args[1]
			A.estado_guardado = {"activo": "parche-2.1.13.pck", "activo_version": "2.1.13", "base_apk": A.VERSION_APK, "nativo": A.huella_nativa(), "pendiente": false}
			A._guardar()
			C._borrar_capas()
			A.version_actual = "2.1.13"
			print("inicio ", root.get_node("Datos").balance.oro.get("mult_monedas"))
			var m = JSON.parse_string(FileAccess.get_file_as_string(d + "/b/manifiesto.json"))
			m["nativo"] = A.huella_nativa()
			print("plan: ", C.evaluar(m), " ", C.plan.size())
			var antes = root.get_node("Datos").balance.oro.get("mult_monedas")
			var res := []
			C.resultado.connect(func(t): res.append(t))
			DirAccess.copy_absolute(d + "/b/capa-2.1.14.pck", C.DIR + "descarga.tmp")
			C._i = 0; C._modo = "capa"; C._nuevas = []
			C._al_completar(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), PackedByteArray())
			for i in 20: await process_frame
			var despues = root.get_node("Datos").balance.oro.get("mult_monedas")
			print("resultado ", res, " mult antes ", antes, " después ", despues, " versión ", A.version_actual)
			print("CALIENTE ", "OK" if res.has("listo_caliente") and is_equal_approx(float(despues), 0.77) and A.version_actual == "2.1.14" else "FALLA")
	quit()
