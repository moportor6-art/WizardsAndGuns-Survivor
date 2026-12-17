#!/usr/bin/env python3
"""0.6: objetos del original -> data/objetos.json y encantamientos -> data/mejoras.json (pasivas).

- Las 18 pociones (recipe-potion-*) con su nombre y descripción originales y su efecto en el survivor.
- Los 43 encantamientos (recipe-enchantment-*) agrupados por efecto como mejoras pasivas con niveles.
- Cofres (madera y hierro), objetos de un uso y el Armero (tienda) con sus diálogos originales.
Los iconos salen de /home/claude/wag/iconos_items (extraídos del cliente).
"""
import json, os, re, shutil
from PIL import Image
V = os.environ.get("WAG_VOLCADO", "/home/claude/wag/volcado")
ICON = os.environ.get("WAG_ICONOS", "/home/claude/wag/iconos_items")
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
I2 = json.load(open(f"{V}/i2.json")); ES = I2["langs"].index("ES")
textos = json.load(open(os.path.join(RAIZ, "data", "textos_originales.json")))
items = json.load(open(f"{V}/items.json"))
S = json.load(open(f"{V}/scripts.json"))

def tr(term, respaldo=""):
    f = I2["terms"].get(term)
    if not f:
        return respaldo
    t = f[ES] or f[0] or respaldo
    textos[term] = t
    return t

def cls(v): return S.get(str(v.get("m_Script", {}).get("m_PathID")), v["_tipo"])
item_txt = {}
for k, g in items.items():
    if g["_tipo"] != "GameObject":
        continue
    for c in g.get("m_Component", []):
        v = items.get(str(c["component"]["m_PathID"]))
        if v and cls(v) == "Inventory.Unity.StaticItem":
            item_txt[g["m_Name"]] = (tr(v["displayName"]["localizationTerm"], v["displayName"].get("backupString", "")),
                                     re.sub(r"\s+", " ", tr(v["displayDescription"]["localizationTerm"], v["displayDescription"].get("backupString", ""))))

def icono(nombre_item, destino):
    src = os.path.join(ICON, nombre_item + ".png")
    if not os.path.exists(src):
        return False
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    im = Image.open(src).convert("RGBA")
    im.thumbnail((96, 96), Image.LANCZOS)
    im.save(destino)
    return True

# ---------------------------------------------------------------- pociones
# receta -> (objeto del cliente, efecto en el survivor). Los efectos que no existen en un survivor se adaptan y se dice cómo.
POCIONES = {
    "healing-1": ("item-potion-healing-01", {"curar": 0.15}, 40),
    "healing-2": ("item-potion-healing-02", {"curar": 0.30}, 80),
    "healing-3": ("item-potion-healing-03", {"curar": 0.55}, 140),
    "healing-4": ("item-potion-healing-04", {"curar": 1.0}, 220),
    "regen": ("item-potion-regen-weak", {"regenerar": 0.4, "seg": 20}, 70),
    "coffee-1": ("item-potion-coffee-1", {"velocidad": 0.2, "seg": 20}, 40),
    "coffee-2": ("item-potion-coffee-2", {"velocidad": 0.3, "seg": 40}, 70),
    "coffee-3": ("item-potion-coffee-3", {"velocidad": 0.4, "seg": 90}, 120),
    "speedUp-1": ("item-potion-speedUp-1", {"velocidad": 0.7, "seg": 8}, 60),
    "resistPoison": ("item-potion-resistPoison-weak", {"resistir": 0.35, "seg": 30}, 70),
    "cooling": ("item-potion-cooling-weak", {"onda_frio": 260}, 60),
    "warming": ("item-potion-warming-weak", {"onda_fuego": 260}, 60),
    "water-burst-1": ("item-potion-water-burst-1", {"onda_agua": 300}, 50),
    "reduce-chaos-weak": ("item-potion-reduce-chaos-weak", {"limpiar": 380, "calma_oleadas": 15}, 90),
    "reduce-chaos-med": ("item-potion-reduce-chaos-med", {"limpiar": 600, "calma_oleadas": 30}, 160),
    "reduce-chaos-strong": ("item-potion-reduce-chaos-med", {"limpiar": 1000, "calma_oleadas": 45}, 240),
    "teleport-to-tower": ("item-potion-teleport-to-tower", {"teletransporte": 1100, "invulnerable": 3.0}, 110),
    "end-the-world": ("item-potion-end-the-world", {"limpiar": 99999, "oleadas_x2": 60}, 150),
}
ADAPTADO = {
    "resistPoison": "En el survivor: recibes un 35 % menos de daño durante 30 s.",
    "cooling": "En el survivor: una onda helada enfría a los enemigos de alrededor.",
    "warming": "En el survivor: una onda de calor prende a los enemigos de alrededor.",
    "water-burst-1": "Moja y empuja a los enemigos de alrededor (los mojados reciben más daño eléctrico).",
    "reduce-chaos-weak": "En el survivor: borra a los enemigos cercanos y calma las oleadas 15 s.",
    "reduce-chaos-med": "En el survivor: borra a los enemigos de alrededor y calma las oleadas 30 s.",
    "reduce-chaos-strong": "En el survivor: borra a los enemigos de la pantalla y calma las oleadas 45 s.",
    "teleport-to-tower": "En el survivor: te lleva lejos del peligro y te protege 3 s.",
    "end-the-world": "En el survivor: acaba con todos los enemigos normales, pero las oleadas se duplican 60 s.",
}
pociones = {}
for pid, (it, ef, precio) in POCIONES.items():
    n, desc = item_txt.get(it, ("", ""))
    if pid == "reduce-chaos-strong":
        n, desc = "Sifón de caos enorme", "Una intrincada pieza de un puzle que extrae muchísimo caos del mundo para hacerte ganar tiempo."
    if pid == "water-burst-1" and (not n or n == "Water Burst"):
        n, desc = "Estallido de agua", "Crea un estallido de agua a tu alrededor."
    if ADAPTADO.get(pid):
        desc = (desc + " " + ADAPTADO[pid]).strip()
    icono(it, os.path.join(RAIZ, "assets/iconos/pociones/%s.png" % pid))
    pociones[pid] = {"id": pid, "nombre": n, "desc": desc, "efecto": ef, "precio": precio, "item": it}

