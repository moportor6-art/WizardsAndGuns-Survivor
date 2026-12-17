#!/usr/bin/env python3
"""0.5: los árboles de habilidad del original (skilltreedata-*) -> data/arboles.json.

Cada árbol tiene nodos; cada nodo tiene rangos (las recetas "recipe-skilltree-*", 354 en total).
- El rango 0 de un nodo desbloquea algo (bala, pólvora, poción, edificio).
- Los rangos siguientes ("-1".."-4") mejoran la bala del nodo ("Mejora el hechizo para que inflija más daño...").
Se ejecuta después de tools/datos_01.py y tools/datos_04.py (usa el mismo volcado del cliente).
"""
import json, os, re
V = os.environ.get("WAG_VOLCADO", "/home/claude/wag/volcado")
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
I2 = json.load(open(f"{V}/i2.json")); ES = I2["langs"].index("ES")
textos = json.load(open(os.path.join(RAIZ, "data", "textos_originales.json")))
balas = json.load(open(os.path.join(RAIZ, "data", "balas.json")))
polvoras = json.load(open(os.path.join(RAIZ, "data", "polvoras.json")))
d = json.load(open(f"{V}/recipes.json"))

def tr(term, respaldo=""):
    f = I2["terms"].get(term)
    if not f:
        return respaldo
    t = f[ES] or f[0] or respaldo
    textos[term] = t
    return t

ORDEN = ["skilltreedata-general", "skilltreedata-fire", "skilltreedata-lightning", "skilltreedata-frost", "skilltreedata-physics",
         "skilltreedata-poison", "skilltreedata-disease", "skilltreedata-life", "skilltreedata-order", "skilltreedata-npc-potion",
         "skilltreedata-floors"]
IMAGEN = {"skilltreedata-fire": "research-sorcerer-fire", "skilltreedata-lightning": "research-sorcerer-lightning",
          "skilltreedata-frost": "research-alchemist-frost", "skilltreedata-physics": "research-alchemist-physics",
          "skilltreedata-poison": "research-warlock-poison", "skilltreedata-disease": "research-warlock-insanity",
          "skilltreedata-life": "research-magus-life", "skilltreedata-order": "research-magus-order",
          "skilltreedata-general": "researchstation-1", "skilltreedata-npc-potion": "researchstation-2",
          "skilltreedata-floors": "researchstation-3"}

def objeto(receta):
    """Lo que desbloquea una receta del árbol, traducido a los ids del port."""
    u = d.get(str(receta.get("recipeToUnlock", {}).get("m_PathID")), {})
    un = u.get("m_Name", "")
    r = {"receta": un}
    item = d.get(str(u.get("resultItem", {}).get("m_PathID")), {}) if u else {}
    inombre = item.get("m_Name", "")
    if un.startswith("recipe-bullet"):
        bid = inombre[len("item-bullet-"):] if inombre.startswith("item-bullet-") else un[len("recipe-bullet-"):]
        r.update({"tipo": "bala", "id": bid if bid in balas else ""})
    elif un.startswith("recipe-powder"):
        pid = inombre[len("item-powder-"):] if inombre.startswith("item-powder-") else un[len("recipe-powder-"):]
        r.update({"tipo": "polvora", "id": pid if pid in polvoras else ""})
    elif un.startswith("recipe-potion"):
        r.update({"tipo": "pocion", "id": un[len("recipe-potion-"):]})
    elif un.startswith("recipe-poison"):
        r.update({"tipo": "veneno", "id": un[len("recipe-poison-"):]})
    elif un.startswith("recipe-build") or un.startswith("first-edition"):
        r.update({"tipo": "torre", "id": un})
    elif not un:
        r.update({"tipo": "mejora", "id": ""})
    else:
        r.update({"tipo": "otro", "id": un})
    return r

def coste(rc):
    a = int(rc.get("requiredArcana", 0) or 0)
    reqs = [int(q["requiredCount"]) for q in rc.get("requirements", [])]
    # en el original cuestan arcana y materiales; aquí todo es arcana (los materiales llegan con la Torre)
    # escalado para un survivor: ~30 partidas largas para completarlo todo
    return max(10, int(round(max(a, sum(reqs) * 5) * 0.4 / 5.0)) * 5)

arboles = []
total = 0
for k, t in d.items():
    if t.get("_tipo") != "MonoBehaviour" or not str(t.get("m_Name", "")).startswith("skilltreedata"):
        continue
    nodos = []
    for n in t["nodes"]:
        rangos = []
        for x in n["recipesToUnlock"]:
            rc = d.get(str(x["m_PathID"]))
            if rc is None:
                continue
            total += 1
            o = objeto(rc)
            rangos.append({"receta": rc["m_Name"], "nombre": tr(rc["title"]["localizationTerm"], rc["title"].get("backupString", "")),
                           "desc": re.sub(r"\s+", " ", tr(rc["description"]["localizationTerm"], rc["description"].get("backupString", ""))),
                           "coste": coste(rc), "objeto": o})
        if not rangos:
            continue
        # la bala del nodo: la que desbloquea el rango 0 (los rangos de mejora la suben)
        bala = next((r["objeto"]["id"] for r in rangos if r["objeto"]["tipo"] == "bala" and r["objeto"]["id"]), "")
        nodos.append({"id": int(n["id"]), "depende": int(n["dependsOn"]), "orden": int(n["childIndexOrder"]),
                      "inicial": bool(n["completedFromStart"]), "bala": bala, "rangos": rangos})
    # profundidad para dibujarlo: raíz arriba
    por_id = {n["id"]: n for n in nodos}
    def prof(n, vistos=()):
        if n["depende"] < 0 or n["depende"] not in por_id or n["id"] in vistos:
            return 0
        return 1 + prof(por_id[n["depende"]], vistos + (n["id"],))
    for n in nodos:
        n["prof"] = prof(n)
    arboles.append({"id": t["m_Name"][len("skilltreedata-"):], "nombre": tr(t["skillStationName"]["localizationTerm"], t["skillStationName"]["backupString"]),
                    "imagen": IMAGEN.get(t["m_Name"], ""), "nodos": nodos, "orden": ORDEN.index(t["m_Name"]) if t["m_Name"] in ORDEN else 99})
arboles.sort(key=lambda a: a["orden"])
for a in arboles:
    del a["orden"]
json.dump({"_nota": "Árboles de habilidad del original (skilltreedata-*). Generado por tools/datos_05.py", "arboles": arboles},
          open(os.path.join(RAIZ, "data", "arboles.json"), "w"), ensure_ascii=False, indent=1)
json.dump(textos, open(os.path.join(RAIZ, "data", "textos_originales.json"), "w"), ensure_ascii=False, indent=1, sort_keys=True)
tipos = {}
for a in arboles:
    for n in a["nodos"]:
        for r in n["rangos"]:
            k = r["objeto"]["tipo"] + ("" if r["objeto"]["id"] or r["objeto"]["tipo"] in ("mejora", "torre") else "?")
            tipos[k] = tipos.get(k, 0) + 1
print("árboles", len(arboles), "rangos (recetas)", total, tipos)
sin = sorted({r["objeto"]["receta"] for a in arboles for n in a["nodos"] for r in n["rangos"] if r["objeto"]["tipo"] in ("bala", "polvora") and not r["objeto"]["id"]})
print("sin equivalente en el port:", sin)
print("coste total", sum(r["coste"] for a in arboles if a["id"] not in ("floors",) for n in a["nodos"] for r in n["rangos"] if r["objeto"]["tipo"] != "torre"))
