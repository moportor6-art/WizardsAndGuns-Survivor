#!/usr/bin/env python3
"""0.5: árboles de investigación del original -> data/investigacion.json y niveles «+» de las balas (data/balas.json, campo "mas").

En el cliente los 354 nodos «skilltree» son 11 árboles de investigación (SkillTreeData) con:
  - UpgradeSpellRecipe: sube una bala a su nivel «+1..+4» (PrimaryResource.primarySpells[nivel] = otro proyectil con más daño o potencia);
  - UnlockRecipeRecipe: desbloquea una receta (bala, pólvora, poción) o una construcción de la Torre.
Lee el volcado de tools/auditoria (WAG_VOLCADO, por defecto /home/claude/wag/volcado). Se ejecuta después de datos_01.py y datos_04.py.
"""
import json, os, re, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "auditoria"))
from curvas import Tablas

V = os.environ.get("WAG_VOLCADO", "/home/claude/wag/volcado")
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = json.load(open(f"{V}/scripts.json"))
I2 = json.load(open(f"{V}/i2.json")); ES = I2["langs"].index("ES")
T = Tablas(json.load(open(f"{V}/tablas.json")))
d = json.load(open(f"{V}/recipes.json"))
it = json.load(open(f"{V}/items.json"))
ruta_textos = os.path.join(RAIZ, "data", "textos_originales.json")
textos = json.load(open(ruta_textos))

def tr(t, respaldo=""):
    term = t.get("localizationTerm", "") if isinstance(t, dict) else t
    respaldo = respaldo or (t.get("backupString", "") if isinstance(t, dict) else "")
    f = I2["terms"].get(term)
    if not f:
        return respaldo
    s = f[ES] or f[0] or respaldo
    textos[term] = s
    return s

def cls(v): return S.get(str(v.get("m_Script", {}).get("m_PathID")), v["_tipo"])
def go(pid, dd=d):
    g = dd.get(str(pid))
    if g is None or g["_tipo"] != "GameObject":
        return None, {}
    r = {}
    for c in g.get("m_Component", []):
        v = dd.get(str(c["component"]["m_PathID"]))
        if v is not None:
            r[cls(v)] = v
    return g["m_Name"], r

def valor(nv):
    if not isinstance(nv, dict) or "useTableValue" not in nv:
        return nv
    if not nv.get("useTableValue"):
        return float(nv.get("nonTableValue", 0.0))
    i = nv["id"]
    tab = {2: "damage-number-table", 3: "health-number-table"}.get(i["tableId"])
    return T.evaluar(tab, i["entryId"], nv["evaluationLocation"])

# --------------------------------------------------------------- niveles «+» de cada bala
balas = json.load(open(os.path.join(RAIZ, "data", "balas.json")))
def numeros(pid):
    """Los números de un proyectil que cambian entre niveles «+» (daño, potencias, arcos, encanto...)."""
    nh, h = go(pid)
    r = {}
    if "DamageImpactor" in h:
        r["dano"] = round(valor(h["DamageImpactor"]["amount"]), 2)
    for c, v in h.items():
        if c.endswith("Impactor") and c != "DamageImpactor":
            for k, x in v.items():
                if k.startswith("m_") or k.startswith("_"):
                    continue
                x = valor(x)
                if isinstance(x, (int, float)) and not isinstance(x, bool):
                    r[f"{c}.{k}"] = round(float(x), 3)
    p = h.get("ECSProjectileComponent", {})
    for k in ("speed", "size", "pierceCount", "baseCriticalChance"):
        if k in p:
            r[f"proyectil.{k}"] = p[k]
    return r

