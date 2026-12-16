#!/usr/bin/env python3
"""0.1: datos reales del cliente -> data/*.json (balas, armas, enemigos, textos).

Lee el volcado de typetrees hecho con tools/auditoria (UnityPy + TypeTreeGenerator) en WAG_VOLCADO
(por defecto /home/claude/wag/volcado). No sube nada del cliente al repo: solo los valores convertidos.
"""
import json, os, re, sys
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "auditoria"))
from curvas import Tablas

V = os.environ.get("WAG_VOLCADO", "/home/claude/wag/volcado")
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = json.load(open(f"{V}/scripts.json"))
I2 = json.load(open(f"{V}/i2.json"))
ES = I2["langs"].index("ES")
EN = 0
T = Tablas(json.load(open(f"{V}/tablas.json")))
textos = {}

def tr(term, respaldo=""):
    if not term:
        return respaldo
    fila = I2["terms"].get(term)
    if not fila:
        return respaldo
    t = fila[ES] or fila[EN] or respaldo
    textos[term] = t
    return t

class Bundle:
    def __init__(self, nombre):
        self.d = json.load(open(f"{V}/{nombre}.json"))
    def cls(self, v):
        return S.get(str(v.get("m_Script", {}).get("m_PathID")), v["_tipo"])
    def go(self, pid):
        g = self.d[str(pid)]; r = {}
        for c in g.get("m_Component", []):
            v = self.d.get(str(c["component"]["m_PathID"]))
            if v is not None:
                r[self.cls(v)] = v
        return g["m_Name"], r
    def por_prefijo(self, p):
        return sorted((v["m_Name"], k) for k, v in self.d.items() if v["_tipo"] == "GameObject" and v["m_Name"].startswith(p))

def valor(nv, tabla_por_id={2: "damage-number-table", 3: "health-number-table"}):
    """NumberTableValue -> número (evalúa la curva del original)."""
    if not nv.get("useTableValue"):
        return float(nv.get("nonTableValue", 0.0))
    i = nv["id"]
    return T.evaluar(tabla_por_id.get(i["tableId"]), i["entryId"], nv["evaluationLocation"])

# ------------------------------------------------------------------ balas
REC = Bundle("recipes")
balas = {}
for nombre, pid in REC.por_prefijo("item-bullet"):
    _, r = REC.go(pid)
    it = r.get("Inventory.Unity.StaticItem"); pr = r.get("StaticItemPrimaryResource")
    if not it or not pr:
        continue
    bid = nombre[len("item-bullet-"):]
    m = re.match(r"(.+?)-(\d)$", bid)
    familia, nivel = (m.group(1), int(m.group(2))) if m else (bid, 1)
    hechizo = pr["primarySpells"][0]["m_PathID"]
    nh, h = REC.go(hechizo)
    p = h.get("ECSProjectileComponent", {})
    ef = {}
    dano = 0.0
    if "DamageImpactor" in h:
        dano = valor(h["DamageImpactor"]["amount"])
    if "FireImpactor" in h:
        ef["fuego"] = {"nivel": h["FireImpactor"]["level"], "cantidad": h["FireImpactor"]["amount"]}
    if "TemperatureImpactor" in h:
        t = h["TemperatureImpactor"]
        ef["temperatura"] = {"potencia": t["potency"], "maximo": valor(t["maximum"])}
    if "ElectricityArcImpactor" in h:
        e = h["ElectricityArcImpactor"]
        ef["arco"] = {"saltos": e["jumps"], "distancia": e["maxJumpDistance"], "dano": valor(e["initialDamage"]), "mojado": e["effectivenessMultiplierOnWet"]}
    if "PoisonStackImpactor" in h:
        ef["veneno"] = {"pilas": h["PoisonStackImpactor"]["stacksToApply"], "max": h["PoisonStackImpactor"]["maxStacks"]}
    if "PoisonLiquidImpactor" in h:
        ef["charco_veneno"] = {"potencia": h["PoisonLiquidImpactor"]["potency"]}
    if "ConsumePoisonImpactor" in h:
        ef["remate_veneno"] = {"tipo": h["ConsumePoisonImpactor"]["type"], "cantidad": h["ConsumePoisonImpactor"]["effectAmount"]}
    if "ForceImpactor" in h:
        ef["fuerza"] = {"velocidad": h["ForceImpactor"]["desiredSpeed"]}
    if "HealImpactor" in h:
        ef["curar"] = {"cantidad": valor(h["HealImpactor"]["amount"]), "tipo": h["HealImpactor"]["type"]}
    if "CharmImpactor" in h:
        ef["encanto"] = {"max": h["CharmImpactor"]["maxCharmedEntities"]}
    if "FearImpactor" in h:
        ef["miedo"] = {"frames": h["FearImpactor"]["frames"]}
    if "StasisImpactor" in h:
        ef["estasis"] = {"frames": h["StasisImpactor"]["frames"]}
    if "StunImpactor" in h:
        ef["aturdir"] = {"prob": h["StunImpactor"]["chance"], "seg": h["StunImpactor"]["duration"]}
    if "CalmImpactor" in h:
        ef["calma"] = {"cantidad": h["CalmImpactor"]["amount"], "frames": h["CalmImpactor"]["calmFrames"]}
    if "FreezeImpactor" in h:
        f = h["FreezeImpactor"]
        ef["congelar"] = {"frames": f["baseThawFrames"], "rotura": f["baseShatterDamage"], "esquirlas": f["shatterProjectileCount"]}
    if "OilImpactor" in h:
        ef["aceite"] = {"potencia": h["OilImpactor"]["potency"]}
    if "WaterImpactor" in h:
        ef["agua"] = {"potencia": h["WaterImpactor"]["potency"]}
    if "TeleportImpactor" in h:
        ef["teletransporte"] = {}
    if "ReviveImpactor" in h:
        ef["resucitar"] = {"vida": h["ReviveImpactor"]["reviveHealthPercentage"]}
    if "CreateEntityImpactor" in h or "CreateGroundImpactor" in h:
        ef["invocar"] = {"que": familia.replace("summon-", "")}
    balas[bid] = {
        "id": bid, "familia": familia, "nivel": nivel, "hechizo": nh,
        "nombre": tr(it["displayName"]["localizationTerm"], it["displayName"].get("backupString", bid)),
        "desc": tr(it["displayDescription"]["localizationTerm"], it["displayDescription"].get("backupString", "")),
        "icono": nombre,
        "velocidad": p.get("speed", 30.0), "tamano": p.get("size", 0.5), "perfora": p.get("pierceCount", 0),
        "critico": p.get("baseCriticalChance", 0.0), "mult_critico": p.get("baseCriticalDamageMultipler", 1.5),
        "cadencia": p.get("shotCooldownMultiplier", 1.0), "coste": pr.get("pipCost", 1), "tiros_max": pr.get("maxShotCount", 100),
        "dano": round(dano, 1), "efectos": ef,
    }

