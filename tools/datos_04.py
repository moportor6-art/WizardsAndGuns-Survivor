#!/usr/bin/env python3
"""0.3/0.4: pólvoras reales (89) y familias de armas -> data/polvoras.json, data/familias_armas.json.
Se ejecuta después de tools/datos_01.py (usa el mismo volcado del cliente)."""
import json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import importlib.util
spec = importlib.util.spec_from_file_location("d01", os.path.join(os.path.dirname(__file__), "datos_01.py"))
V = os.environ.get("WAG_VOLCADO", "/home/claude/wag/volcado")
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = json.load(open(f"{V}/scripts.json"))
I2 = json.load(open(f"{V}/i2.json")); ES = I2["langs"].index("ES")
textos = json.load(open(os.path.join(RAIZ, "data", "textos_originales.json")))
def tr(term, respaldo=""):
    f = I2["terms"].get(term)
    if not f:
        return respaldo
    t = f[ES] or f[0] or respaldo
    textos[term] = t
    return t
d = json.load(open(f"{V}/recipes.json"))
def cls(v): return S.get(str(v.get("m_Script", {}).get("m_PathID")), v["_tipo"])
def go(pid):
    g = d.get(str(pid))
    if g is None or g["_tipo"] != "GameObject":
        return None, {}
    r = {}
    for c in g.get("m_Component", []):
        v = d.get(str(c["component"]["m_PathID"]))
        if v is not None:
            r[cls(v)] = v
    return g["m_Name"], r
STAT = ["critico", "dano_critico", "dano", "arcos", "distancia_arco", "prob_aturdir", "duracion_aturdir", "pilas_veneno", "duracion_miedo",
        "duracion_congelar", "vida_invocacion", "tiempo_invocacion", "estasis", "esquirlas", "alcance_esquirlas", "efectividad", "potencia",
        "vida_encantados", "dano_encantados", "max_encantados"]
