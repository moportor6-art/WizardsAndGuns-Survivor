extends SceneTree
## Lógica del actualizador: comparación de versiones y decisión con distintos manifiestos.
func _initialize():
	await process_frame
	var A = root.get_node("Actualizador")
	var ok := true
	ok = ok and A.comparar("0.10", "0.9") == 1 and A.comparar("0.1", "0.1.0") == 0 and A.comparar("1.0", "2.0") == -1
	var nat: String = A.huella_nativa()
	var base: String = A.VERSION_APK
	ok = ok and A.evaluar({"version": A.version_actual, "base_apk": base, "nativo": nat, "parche": null}) == "al_dia"
	ok = ok and A.evaluar({"version": "98.0", "base_apk": base, "nativo": nat, "parche": {"url": "x", "tam": 1, "sha256": "x"}}) == "disponible"
	ok = ok and A.evaluar({"version": "99.0", "base_apk": "99.0", "nativo": nat, "parche": null}) == "apk"
	ok = ok and A.evaluar({"version": "99.0", "base_apk": base, "nativo": "otro|p9", "parche": {"url": "x"}}) == "apk"
	# un archivo dañado no se instala
	var tmp: String = A.DIR + "prueba.tmp"
	FileAccess.open(tmp, FileAccess.WRITE).store_string("hola")
	ok = ok and not A.instalar(tmp, {"version": "9.9", "parche": {"sha256": "malo"}})
	print("ACTUALIZADOR ", "OK" if ok else "FALLO")
	quit()
