#!/usr/bin/env python3
"""0.6: pociones y encantamientos del original -> data/objetos.json (+ iconos en assets/iconos/objetos/).

Lee el volcado de tools/auditoria (items.json y status-effects.json, WAG_VOLCADO). Cada poción guarda su curación,
su efecto de estado (regeneración, velocidad, resistencia, temperatura), su duración y su recarga; cada encantamiento,
sus ranuras de equipo (máscara de bits validEquipmentTypes) y su efecto con los números del cliente.
"""
import json, os, sys
V = os.environ.get("WAG_VOLCADO", "/home/claude/wag/volcado")
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = json.load(open(f"{V}/scripts.json"))
I2 = json.load(open(f"{V}/i2.json")); ES = I2["langs"].index("ES")
d = json.load(open(f"{V}/items.json"))
se = json.load(open(f"{V}/status-effects.json"))
ruta_textos = os.path.join(RAIZ, "data", "textos_originales.json")
textos = json.load(open(ruta_textos))

def tr(t):
    term = t.get("localizationTerm", "")
    f = I2["terms"].get(term)
    if not f:
        return t.get("backupString", "")
    s = f[ES] or f[0] or t.get("backupString", "")
    textos[term] = s
    return s

def cls(v): return S.get(str(v.get("m_Script", {}).get("m_PathID")), v["_tipo"])
def comps(go):
    r = {}
    for c in go["m_Component"]:
        x = d.get(str(c["component"]["m_PathID"]))
        if x and x["_tipo"] == "MonoBehaviour":
            r[cls(x)] = x
    return r

RANURAS = {64: "sombrero", 256: "amuleto", 512: "tunica", 1024: "mochila", 2048: "guantes", 4096: "botas"}
DANO = {0: "fuego", 1: "frio", 2: "electrico", 3: "vida", 5: "veneno", 7: "orden", 9: "fuerza", 10: "caos"}
INMUNE = {0: "congelar", 1: "frio", 2: "fuego", 4: "arcos", 5: "veneno"}

def efecto_estado(s, dur_frames=0):
    """Efecto de estado del original -> {tipo, ...} del survivor."""
    c = cls(s)
    e = {"seg": round(dur_frames / 60.0, 2)} if dur_frames else {}
    if c == "RegenStatusEffect":
        e.update(tipo="regen", cantidad=s["amountToHeal"], cada=round(s["timeBetweenHealsFrames"] / 60.0, 3))
    elif c == "ChangeSpeedStatusEffect":
        e.update(tipo="velocidad", cantidad=round(s["addToSpeedMultiplier"], 3))
    elif c == "ElementalResistanceStatusEffect":
        e.update(tipo="resistencia", elemento=DANO.get(s["damageType"], str(s["damageType"])), cantidad=round(s["resistance"], 3))
    elif c == "TemperatureOverTimeStatusEffect":
        e.update(tipo="temperatura", ritmo=s["temperatureRate"], objetivo=round(s["targetTemperature"], 2))
    elif c == "MaxHealthStatusEffect":
        e.update(tipo="vida_max", cantidad=s["additionalMaxHealth"])
    elif c == "MultiplyDamageImpactStatusEffect":
        e.update(tipo="dano_elemento", elemento=DANO.get(s["damageType"], str(s["damageType"])), mult=round(s["multiplier"], 3))
    elif c == "StatusImmunityStatusEffect":
        e.update(tipo="inmunidad", estado=INMUNE.get(s["statusImmunityType"], str(s["statusImmunityType"])))
    elif c == "InventorySizeStatusEffect":
        e.update(tipo="mochila", cantidad=s["cellsToAdd"])
    elif c == "ReduceGunCooldownStatusEffect":
        e.update(tipo="cadencia", cantidad=round(s["gunCooldownReduction"], 3))
    elif c == "ReduceReloadTimeStatusEffect":
        e.update(tipo="recarga", cantidad=round(s["reloadReduction"], 3))
    elif c == "ReduceGunRecoilStatusEffect":
        e.update(tipo="retroceso", cantidad=round(s["gunRecoilReduction"], 3))
    elif c == "IncreaseDashForceStatusEffect":
        e.update(tipo="esquiva_distancia", cantidad=round(s["addToDashMultiplier"], 3))
    elif c == "ReduceDashPipReplenishDelayStatusEffect":
        e.update(tipo="esquiva_recarga", cantidad=round(s["dashCooldownReduction"], 3))
    else:
        e.update(tipo="otro", clase=c)
    return e

# lo que el survivor aún no tiene: el efecto llega en una versión posterior
LLEGA = {"temperatura": "0.9", "caos": "0.14", "torre": "0.11", "esquiva_distancia": "0.13", "esquiva_recarga": "0.13", "seguridad": "0.11"}
# 0.8: resistencias e inmunidades ya funcionan (los enemigos atacan con elemento)