# ---------------------------------------------------------------- encantamientos (43 recetas)
# familia: (efecto, por_nivel, max, activo, icono, nombre, recetas)
ENC = {
    "fuego": (["all-damage-fire-1"], "item-enchantment-damage-fire"),
    "frio": (["all-damage-cold-1"], "item-enchantment-damage-cold"),
    "electrico": (["all-damage-lightning-1"], "item-enchantment-damage-lightning"),
    "veneno": (["all-damage-poison-1"], "item-enchantment-damage-poison"),
    "fuerza": (["all-damage-force-1"], "item-enchantment-damage-force"),
    "vida_balas": (["all-damage-life-1"], "item-enchantment-damage-life"),
    "orden": (["all-damage-order-1"], "item-enchantment-damage-order"),
    "vida": (["robe-maxHealth-1", "robe-maxHealth-2", "robe-maxHealth-3", "robe-maxHealth-4", "robe-maxHealth-5", "all-maxHealth-1"], "item-enchantment-robe-maxHealth-2"),
    "regen": (["amulet-regen-1", "amulet-regen-2", "amulet-regen-3", "amulet-regen-4"], "item-enchantment-amulet-regen-1"),
    "movimiento": (["boots-moveSpeed-1"], "item-enchantment-movementSpeed-1"),
    "cadencia": (["gloves-gunCooldown"], "item-enchantment-gunCooldown"),
    "recarga": (["gloves-reloadTime"], "item-enchantment-reloadTime"),
    "retroceso": (["gloves-gunRecoilReduction"], "item-enchantment-gunRecoilReduction"),
    "mochila": (["backpack-size-1", "backpack-size-2", "backpack-size-3", "backpack-size-4"], "item-enchantment-inventorySize-1"),
    "mochila_segura": (["backpack-secure-1", "backpack-secure-2"], "item-enchantment-inventorySecure-2"),
    "esquiva": (["boots-dodgeCooldown"], "item-enchantment-dodgeCooldown"),
    "esquiva_larga": (["boots-dashForce"], "item-enchantment-dashForce"),
    "resist_fuerza": (["all-resist-force-1"], "item-enchantment-resistForce"),
    "resist_fuego": (["all-resist-fire-1"], "item-enchantment-resistFire"),
    "resist_frio": (["all-resist-cold-1"], "item-enchantment-resistCold"),
    "resist_electrico": (["all-resist-lightning-1"], "item-enchantment-resistElectricity"),
    "resist_veneno": (["all-resist-poison-1"], "item-enchantment-resistPoison"),
    "resist_caos": (["all-resist-chaos-1"], "item-enchantment-resistChaos"),
    "inmune_arcos": (["all-immune-arcs-1"], "item-enchantment-immuneArcs"),
    "inmune_quemadura": (["all-immune-burning-1"], "item-enchantment-immuneBurning"),
    "inmune_enfriar": (["all-immune-chill-1"], "item-enchantment-immuneChill"),
    "inmune_congelar": (["all-immune-freeze-1"], "item-enchantment-immuneFreeze"),
    "inmune_veneno": (["all-immune-poison-1"], "item-enchantment-immunePoison"),
    "caminante": (["boots-swampwalking", "boots-temporaryground", "boots-waterwalking"], "item-enchantment-swampwalking"),
}
# efecto en el survivor: (por_nivel, max, activo, texto del efecto por nivel, cuándo llega si no está activo)
EFECTO = {
    "vida_balas": (0.2, 3, True, "+{p}% de curación de las balas de vida", ""),
    "orden": (0.15, 5, True, "+{p}% de daño y curación de las balas de orden (reparación y resurrección)", ""),
    "vida": (0.15, 6, True, None, ""),
    "retroceso": (0.08, 3, True, "+{p}% de velocidad y alcance de las balas", ""),
    "mochila": (3, 4, True, "+3 huecos en la mochila (y +1 hueco de poción en los niveles 2 y 4)", ""),
    "mochila_segura": (0.125, 2, True, "Si caes, conservas un {p}% más de la arcana (al nivel 2, toda)", ""),
    "esquiva": (2.0, 3, True, "Esquivas solo un golpe cada {e} s (−2 s por nivel)", ""),
    "esquiva_larga": (1.0, 1, True, "Al esquivar sales despedido y corres más rápido 1,5 s", ""),
    "resist_fuerza": (0.08, 3, True, "−{p}% de daño de golpes y disparos (todo el daño del Imperium es físico)", ""),
}
for k in ["resist_fuego", "resist_frio", "resist_electrico", "resist_veneno"]:
    EFECTO[k] = (0.15, 3, False, "−{p}% de daño de ese elemento", "0.8 (enemigos con ataques de elementos)")