# del nombre del componente del original al campo de data/balas.json (efectos)
MAPA = {
    "dano": ("dano", None),
    "TemperatureImpactor.potency": ("efectos", ("temperatura", "potencia")),
    "TemperatureImpactor.maximum": ("efectos", ("temperatura", "maximo")),
    "FireImpactor.amount": ("efectos", ("fuego", "cantidad")),
    "ElectricityArcImpactor.jumps": ("efectos", ("arco", "saltos")),
    "ElectricityArcImpactor.maxJumpDistance": ("efectos", ("arco", "distancia")),
    "ElectricityArcImpactor.initialDamage": ("efectos", ("arco", "dano")),
    "PoisonStackImpactor.stacksToApply": ("efectos", ("veneno", "pilas")),
    "PoisonStackImpactor.maxStacks": ("efectos", ("veneno", "max")),
    "PoisonLiquidImpactor.potency": ("efectos", ("charco_veneno", "potencia")),
    "ForceImpactor.desiredSpeed": ("efectos", ("fuerza", "velocidad")),
    "HealImpactor.amount": ("efectos", ("curar", "cantidad")),
    "CharmImpactor.maxCharmedEntities": ("efectos", ("encanto", "max")),
    "CharmImpactor.charmAmount": ("efectos", ("encanto", "potencia")),
    "FearImpactor.frames": ("efectos", ("miedo", "frames")),
    "StasisImpactor.frames": ("efectos", ("estasis", "frames")),
    "StunImpactor.chance": ("efectos", ("aturdir", "prob")),
    "StunImpactor.duration": ("efectos", ("aturdir", "seg")),
    "CalmImpactor.amount": ("efectos", ("calma", "cantidad")),
    "CalmImpactor.calmFrames": ("efectos", ("calma", "frames")),
    "FreezeImpactor.baseThawFrames": ("efectos", ("congelar", "frames")),
    "FreezeImpactor.baseShatterDamage": ("efectos", ("congelar", "rotura")),
    "FreezeImpactor.shatterProjectileCount": ("efectos", ("congelar", "esquirlas")),
    "OilImpactor.potency": ("efectos", ("aceite", "potencia")),
    "WaterImpactor.potency": ("efectos", ("agua", "potencia")),
    "ReviveImpactor.reviveHealthPercentage": ("efectos", ("resucitar", "vida")),
    "proyectil.speed": ("velocidad", None),
    "proyectil.size": ("tamano", None),
    "proyectil.pierceCount": ("perfora", None),
    "proyectil.baseCriticalChance": ("critico", None),
}
item_bala = {}   # PathID del GameObject item-bullet-* -> id de data/balas.json
con_mas = 0
for k, v in d.items():
    if v["_tipo"] != "GameObject" or not v["m_Name"].startswith("item-bullet-"):
        continue
    bid = v["m_Name"][len("item-bullet-"):]
    item_bala[k] = bid
    _, r = go(k)
    pr = r.get("StaticItemPrimaryResource")
    if not pr or bid not in balas:
        continue
    ps = [x["m_PathID"] for x in pr["primarySpells"]]
    if len(ps) < 2:
        continue
    base = numeros(ps[0])
    mas = []
    for pid in ps[1:]:
        n = numeros(pid)
        cambio = {}
        for clave, val in n.items():
            if base.get(clave) == val or clave not in MAPA:
                continue
            campo, sub = MAPA[clave]
            if sub is None:
                cambio[campo] = round(val, 2) if isinstance(val, float) else val
            elif sub[0] in balas[bid].get("efectos", {}):
                cambio.setdefault("efectos", {}).setdefault(sub[0], {})[sub[1]] = round(val, 3)
        mas.append(cambio)
    balas[bid]["mas"] = mas
    con_mas += 1

# --------------------------------------------------------------- árboles
def nombre_item(pid_go):
    n = d.get(str(pid_go), {}).get("m_Name") or it.get(str(pid_go), {}).get("m_Name", "")
    return n

def item_static(pid_go):
    for dd in (d, it):
        nm, r = go(pid_go, dd)
        if nm:
            return nm, r.get("Inventory.Unity.StaticItem")
    return "", None

