#!/usr/bin/env python3
"""0.10.2: copia al proyecto los efectos pre-renderizados (simular_vfx.py) de las familias de bala que usa el port
y escribe data/efectos.json: por efecto sus fotogramas, y por familia de bala del port su efecto del original."""
import json, os, re, shutil
SRC = "/home/claude/wag/vfx_png"
M = json.load(open(SRC + "/efectos.json"))
FAM = {"calm": "Calm", "charm": "Charm", "cold": "Frost", "damage": "Damage", "fear": "Fear", "fire": "Fire", "force": "Force",
       "freeze": "Freeze", "lightning": "LightningStrike", "spark": "Lightning", "oil": "Oil", "poison": "Poison",
       "poison-finisher-delirium": "Delirium", "poison-finisher-sepsis": "Sepsis", "poison-finisher-toxicbreath": "PoisonGas",
       "stasis": "Stasis", "stunning": "Stun", "summon-boulder": "SummonStone", "summon-icewall": "SummonIce",
       "summon-metal-sphere": "SummonMetal", "summon-thornbush": "SummonThorns", "teleport": "Teleport", "water": "Water", "woodBullet": "Damage",
       # bala ardiente (fuego de pistola) y electrificante usan los del fuego y la chispa; vida/orden/resurrección/tierra, los suyos
       "gun-fire": "Fire", "shocker": "Lightning", "life": "Life", "repair": "Repair", "resurrection": "Resurrection",
       "summon-ground": "SummonGround"}
usados = set(FAM.values())
os.makedirs("assets/efectos", exist_ok=True)
for f in os.listdir("assets/efectos"):
    if f.endswith(".png"): os.remove("assets/efectos/" + f)
efectos = {}
for n, d in M.items():
    pref = re.sub(r"-0?\d$", "", n.rsplit("-", 1)[0])
    if pref not in usados: continue
    shutil.copy(f"{SRC}/{n}.png", f"assets/efectos/{n}.png")
    d = dict(d); d["png"] = f"res://assets/efectos/{n}.png"; efectos[n] = d
# por familia y tipo, la lista de niveles 1..5 (o el único que haya)
familias = {}
for fam, pref in FAM.items():
    t = {}
    for tipo in ("Muzzle", "Hit", "Projectile"):
        niv = []
        for i in range(1, 6):
            for n in (f"{pref}-{i}-{tipo}", f"{pref}-0{i}-{tipo}"):
                if n in efectos: niv.append(n); break
        if not niv and f"{pref}-{tipo}" in efectos: niv = [f"{pref}-{tipo}"]
        if niv: t[tipo] = niv
    familias[fam] = t
# el rayo (golpe de rayo) usa el disparo de la chispa
familias["lightning"].setdefault("Muzzle", familias["spark"].get("Muzzle", []))
json.dump({"_nota": "0.10.2: generado por tools/vfx/assets_vfx.py. Efectos de partículas del original pre-renderizados (tools/vfx).",
           "efectos": efectos, "familias": familias}, open("data/efectos.json", "w"), ensure_ascii=False, indent=1)
tam = sum(os.path.getsize("assets/efectos/" + f) for f in os.listdir("assets/efectos"))
print("efectos", len(efectos), "familias", len(familias), "MB", round(tam / 1e6, 1))
print({k: {t: len(v) for t, v in x.items()} for k, x in familias.items()})
