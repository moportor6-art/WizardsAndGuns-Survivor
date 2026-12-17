extends SceneTree
## 0.10.1 (de MagicCraft 0.10.1): actualizaciones por capas. Lo lanza _test/capas.sh, que crea las capas de prueba
## con tools/hacer_capa.py en /tmp/cp/a (base 0.10.1), b (capa 0.10.2: un dato) y c (capa 0.10.3: código). Uso: ... -- preparar <dir_pruebas> | comprobar | caliente <dir_pruebas>
func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var C = root.get_node("Datos").capas
	var A = root.get_node("Actualizador")
	match args[0]:
		"limpiar":
			# deja solo la base 0.10.1 instalada (sin capas); "apk" quita también la base
			C._borrar_capas()
			if args.size() > 1 and args[1] == "apk":
				A.volver_a_apk()
			else:
				DirAccess.copy_absolute("/tmp/cp/a/parche-0.10.1.pck", "user://actualizador/parche-0.10.1.pck")
				A.estado_guardado = {"activo": "parche-0.10.1.pck", "activo_version": "0.10.1", "base_apk": A.VERSION_APK, "nativo": A.huella_nativa(), "pendiente": false}
				A._guardar()
			print("LIMPIAR OK")
		"preparar":
			# base instalada (0.10.1) y manifiesto de la 0.10.3: deben bajar solo las 2 capas
			var d: String = args[1]
			DirAccess.copy_absolute(d + "/a/parche-0.10.1.pck", "user://actualizador/parche-0.10.1.pck")
			A.estado_guardado = {"activo": "parche-0.10.1.pck", "activo_version": "0.10.1", "base_apk": A.VERSION_APK, "nativo": A.huella_nativa(), "pendiente": false}
			A._guardar()
			C._borrar_capas()
			A.version_actual = "0.10.1"
			var m = JSON.parse_string(FileAccess.get_file_as_string(d + "/c/manifiesto.json"))
			m["nativo"] = A.huella_nativa()
			var tipo: String = C.evaluar(m)
			print("plan: ", tipo, " pasos ", C.plan.size(), " tamaño ", C.tam_plan)
			var res := []
			C.resultado.connect(func(t): res.append(t))
			C._nuevas = []
			for i in C.plan.size():
				var v: String = C.plan[i].c.version
				DirAccess.copy_absolute(d + ("/b/" if v == "0.10.2" else "/c/") + "capa-%s.pck" % v, C.DIR + "descarga.tmp")
				C._i = i
				C._modo = "capa"
				C._al_completar(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), PackedByteArray())
			print("resultado: ", res, " estado ", C._leer_estado().get("lista", []).size(), " capas")
			print("PREPARAR ", "OK" if tipo == "disponible" and C.plan.size() == 2 and C.tam_plan < 50000 and res.has("listo_reinicio") else "FALLA")
		"comprobar":
			var arma = load("res://scripts/juego/arma.gd")
			var dato = root.get_node("Datos").balance.mapa.get("prueba_capa")
			var cod = arma.get_script_constant_map().get("PRUEBA_CAPA", "")
			print("versión ", A.version_actual, " · dato ", dato, " · código ", cod, " · ", A.parche_cargado)
			print("COMPROBAR ", "OK" if A.version_actual == "0.10.3" and str(cod) == "codigo-capa" and is_equal_approx(float(dato if dato != null else 0), 0.77) else "FALLA")
		"caliente":
			# solo la capa de datos: se aplica sin reiniciar
			var d: String = args[1]
			A.estado_guardado = {"activo": "parche-0.10.1.pck", "activo_version": "0.10.1", "base_apk": A.VERSION_APK, "nativo": A.huella_nativa(), "pendiente": false}
			A._guardar()
			C._borrar_capas()
			A.version_actual = "0.10.1"
			print("inicio ", root.get_node("Datos").balance.mapa.get("prueba_capa"))
			var m = JSON.parse_string(FileAccess.get_file_as_string(d + "/b/manifiesto.json"))
			m["nativo"] = A.huella_nativa()
			print("plan: ", C.evaluar(m), " ", C.plan.size())
			var antes = root.get_node("Datos").balance.mapa.get("prueba_capa")
			var res := []
			C.resultado.connect(func(t): res.append(t))
			DirAccess.copy_absolute(d + "/b/capa-0.10.2.pck", C.DIR + "descarga.tmp")
			C._i = 0; C._modo = "capa"; C._nuevas = []
			C._al_completar(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), PackedByteArray())
			for i in 20: await process_frame
			var despues = root.get_node("Datos").balance.mapa.get("prueba_capa")
			print("resultado ", res, " mult antes ", antes, " después ", despues, " versión ", A.version_actual)
			print("CALIENTE ", "OK" if antes == null and res.has("listo_caliente") and despues != null and is_equal_approx(float(despues), 0.77) and A.version_actual == "0.10.2" else "FALLA")
	quit()
