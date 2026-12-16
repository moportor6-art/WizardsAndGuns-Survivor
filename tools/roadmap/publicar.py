"""Publica el roadmap en GitHub: un hito (milestone) por versión y, en las futuras, un issue por cada bloque de trabajo.
Las versiones hechas (tabla de ROADMAP.md con ✅) quedan como hitos cerrados con su resumen.
Uso: python3 tools/roadmap/publicar.py   (usa la sesión de git o ROADMAP_TOKEN; es idempotente: actualiza lo que ya existe)
"""
import json, os, re, subprocess, sys

REPO = os.environ.get("ROADMAP_REPO", "moportor6-art/WizardsAndGuns-Survivor")
RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
COLORES = {"version": "0e8a16", "armas": "5319e7", "balas": "d93f0b", "objetos": "c2e0c6", "historia": "f9d0c4", "hud": "fbca04", "mapas": "1d76db",
           "enemigos": "b60205", "audio": "c5def5", "estabilidad": "e99695", "meta": "006b75", "sistema": "bfd4f2"}

def api(metodo, ruta, datos=None):
    cmd = ["curl", "-s", "-X", metodo, "-H", "Accept: application/vnd.github+json", "-H", "Content-Type: application/json"]
    if os.environ.get("ROADMAP_TOKEN"):
        cmd += ["-H", "Authorization: Bearer " + os.environ["ROADMAP_TOKEN"]]
    cmd.append("https://api.github.com/repos/%s/%s" % (REPO, ruta))
    if datos is not None:
        cmd += ["--data-binary", json.dumps(datos)]
    out = subprocess.run(cmd, capture_output=True, text=True).stdout
    try:
        return json.loads(out) if out.strip() else {}
    except json.JSONDecodeError:
        sys.exit("Respuesta inesperada: " + out[:300])

def todos(ruta):
    r, p = [], 1
    while True:
        pag = api("GET", "%s%sper_page=100&page=%d" % (ruta, "&" if "?" in ruta else "?", p))
        if not isinstance(pag, list) or not pag:
            return r
        r += pag
        p += 1

def limpiar(md):
    return re.sub(r"\*\*|`", "", md).strip()

def main():
    plan = json.load(open(os.path.join(RAIZ, "tools/roadmap/plan.json")))
    for nombre, color in COLORES.items():
        api("POST", "labels", {"name": nombre, "color": color})
    hitos = {m["title"]: m for m in todos("milestones?state=all")}
    issues = {i["title"]: i for i in todos("issues?state=all") if "pull_request" not in i}

    def hito(titulo, desc, cerrado):
        datos = {"title": titulo, "description": desc[:5000], "state": "closed" if cerrado else "open"}
        if titulo in hitos:
            return api("PATCH", "milestones/%d" % hitos[titulo]["number"], datos)
        m = api("POST", "milestones", datos)
        hitos[titulo] = m
        return m

    def issue(titulo, cuerpo, etiquetas, m):
        datos = {"title": titulo, "body": cuerpo, "labels": etiquetas, "milestone": m["number"]}
        if titulo in issues:
            api("PATCH", "issues/%d" % issues[titulo]["number"], datos)
        else:
            issues[titulo] = api("POST", "issues", datos)

    # versiones hechas: tabla del ROADMAP.md
    filas = [l for l in open(os.path.join(RAIZ, "ROADMAP.md")).read().split("\n") if re.match(r"\| \**\d+\.\d+", l)]
    hechas = set()
    for f in filas:
        c = [x.strip() for x in f.strip("|").split("|")]
        if len(c) >= 3 and "✅" in c[2]:
            v = limpiar(c[0])
            hechas.add(v)
            # el hito de la versión (con o sin título) se cierra; sus issues también
            tit = next((t for t in hitos if t == "v" + v or t.startswith("v%s — " % v)), "v" + v)
            m = hito(tit, "✅ Hecha. " + limpiar(c[1])[:900] + " (detalle en CHANGELOG.md)", True)
            for i in issues.values():
                if (i.get("milestone") or {}).get("number") == m.get("number") and i.get("state") != "closed":
                    api("PATCH", "issues/%d" % i["number"], {"state": "closed", "state_reason": "completed"})
            print("hecha", v, m.get("number"))
    # versiones futuras
    for ver in plan["versiones"]:
        if ver["v"] in hechas:
            # actualiza el texto de sus bloques y los deja cerrados
            m = next((h for t, h in hitos.items() if t == "v" + ver["v"] or t.startswith("v%s — " % ver["v"])), None)
            if m:
                for b in ver.get("issues", []):
                    t = "%s: %s" % (ver["v"], b["t"])
                    cuerpo = "Parte de **v%s — %s**.\n\n" % (ver["v"], ver["titulo"]) + "\n".join("- [x] " + x for x in b["b"])
                    if t in issues:
                        api("PATCH", "issues/%d" % issues[t]["number"], {"body": cuerpo, "labels": b["l"] + ["version"], "state": "closed", "state_reason": "completed"})
                    else:
                        n = api("POST", "issues", {"title": t, "body": cuerpo, "labels": b["l"] + ["version"], "milestone": m["number"]})
                        if n.get("number"):
                            api("PATCH", "issues/%d" % n["number"], {"state": "closed", "state_reason": "completed"})
            continue
        desc = ver["desc"]
        m = hito("v%s — %s" % (ver["v"], ver["titulo"]), desc, False)
        bloques = ver.get("issues")
        if bloques is None:  # capítulo de región: bloques comunes + extras
            reg = ver["region"]
            lista = [b.replace("<REG>", reg) for b in plan["comun_capitulo"]]
            bloques = [{"t": "%s: historia y combates" % ver["v"], "l": ["historia"], "b": [desc] + lista[:2]},
                       {"t": "%s: mapas y Animon de %s" % (ver["v"], reg), "l": ["mapas", "animon"], "b": lista[2:4]},
                       {"t": "%s: Lumen, misiones y logros de %s" % (ver["v"], reg), "l": ["meta"], "b": lista[4:7]},
                       {"t": "%s: pruebas y parche" % ver["v"], "l": ["estabilidad"], "b": lista[7:]}]
            if ver.get("extra"):
                bloques.append({"t": "%s: sistemas nuevos" % ver["v"], "l": ["sistema"], "b": ver["extra"]})
        else:
            bloques = [dict(b, t="%s: %s" % (ver["v"], b["t"])) for b in bloques]
        for b in bloques:
            cuerpo = "Parte de **v%s — %s**.\n\n" % (ver["v"], ver["titulo"]) + "\n".join("- [ ] " + x for x in b["b"])
            issue(b["t"], cuerpo, b["l"] + ["version"], m)
        print("futura", ver["v"], m.get("number"), len(bloques), "issues")

if __name__ == "__main__":
    main()