HOMING = {0: "todo", 1: "aliado", 2: "enemigo"}
pol = {}
for k, v in d.items():
    if v["_tipo"] != "GameObject" or not v["m_Name"].startswith("item-powder"):
        continue
    nombre, r = go(k)
    it = r.get("Inventory.Unity.StaticItem"); sr = r.get("StaticItemSecondaryResource")
    if not it or not sr:
        continue
    pid = nombre[len("item-powder-"):]
    m = re.match(r"(.+?)-0?(\d)$", pid)
    fam, niv = (m.group(1), int(m.group(2))) if m else (pid, 1)
    efectos = {}
    cad = 0.0
    for se in sr["spellEffects"]:
        x = d.get(str(se["m_PathID"]))
        if x is None:
            continue
        comps = {cls(x): x} if x["_tipo"] == "MonoBehaviour" else go(se["m_PathID"])[1]
        for c, y in comps.items():
            cad += float(y.get("addToGunCooldownMultiplier", 0.0) or 0.0)
            c2 = c.replace("ProjectileMod", "")
            if c == "ProjectileModNumericStatConditional":
                mm = y["conditionalModifier"]
                efectos.setdefault("stats", []).append({"stat": STAT[mm["modifier"]["type"]], "cantidad": mm["modifier"]["amount"], "condicion": mm["conditionalType"],
                                                         "requisito": [cc.get("type", cc) if isinstance(cc, dict) else cc for cc in mm["condition"]["conditions"]][:3]})
            elif c2 == "AreaOfEffect":
                efectos["area"] = {"diametro": y["diameter"]}
            elif c2 == "MoveHoming":
                h = y["modifier"]["homingData"]
                efectos["buscar"] = {"giro": h["turnSpeed"], "rango": h["homingRange"], "filtro": h["filter"]}
            elif c2 == "Trail":
                efectos["estela"] = {"ancho": y["width"]}
            elif c2 == "Speed":
                efectos["velocidad"] = y["modifier"]["speedMultiplier"]
            elif c2 == "SpeedOverDistance":
                efectos["acelera"] = [y["modifier"]["speedOverDistanceData"]["startingMultiplier"], y["modifier"]["speedOverDistanceData"]["endingMultiplier"]]
            elif c2 == "Passthrough":
                efectos["atraviesa"] = True
            elif c2 in ("MoveWavy", "MoveRandom", "MoveBoomerang"):
                efectos["movimiento"] = {"MoveWavy": "ondas", "MoveRandom": "deriva", "MoveBoomerang": "bumeran"}[c2]
            elif c2 == "ModifyPoisonProperties":
                efectos["veneno"] = {"denso": bool(y["isDense"]), "pilas": y["stacksToAdd"], "mult_pilas": y["stackMultiplier"]["value"] / 16384.0, "mult_duracion": y["expiryMultiplier"]["value"] / 16384.0}
            elif c2 == "FreezeShatterProperties":
                efectos["rotura"] = {"mult": y["mod"]["additionalFreezeShatterDamageMultiplier"]["_value"] / 4.0, "solo_fuerza": y["mod"]["restrictToDamageType"] == 1}
            elif c2 == "HealOverTime":
                efectos["cura_tiempo"] = {"parte": y["healProportion"], "seg": y["duration"]}
            elif c2 in ("ApplyInitialForce", "ReverseForceDirection", "ConvertDamageToForce", "TelekinesisArea"):
                efectos["fuerza_mod"] = c2
            elif c2 == "RemoveDamage":
                efectos["sin_dano"] = True
            elif c == "RemoveStatusImpactor":
                efectos["quitar_estado"] = y["type"]
            elif c2 == "CharmLevel":
                efectos["encanto_nivel"] = True
            elif c in ("FireImpactor", "TemperatureImpactor", "OilImpactor", "WaterImpactor", "PoisonLiquidImpactor", "ElectricityArcImpactor", "HealImpactor", "LifeImpactor", "ForceImpactor", "CreateGroundImpactor"):
                efectos.setdefault("impacto", []).append(c.replace("Impactor", "").lower())
            elif c == "StatusEffectImpactor":
                efectos["estado"] = True
            elif c2 == "AddImpactor":
                efectos["anade"] = y["type"]
    pol[pid] = {"id": pid, "familia": fam, "nivel": niv, "icono": nombre,
                "nombre": tr(it["displayName"]["localizationTerm"], it["displayName"].get("backupString", pid)),
                "desc": tr(it["displayDescription"]["localizationTerm"], it["displayDescription"].get("backupString", "")),
                "coste": sr["pipCost"], "cadencia": round(cad, 3), "efectos": efectos}
    if pol[pid]["nombre"] in ("-", "") or pol[pid]["nombre"].startswith("Reduce Speed"):
        pol[pid]["nombre"] = pol[pid]["desc"].split(".")[0][:40] or pid

# familias de armas: 5 niveles de las 5 familias del original y las especiales
A = json.load(open(os.path.join(RAIZ, "data", "armas.json")))
def nivel(f, n):
    for i in ("%s-%d-crafted" % (f, n), "%s-%d-offensive" % (f, n), "%s-%d" % (f, n)):
        if i in A:
            return i
fam = {}
for f, nom in (("pistol", "Pistola"), ("shotgun", "Trabuco"), ("rifle", "Carabina"), ("smg", "Varitralladora"), ("mortar", "Varita cañón")):
    fam[f] = {"nombre": nom, "niveles": [nivel(f, n) for n in range(1, 6)], "especial": False}
for f, i in (("redcrown", "shotgun-redcrown-1"), ("minigun", "minigun-1"), ("tommygun", "smg2h-tommygun-1"), ("wallace", "shotgun-mechantress-base")):
    fam[f] = {"nombre": A[i]["nombre"], "niveles": [i], "especial": True}
json.dump(pol, open(os.path.join(RAIZ, "data", "polvoras.json"), "w"), ensure_ascii=False, indent=1, sort_keys=True)
json.dump(fam, open(os.path.join(RAIZ, "data", "familias_armas.json"), "w"), ensure_ascii=False, indent=1)
json.dump(textos, open(os.path.join(RAIZ, "data", "textos_originales.json"), "w"), ensure_ascii=False, indent=1, sort_keys=True)
import collections
print("pólvoras", len(pol), collections.Counter(tuple(sorted(p["efectos"])) for p in pol.values()).most_common(30))
print({f: [A[i]["nombre"] for i in v["niveles"]] for f, v in fam.items()})
