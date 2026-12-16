#!/usr/bin/env python3
"""Genera el parche .pck (solo archivos cambiados desde la APK base) y el manifiesto del actualizador.

Uso:
  python3 tools/hacer_parche.py <ref_git_de_la_apk_base> <version_nueva> <carpeta_salida> [--notas "texto"] [--godot RUTA]
  python3 tools/hacer_parche.py --sin-parche <version_base> <carpeta_salida>   (manifiesto de una APK nueva, sin parche)

El parche se publica en la rama `builds`, carpeta `actualizador/`. El juego lo descarga desde la pausa.
Un parche solo puede cambiar scripts, escenas, datos y recursos. Cambios del motor, de project.godot,
de los autoloads o de scripts/core/actualizador.gd necesitan APK nueva (sube PROTOCOLO o VERSION_APK).
"""
import hashlib, json, os, re, shutil, subprocess, sys, tempfile, datetime

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO_RAW = "https://raw.githubusercontent.com/moportor6-art/WizardsAndGuns-Survivor/builds/"
CARPETAS = ("scripts/", "escenas/", "data/", "assets/")
# export_presets.cfg solo afecta a las APK/EXE completas, no al contenido del parche
NO_PARCHEABLES = ("project.godot", "scripts/core/actualizador.gd")
TEXTO_PLANO = (".json", ".txt", ".csv")


def sh(*a, **k):
    return subprocess.run(a, cwd=RAIZ, check=True, capture_output=True, text=True, **k).stdout


def godot_bin(args):
    if "--godot" in args:
        return args[args.index("--godot") + 1]
    return os.environ.get("GODOT", "godot")


def huella(godot):
    s = os.path.join(tempfile.mkdtemp(), "h.gd")
    open(s, "w").write('extends SceneTree\nfunc _init():\n\tprint("HUELLA=" + Engine.get_version_info()["string"])\n\tquit()\n')
    out = subprocess.run([godot, "--headless", "-s", s], capture_output=True, text=True).stdout
    m = re.search(r"HUELLA=(.+)", out)
    proto = re.search(r"const PROTOCOLO := (\d+)", open(os.path.join(RAIZ, "scripts/core/actualizador.gd")).read()).group(1)
    return "%s|p%s" % (m.group(1).strip(), proto)


def version_apk():
    return re.search(r'const VERSION_APK := "([^"]+)"', open(os.path.join(RAIZ, "scripts/core/actualizador.gd")).read()).group(1)


def manifiesto(version, base, nativo, parche, notas):
    return {
        "version": version, "base_apk": base, "nativo": nativo,
        "fecha": datetime.date.today().isoformat(), "notas": notas, "parche": parche,
        "apk": {"version": base, "url": REPO_RAW + "apk/WizardsAndGuns-Survivor-%s.apk" % base},
        "windows": {"url": "https://github.com/moportor6-art/WizardsAndGuns-Survivor/tree/builds"},
    }


def main(a):
    godot = godot_bin(a)
    notas = a[a.index("--notas") + 1] if "--notas" in a else ""
    if a[0] == "--sin-parche":
        version, salida = a[1], a[2]
        os.makedirs(salida, exist_ok=True)
        m = manifiesto(version, version_apk(), huella(godot), None, notas)
        json.dump(m, open(os.path.join(salida, "manifiesto.json"), "w"), ensure_ascii=False, indent=1)
        print("Manifiesto sin parche:", m["version"])
        return
    base_ref, version, salida = a[0], a[1], a[2]
    os.makedirs(salida, exist_ok=True)
    cambiados = sh("git", "diff", "--name-only", base_ref).split() + sh("git", "ls-files", "--others", "--exclude-standard").split()
    prohibidos = [f for f in cambiados if f in NO_PARCHEABLES]
    if prohibidos:
        sys.exit("Estos cambios necesitan APK/EXE nueva, no parche: %s" % prohibidos)
    archivos = set()
    for f in cambiados:
        if f.endswith(".import"):
            f = f[:-7]
        if f.startswith(CARPETAS) and os.path.isfile(os.path.join(RAIZ, f)):
            archivos.add(f)
    # la versión del parche siempre va
    json.dump({"version": version}, open(os.path.join(RAIZ, "data/version.json"), "w"))
    archivos.add("data/version.json")
    recursos = sorted("res://" + f for f in archivos if not f.endswith(TEXTO_PLANO))
    planos = sorted(f for f in archivos if f.endswith(TEXTO_PLANO))
    print("Archivos en el parche (%d):" % len(archivos))
    for f in sorted(archivos):
        print("  " + f)
    presets = os.path.join(RAIZ, "export_presets.cfg")
    respaldo = presets + ".respaldo"
    shutil.copy(presets, respaldo)
    try:
        n = len(re.findall(r"^\[preset\.\d+\]$", open(presets).read(), re.M))
        bloque = (
            '\n[preset.%d]\n\nname="Parche"\nplatform="Windows Desktop"\nrunnable=false\nadvanced_options=false\n'
            'dedicated_server=false\ncustom_features=""\nexport_filter="resources"\nexport_files=PackedStringArray(%s)\n'
            'include_filter="%s"\nexclude_filter="_test/*"\nexport_path=""\nencryption_include_filters=""\n'
            'encryption_exclude_filters=""\nencrypt_pck=false\nencrypt_directory=false\nscript_export_mode=2\n\n'
            '[preset.%d.options]\n\nbinary_format/architecture="x86_64"\n'
        ) % (n, ", ".join('"%s"' % r for r in recursos), ", ".join(planos), n)
        open(presets, "a").write(bloque)
        destino = os.path.join(os.path.abspath(salida), "parche-%s.pck" % version)
        r = subprocess.run([godot, "--headless", "--path", RAIZ, "--export-pack", "Parche", destino], capture_output=True, text=True)
        if not os.path.exists(destino):
            print(r.stdout[-3000:], r.stderr[-3000:])
            sys.exit("No se generó el parche")
    finally:
        shutil.move(respaldo, presets)
    datos = open(destino, "rb").read()
    parche = {"url": REPO_RAW + "actualizador/parche-%s.pck" % version, "tam": len(datos), "sha256": hashlib.sha256(datos).hexdigest()}
    m = manifiesto(version, version_apk(), huella(godot), parche, notas)
    json.dump(m, open(os.path.join(salida, "manifiesto.json"), "w"), ensure_ascii=False, indent=1)
    print("Parche %s: %d KB, sha256 %s" % (version, len(datos) // 1024, parche["sha256"][:12]))


if __name__ == "__main__":
    main(sys.argv[1:])
