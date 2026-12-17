#!/usr/bin/env python3
"""0.10.1 (de MagicCraft Survivors 2.1.13): publica una versión como CAPA (solo lo que cambió desde la versión anterior) o, cuando hace falta,
como parche ACUMULADO nuevo desde la APK base.

Uso (después de hacer commit de la versión):
  python3 tools/hacer_capa.py <ref_apk_base> <version> <carpeta_salida> <manifiesto_anterior.json> [--notas "..."] [--acumulado]

- Exporta con Godot el parche acumulado (como tools/hacer_parche.py) y de él saca solo las entradas de los archivos
  que cambiaron desde el commit de la versión anterior (campo "commit" del manifiesto) -> capa-<version>.pck.
- Hace falta un acumulado nuevo (en vez de capa) si: es la primera vez, cambió scripts/core/datos.gd o
  scripts/core/capas.gd (se cargan antes que las capas), ya hay 40 capas, o se pide --acumulado.
- solo_datos=true si la capa no trae código ni escenas: el juego la aplica sin reiniciar.
"""
import hashlib, json, os, re, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pck

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO_RAW = "https://raw.githubusercontent.com/moportor6-art/WizardsAndGuns-Survivor/builds/"
ANTES_DE_CAPAS = ("scripts/core/datos.gd", "scripts/core/capas.gd")
MAX_CAPAS = 40

def sh(*a):
    return subprocess.run(a, cwd=RAIZ, check=True, capture_output=True, text=True).stdout

def entradas_de(f, ent):
    """Entradas del .pck exportado que corresponden a un archivo del proyecto"""
    r = "res://" + f
    res = []
    if f.endswith(".gd"):
        res = [r + ".remap", r[:-3] + ".gdc"]
    elif f.endswith((".tscn", ".tres")):
        res = [r + ".remap"]
        if r + ".remap" in ent:
            res += re.findall(r'path="([^"]+)"', ent[r + ".remap"][0].decode())
    elif r + ".import" in ent:
        res = [r + ".import"] + re.findall(r'path(?:\.[a-z0-9_]+)?="(res://\.godot/imported/[^"]+)"', ent[r + ".import"][0].decode())
    else:
        res = [r]
    return [x for x in res if x in ent]

def main(a):
    base_ref, version, salida, previo = a[0], a[1], a[2], a[3]
    notas = a[a.index("--notas") + 1] if "--notas" in a else ""
    forzar = "--acumulado" in a
    os.makedirs(salida, exist_ok=True)
    ant = json.load(open(previo)) if os.path.exists(previo) else {}
    commit_ant = ant.get("commit", "")
    capas = list(ant.get("capas", []))
    head = sh("git", "rev-parse", "HEAD").strip()
    cambiados = sh("git", "diff", "--name-only", commit_ant, head).split() if commit_ant else []
    cambiados = sorted(set(f[:-7] if f.endswith(".import") else f for f in cambiados))
    motivo = ""
    if forzar: motivo = "pedido"
    elif not commit_ant or "capas_base" not in ant: motivo = "primera versión con capas"
    elif any(f in ANTES_DE_CAPAS for f in cambiados): motivo = "cambió %s" % [f for f in cambiados if f in ANTES_DE_CAPAS]
    elif len(capas) >= MAX_CAPAS: motivo = "demasiadas capas"
    # parche acumulado desde la APK base (lo exporta Godot)
    out = subprocess.run([sys.executable, os.path.join(RAIZ, "tools/hacer_parche.py"), base_ref, version, salida, "--notas", notas],
                         cwd=RAIZ, capture_output=True, text=True, env=os.environ)
    if out.returncode != 0:
        print(out.stdout[-2000:], out.stderr[-2000:]); sys.exit("Falló el parche acumulado")
    m = json.load(open(os.path.join(salida, "manifiesto.json")))
    m["commit"] = head
    if motivo:
        m["capas_base"] = version
        m["capas"] = []
        m["tipo"] = "acumulado (%s)" % motivo
        json.dump(m, open(os.path.join(salida, "manifiesto.json"), "w"), ensure_ascii=False, indent=1)
        print("ACUMULADO %s (%s): %d KB" % (version, motivo, m["parche"]["tam"] // 1024))
        return
    motor, ent = pck.leer(os.path.join(salida, "parche-%s.pck" % version))
    elegidas = {"res://data/version.json"}
    archivos = []
    for f in cambiados:
        if not f.startswith(("scripts/", "escenas/", "data/", "assets/")) or not os.path.isfile(os.path.join(RAIZ, f)):
            continue
        e = entradas_de(f, ent)
        if e:
            elegidas.update(e)
            archivos.append("res://" + f)
    sub = {k: ent[k] for k in elegidas if k in ent}
    destino = os.path.join(salida, "capa-%s.pck" % version)
    pck.escribir(destino, motor, sub)
    os.remove(os.path.join(salida, "parche-%s.pck" % version))   # el acumulado de base sigue siendo el anterior
    datos = open(destino, "rb").read()
    solo_datos = not any(k.endswith((".gdc", ".scn")) or ".tscn" in k for k in sub)
    capas.append({"version": version, "url": REPO_RAW + "actualizador/capa-%s.pck" % version, "tam": len(datos),
                  "sha256": hashlib.sha256(datos).hexdigest(), "solo_datos": solo_datos, "archivos": archivos})
    m["parche"] = ant["parche"]
    m["capas_base"] = ant["capas_base"]
    m["capas"] = capas
    m["tipo"] = "capa"
    json.dump(m, open(os.path.join(salida, "manifiesto.json"), "w"), ensure_ascii=False, indent=1)
    print("CAPA %s: %d KB, %d archivos, %s, sobre la base %s (%d capas)" % (version, len(datos) // 1024, len(archivos),
          "solo datos (sin reiniciar)" if solo_datos else "con código (reinicio)", ant["capas_base"], len(capas)))

if __name__ == "__main__":
    main(sys.argv[1:])