polvoras = json.load(open(os.path.join(RAIZ, "data", "polvoras.json")))
recetas = {}
for k, v in d.items():
    if v["_tipo"] != "MonoBehaviour" or not v.get("m_Name", "").startswith("recipe-skilltree-"):
        continue
    c = cls(v)
    rid = v["m_Name"][len("recipe-skilltree-"):]
    rec = {"id": rid, "arcana": int(v.get("requiredArcana", 0)), "nombre": tr(v.get("title", {})), "desc": tr(v.get("description", {})),
           "icono": str(v.get("icon", {}).get("m_PathID", 0))}
    if c == "UpgradeSpellRecipe":
        bid = item_bala.get(str(v["spellToUpgrade"]["m_PathID"]), "")
        rec.update({"tipo": "mas", "bala": bid, "nivel": int(v["spellLevel"])})
        b = balas.get(bid, {})
        rec["nombre"] = "%s +%d" % (b.get("nombre", rec["nombre"]), rec["nivel"])
        rec["desc"] = "Mejora %s a %s +%d." % (b.get("nombre", bid), b.get("nombre", bid), rec["nivel"])
    elif c == "UnlockRecipeRecipe":
        t = d.get(str(v["recipeToUnlock"]["m_PathID"]), {})
        tc = cls(t) if t else ""
        if tc == "CraftingRecipe":
            nm, st = item_static(t["resultItem"]["m_PathID"])
            if nm.startswith("item-bullet-"):
                rec.update({"tipo": "bala", "objetivo": nm[len("item-bullet-"):]})
            elif nm.startswith("item-powder-"):
                rec.update({"tipo": "polvora", "objetivo": nm[len("item-powder-"):]})
            elif nm.startswith("item-potion") or "potion" in nm or "chaos-reducer" in nm:
                rec.update({"tipo": "pocion", "objetivo": nm})
            else:
                rec.update({"tipo": "objeto", "objetivo": nm})
            if st:
                rec["nombre"] = tr(st["displayName"]) or rec["nombre"]
                rec["desc"] = tr(st["displayDescription"]) or rec["desc"]
        elif tc == "BuildRecipe":
            rec.update({"tipo": "construccion", "objetivo": t.get("m_Name", "").replace("recipe-build-", "")})
            rec["nombre"] = rec["nombre"] or tr(t.get("title", {}), t.get("m_Name", ""))
        else:
            rec.update({"tipo": "otro", "objetivo": t.get("m_Name", "")})
    else:
        continue
    if rec.get("tipo") == "polvora" and rec["objetivo"] not in polvoras:
        rec["fuera"] = True   # pólvora que aún no está en el survivor (aliados, Caos, invocaciones)
    if rec.get("tipo") == "bala" and rec["objetivo"] not in balas:
        rec["fuera"] = True
    recetas[rid] = rec

ESTACION = {}
arboles = []
ORDEN = ["general", "fire", "lightning", "frost", "physics", "poison", "disease", "life", "order", "npc-potion", "floors"]
for k, v in d.items():
    if v["_tipo"] != "MonoBehaviour" or cls(v) != "SkillTreeData":
        continue
    aid = v["m_Name"][len("skilltreedata-"):]
    nodos = []
    for n in v["nodes"]:
        rs = [d[str(x["m_PathID"])]["m_Name"][len("recipe-skilltree-"):] for x in n["recipesToUnlock"] if str(x["m_PathID"]) in d]
        if not [r for r in rs if r in recetas]:
            continue   # nodos «First Edition» (bonus de la edición especial): sin recetas en el cliente
        nodos.append({"id": n["id"], "depende": n["dependsOn"], "orden": n["childIndexOrder"], "inicio": bool(n["completedFromStart"]),
                      "recetas": [r for r in rs if r in recetas]})
    arboles.append({"id": aid, "nombre": tr(v["skillStationName"]), "nodos": nodos})
arboles.sort(key=lambda a: ORDEN.index(a["id"]) if a["id"] in ORDEN else 99)

usadas = {r for a in arboles for n in a["nodos"] for r in n["recetas"]}
for r in list(recetas):
    if r not in usadas:
        del recetas[r]   # recetas del cliente que no cuelgan de ningún árbol (pruebas y versiones viejas)

json.dump({"arboles": arboles, "recetas": recetas}, open(os.path.join(RAIZ, "data", "investigacion.json"), "w"), ensure_ascii=False, indent=1, sort_keys=True)
json.dump(balas, open(os.path.join(RAIZ, "data", "balas.json"), "w"), ensure_ascii=False, indent=1, sort_keys=True)
json.dump(textos, open(ruta_textos, "w"), ensure_ascii=False, indent=1, sort_keys=True)
from collections import Counter
print("árboles", len(arboles), "nodos", sum(len(a["nodos"]) for a in arboles), "recetas", len(recetas), Counter(r["tipo"] for r in recetas.values()),
      "fuera", sum(1 for r in recetas.values() if r.get("fuera")), "balas con +", con_mas)