EFECTO["resist_caos"] = (0.15, 3, False, "−{p}% de daño de caos", "0.14 (el Caos)")
for k in ["inmune_arcos", "inmune_quemadura", "inmune_enfriar", "inmune_congelar", "inmune_veneno"]:
    EFECTO[k] = (1.0, 1, False, "Inmunidad a ese estado", "0.8 (enemigos con ataques de elementos)")
EFECTO["caminante"] = (1.0, 3, False, "Caminar sobre agua, pantano y vacío", "0.9 (mapas originales)")

mej = json.load(open(os.path.join(RAIZ, "data", "mejoras.json")))
pas = mej["pasivas"]
total = 0
for fam, (recs, it) in ENC.items():
    total += len(recs)
    n, desc = item_txt.get(it, ("", ""))
    p = pas.get(fam, {})
    p["recetas"] = ["recipe-enchantment-" + r for r in recs]
    if fam not in pas or fam in EFECTO:
        pn, mx, act, txt, cuando = EFECTO[fam]
        p.update({"nombre": n, "por_nivel": pn, "max": mx, "activo": act, "icono": it})
        if txt:
            p["efecto"] = txt
        if cuando:
            p["llega"] = cuando
    p.setdefault("activo", True)
    p["desc"] = desc
    icono(it, os.path.join(RAIZ, "assets/iconos/pasivas/%s.png" % fam))
    pas[fam] = p
assert total == 43, total
json.dump(mej, open(os.path.join(RAIZ, "data", "mejoras.json"), "w"), ensure_ascii=False, indent=1, sort_keys=True)

# ---------------------------------------------------------------- cofres, objetos de un uso y el Armero
def dialogo(prefijo):
    return [v[ES] for k, v in sorted(I2["terms"].items()) if k.startswith(prefijo) and v[ES]]
for k in I2["terms"]:
    if k.startswith("Dialogue/Gunsmith-0-"):
        tr(k)
objetos = {
    "_nota": "Generado por tools/datos_06.py",
    "pociones": pociones,
    "cofres": {
        "madera": {"nombre": "Cofre de madera", "sprite": "res://assets/objetos/cofre_madera.png", "premios": [1, 2], "oro": [20, 45],
                   "pesos": {"pocion": 5, "oro": 4, "pasiva": 3, "polvora": 2, "imantar": 1}},
        "hierro": {"nombre": "Cofre de hierro", "sprite": "res://assets/objetos/cofre_hierro.png", "premios": [2, 3], "oro": [60, 120],
                   "pesos": {"pocion": 4, "pasiva": 5, "polvora": 3, "subir": 3, "oro": 2}},
        "cada_seg": 150, "prob_elite": 0.35, "prob_enemigo": 0.0015,
    },
    "un_uso": {
        "imantar": {"nombre": "Piedra imán", "desc": "Atrae al instante toda la experiencia y el oro del mapa.", "icono": ""},
        "bolsa_oro": {"nombre": "Bolsa de oro", "desc": "Un puñado de monedas para el Armero.", "icono": ""},
    },
    "armero": {
        "nombre": tr("Name/NPC/Gunsmith", "Armero"),
        "minutos": [4, 11, 17, 24],
        "dura": 75,
        "saludos": dialogo("Dialogue/Gunsmith-0-greeting-"),
        "despedidas": dialogo("Dialogue/Gunsmith-0-farewell-"),
        "frases": dialogo("Dialogue/Gunsmith-0-interaction-") + dialogo("Dialogue/Gunsmith-0-dialogue-"),
        "precios": {"bala": 90, "polvora": 70, "pasiva": 120, "subir": 110, "arma": 260, "venta": 0.5},
        "ofertas": 6,
    },
}
json.dump(objetos, open(os.path.join(RAIZ, "data", "objetos.json"), "w"), ensure_ascii=False, indent=1)
json.dump(textos, open(os.path.join(RAIZ, "data", "textos_originales.json"), "w"), ensure_ascii=False, indent=1, sort_keys=True)
print("pociones", len(pociones), "encantamientos (recetas)", total, "familias", len(ENC),
      "activas", sum(1 for f in ENC if pas[f].get("activo", True)))
print("armero:", objetos["armero"]["nombre"], len(objetos["armero"]["saludos"]), "saludos")