pociones, encant, iconos = {}, {}, {}
for k, v in d.items():
    if v["_tipo"] != "GameObject":
        continue
    n = v["m_Name"]
    if not (n.startswith("item-potion-") or n.startswith("item-enchantment-")):
        continue
    c = comps(v)
    st = c.get("Inventory.Unity.StaticItem")
    if not st:
        continue
    nombre, desc = tr(st["displayName"]), tr(st["displayDescription"])
    icono = str(st["icon"]["m_PathID"])
    if n.startswith("item-potion-"):
        pid = n[len("item-potion-"):]
        p = c.get("StaticItemPotionComponent", {})
        o = {"id": pid, "nombre": nombre, "desc": desc, "pila": st["stackSize"], "valor": st["arcanaWorth"], "rareza": st["itemRarity"],
             "uso": round(p.get("potionUseFrames", 30) / 60.0, 2), "recarga": round(p.get("potionCooldownFrames", 90) / 60.0, 2), "efectos": []}
        if "HealImpactor" in c:
            o["efectos"].append({"tipo": "curar", "cantidad": c["HealImpactor"]["amount"]["nonTableValue"]})
        if "StatusEffectImpactor" in c:
            x = c["StatusEffectImpactor"]
            s = se.get(str(x["statusEffectToApply"]["m_PathID"]))
            if s:
                o["efectos"].append(efecto_estado(s, x["durationFrames"]))
        if "ReduceChaosImpactor" in c:
            o["efectos"].append({"tipo": "caos", "cantidad": c["ReduceChaosImpactor"]["amountToReduce"]})
        if "TeleportToTowerImpactor" in c:
            o["efectos"].append({"tipo": "torre"})
        if "WaterImpactor" in c:
            o["efectos"].append({"tipo": "agua", "potencia": c["WaterImpactor"]["potency"], "radio": p.get("fallOff", {}).get("maxDistance", 2.5)})
        if not nombre or not o["efectos"]:
            continue   # antídoto y limpieza: sin nombre en el cliente (objetos sin terminar)
        llega = sorted({LLEGA[e["tipo"]] for e in o["efectos"] if e["tipo"] in LLEGA})
        if llega:
            o["llega"] = llega[0]
        pociones[pid] = o
        iconos[icono] = iconos.get(icono, []) + ["pocion-" + pid]
    else:
        eid = n[len("item-enchantment-"):]
        if eid.endswith("-deprecated"):
            continue
        en = c.get("StaticItemEnchantmentComponent", {})
        s = se.get(str(en.get("enchantment", {}).get("m_PathID")))
        if not s:
            continue
        mask = en["validEquipmentTypes"]
        ef = efecto_estado(s)
        if eid.startswith("inventorySecure"):
            ef = {"tipo": "seguridad", "cantidad": ef.get("cantidad", 0)}   # en el original protege objetos al morir
        o = {"id": eid, "nombre": nombre, "desc": desc, "ranuras": [r for b, r in RANURAS.items() if mask & b], "efecto": ef}
        if ef["tipo"] in LLEGA:
            o["llega"] = LLEGA[ef["tipo"]]
        if ef.get("elemento") == "vida":
            o["llega"] = "0.16"   # las balas de vida curan a los aliados, que llegan con los NPC
        encant[eid] = o
        iconos[icono] = iconos.get(icono, []) + ["encantamiento-" + eid]

# el cliente no trae estas dos pociones en español: traducción propia (documentada en el CHANGELOG)
SIN_TRADUCIR = {"water-burst-1": ("Estallido de agua", "Crea un estallido de agua sobre ti y a tu alrededor."),
                "reduce-chaos-strong": ("Sifón de caos enorme", "Extrae una cantidad enorme de caos del mundo.")}
for k, (nom, des) in SIN_TRADUCIR.items():
    if k in pociones:
        pociones[k]["nombre"], pociones[k]["desc"] = nom, des
        pociones[k]["traduccion_propia"] = True
# diálogos del Armero (el Joven Joshua) para la tienda
for term in I2["terms"]:
    if term.startswith("Dialogue/Gunsmith-0-") or term in ("Name/NPC/Gunsmith", "Description/NPC/Gunsmith"):
        tr({"localizationTerm": term})
json.dump({"pociones": pociones, "encantamientos": encant, "_iconos": iconos}, open(os.path.join(RAIZ, "data", "objetos.json"), "w"),
          ensure_ascii=False, indent=1, sort_keys=True)
json.dump(textos, open(ruta_textos, "w"), ensure_ascii=False, indent=1, sort_keys=True)
print("pociones", len(pociones), "usables", sum(1 for p in pociones.values() if "llega" not in p),
      "| encantamientos", len(encant), "usables", sum(1 for e in encant.values() if "llega" not in e))