# ------------------------------------------------------------------ armas
ITE = Bundle("items")
armas = {}
for nombre, pid in ITE.por_prefijo("item-gun-"):
    _, r = ITE.go(pid)
    it = r.get("Inventory.Unity.StaticItem"); g = r.get("StaticItemProjectileGunComponent")
    if not it or not g:
        continue
    aid = nombre[len("item-gun-"):]
    armas[aid] = {
        "id": aid, "nombre": tr(it["displayName"]["localizationTerm"], aid),
        "desc": tr(it["displayDescription"]["localizationTerm"], ""), "icono": nombre,
        "tipo": g["shootType"], "mortero": bool(g["isMortar"]), "balas_por_tiro": g["numOfBulletsFired"],
        "dispersion": g["spreadAmountRadians"], "azar": g["bulletRandomnessRadians"],
        "mult_velocidad": g["multipliers"]["speed"], "mult_tamano": g["multipliers"]["size"], "mult_efecto": g["multipliers"]["effectiveness"],
        "entre_tiros": g["timeBetweenShots"], "recarga": g["reloadDuration"], "tambor": g["maxClip"],
        "alcance": g["range"], "retroceso": g["shooterMoveBackForce"], "rareza": it["itemRarity"],
    }

# ------------------------------------------------------------------ enemigos (vida y daño reales)
ent = json.load(open(f"{V}/entidades.json"))
danos = json.load(open(f"{V}/danos.json"))
def vida_de(nombre):
    e = ent.get(nombre, {}).get("ECSHealthComponent")
    if not e:
        return None
    base = e["sharedComponent"]["baseMaxHealth"]
    hm = e["healthMultiplier"]["numberTableValue"]
    mult = valor(hm) if hm.get("useTableValue") and hm["id"]["tableId"] == 3 and hm["id"]["entryId"] == 2 else 1.0
    return round(base * mult)
def dano_de(nombre):
    d = danos.get(nombre)
    return round(valor(d[0]["amount"]), 1) if d else None
def acel(nombre):
    m = ent.get(nombre, {}).get("ECSMovementComponent")
    return m["component"]["chaseAcceleration"] if m else None

E = json.load(open(os.path.join(RAIZ, "tools", "enemigos_01.json")))
enemigos = {}
for eid, e in E["enemigos"].items():
    o = dict(e)
    v = vida_de(e["entidad"])
    o["vida"] = v if v is not None else e.get("vida", 100)
    if e.get("ataque_entidad"):
        dd = dano_de(e["ataque_entidad"])
        if dd is not None:
            o["dano_ataque"] = dd
    a = acel(e["entidad"])
    if a is not None:
        o["aceleracion"] = a
    o["nombre"] = tr(e.get("termino", ""), e.get("nombre", eid))
    enemigos[eid] = o

jefes = []
for j in E["jefes"]:
    o = dict(enemigos[j["base"]]); o.update(j)
    v = vida_de(j["entidad"])
    if v is not None:
        o["vida"] = v
    if j.get("ataque_entidad"):
        dd = dano_de(j["ataque_entidad"])
        if dd is not None:
            o["dano_ataque"] = dd
    o["nombre"] = tr(j.get("termino", ""), j.get("nombre", j["base"]))
    jefes.append(o)

# vida del jugador
jug = ent.get("player", {}).get("ECSHealthComponent", {}).get("sharedComponent", {}).get("baseMaxHealth", 1000)

# mejoras pasivas (encantamientos)
M = json.load(open(os.path.join(RAIZ, "tools", "mejoras_01.json")))
for k, m in M["pasivas"].items():
    m["nombre"] = tr(m["termino"], k)
mejoras = {"familias": M["familias"], "pasivas": M["pasivas"], "polvoras": M.get("polvoras", {})}

# textos de interfaz que usamos
for t in E.get("terminos_ui", []):
    tr(t)

os.makedirs(os.path.join(RAIZ, "data"), exist_ok=True)
def guardar(n, obj):
    json.dump(obj, open(os.path.join(RAIZ, "data", n), "w"), ensure_ascii=False, indent=1, sort_keys=True)
guardar("balas.json", balas)
guardar("armas.json", armas)
guardar("enemigos.json", {"jugador_vida": jug, "enemigos": enemigos, "oleadas": E["oleadas"], "jefes": jefes})
guardar("mejoras.json", mejoras)
guardar("textos_originales.json", textos)
print("balas", len(balas), "armas", len(armas), "enemigos", len(enemigos), "textos", len(textos), "vida jugador", jug)
