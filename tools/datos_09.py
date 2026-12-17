# 0.9: mapas originales. Lee el worldgen del cliente (biomas, tiles, objetos y estructuras "region-*") y los objetos
# pre-renderizados (tools/props) y escribe data/mapas.json.
#   materiales: los tiles de suelo usados (textura, forma de borde, prioridad de dibujo, velocidad y color de minimapa)
#   regiones:   por región del port, sus biomas con tier, umbrales de suelo (Perlin), densidad, objetos y estructuras
#   objetos:    sprites (variantes con ancla), colisión, vida y categoría
#   estructuras: cuadrícula de tiles hecha a mano + objetos colocados + tipo de evento
import json, re, os
V = "/home/claude/wag/volcado/"
w = json.load(open(V + "worldgen.json")); m = json.load(open(V + "prefab_pids.json")); t = json.load(open(V + "tiles.json"))
T9 = json.load(open(V + "tiles09.json"))
PROPS = json.load(open("/home/claude/wag/props09/props.json"))
ANCLAS = json.load(open("/home/claude/wag/props09_png/anclas.json"))
by = {v.get("m_Name"): v for v in w.values()}

def nm(ref):
    p = str(ref["m_PathID"])
    if ref["m_FileID"] == 4: return m.get(p, ["?", "?"])[1]
    if ref["m_FileID"] == 0: return w.get(p, {}).get("m_Name", "?")
    if ref["m_FileID"] == 3: return t.get(p, {}).get("m_Name", "?")
    return "F%d" % ref["m_FileID"]

# ---------------------------------------------------------------- materiales de suelo
# tile del original -> (textura, forma de borde o None, prioridad de dibujo, tinte)
#   La prioridad decide qué terreno monta sobre cuál con su borde entintado (agua abajo, losas arriba).
FRIO = [0.82, 0.9, 1.05]
MAT = {
    "tile-water-deep": ("terrain-deepwater-01", None, 0, None), "tile-water-deep-cold": ("terrain-deepwater-01", None, 0, FRIO),
    "tile-fell-sludge-deep": ("terrain-sludge-deep", None, 0, None),
    "tile-water-shallow": ("terrain-water-01", None, 1, None), "tile-water-shallow-cold": ("terrain-water-01", None, 1, FRIO),
    "tile-water-shallow-steaming": ("terrain-water-01", None, 1, None), "tile-fell-sludge": ("terrain-sludge-01", None, 1, None),
    "tile-wastes-ice": ("ground-texture-ice", None, 1, None),
    "tile-fell-mud": ("ground-texture-mud-01", "ground-shape-mud-all", 2, None),
    "tile-sea-sand": ("ground-texture-sand-01", "ground-shape-sand-all", 3, None),
    "tile-blank": ("ground-texture-sand-01", "ground-shape-sand-all", 3, None),
    "tile-imperium-dirt": ("ground-texture-dirt-01", "ground-shape-dirt", 3, None), "tile-imperium-dirt-noMusic": ("ground-texture-dirt-01", "ground-shape-dirt", 3, None),
    "tile-imperium-dirt-cold": ("ground-texture-dirt-01", "ground-shape-dirt", 3, FRIO), "tile-dirt": ("ground-texture-dirt-01", "ground-shape-dirt", 3, None),
    "tile-wastes-snow-melted": ("ground-texture-dirt-01", "ground-shape-dirt", 3, FRIO),
    "tile-fell-moss": ("ground-texture-moss-01", "ground-shape-moss-all", 4, None),
    "tile-sea-salt": ("ground-texture-salt-01", "ground-shape-salt-all", 4, None),
    "tile-imperium-grass": ("ground-texture-grass", "ground-shape-grass", 5, None), "tile-imperium-grass-noMusic": ("ground-texture-grass", "ground-shape-grass", 5, None),
    "tile-imperium-grass-cold": ("ground-texture-grass", "ground-shape-grass", 5, FRIO), "tile-grass": ("ground-texture-grass", "ground-shape-grass", 5, None),
    "tile-wastes-snow": ("ground-texture-snow-01", "ground-shape-snow-all", 5, None),
    "tile-wastes-rock": ("ground-texture-coldStone-01", "ground-shape-rock", 6, None),
    "tile-sea-sandstone": ("ground-texture-sandstone", "ground-shape-sandstone-all", 6, None),
    "tile-imperium-cobblestone": ("ground-texture-cobblestone-01", "ground-shape-cobblestone-all", 7, None),
    "tile-imperium-cobblestone-noMusic": ("ground-texture-cobblestone-01", "ground-shape-cobblestone-all", 7, None),
    "tile-imperium-cobblestone-cold": ("ground-texture-cobblestone-01", "ground-shape-cobblestone-all", 7, FRIO),
    "tile-tower-floorBoards": ("ground-texture-floorboards", "ground-shape-cobblestone-all", 8, None),
    "tile-tower-stonetile": ("ground-texture-stonetile", "ground-shape-cobblestone-all", 8, None),
    "tile-tower-godsmarble-soiled": ("ground-texture-godsmarblefilthy", "ground-shape-cobblestone-all", 8, None),
    "tile-tower-iron": ("ground-texture-iron", "ground-shape-cobblestone-all", 8, None),
    "tile-tower-basalt": ("ground-texture-basalt", "ground-shape-rock", 8, None),
}
NOMBRE = {"tile-water-deep": "Agua profunda", "tile-water-shallow": "Agua", "tile-fell-sludge-deep": "Lodo profundo", "tile-fell-sludge": "Lodo",
          "tile-imperium-cobblestone": "Camino"}
TEXTURAS = sorted({v[0] for v in MAT.values()}); FORMAS = sorted({v[1] for v in MAT.values() if v[1]})
materiales = []; IDX = {}
for k in sorted(MAT, key=lambda k: (MAT[k][2], k)):
    tex, forma, prio, tinte = MAT[k]; d = T9.get(k, {})
    IDX[k] = len(materiales)
    lento = d.get("lento", 1.0)
    materiales.append(dict(id=k, tex=TEXTURAS.index(tex), forma=FORMAS.index(forma) if forma else -1, prioridad=prio, tinte=tinte or [1, 1, 1],
                           velocidad=lento, agua=k.startswith(("tile-water", "tile-fell-sludge")), profundo="deep" in k,
                           color=d.get("color") or [0.2, 0.2, 0.2], nombre=NOMBRE.get(k, "")))

# ---------------------------------------------------------------- objetos (los que tienen sprite)
def sprites(nombre):
    # render a 64 px/unidad, copiado a 48 (tools/assets_09.py): ancla y tamaño en píxeles de la imagen copiada
    return [dict(png=f"res://assets/mapa/props/{nombre}/{i}.png", ancla=[round(a[0] * 0.75, 1), round(a[1] * 0.75, 1)], tam=[round(a[2] * 0.75), round(a[3] * 0.75)])
            for i, a in enumerate(ANCLAS.get(nombre, []))]
CAT_RECURSO = ("saltDeposit", "cobaltDeposit", "imperium-iron-", "mechanaPile", "fern-resource")
CAT_COFRE = ("-chest",)
objetos = {}
def objeto(n):
    if n in objetos: return n
    if not ANCLAS.get(n): return None
    p = PROPS.get(n, {}); col = p.get("colision") or {}
    r = 0.0
    if col.get("solido"):
        r = col["radio"] if "radio" in col else min(col["caja"]) * 0.5
    tipo = "decor"
    if any(k in n for k in CAT_RECURSO): tipo = "recurso"
    elif any(k in n for k in CAT_COFRE): tipo = "cofre"
    elif "bounty" in n: tipo = "cartel"
    elif "mapAltar" in n: tipo = "altar"
    elif "chaosRift" in n: tipo = "falla"
    elif n.startswith("randomizer-book"): tipo = "libro"
    objetos[n] = dict(sprites=sprites(n), radio=round(r, 3), vida=p.get("vida"), categoria=p.get("categoria"), tipo=tipo,
                      ancho=p.get("ancho") or 1, alto=p.get("alto") or 1)
    return n

ENEMIGO = re.compile(r"-T\d")
# enemigo del original (nombre del prefab en la estructura) -> id del port (data/enemigos.json, campo entidad)
ENE = json.load(open("data/enemigos.json"))["enemigos"]
ENT = {k: v.get("entidad", "") for k, v in ENE.items()}
CULTO = {"imperium": "hierro", "fell": "plomo", "wastes": "cobalto", "barrenSea": "acero"}
def id_enemigo(n):
    for r, c in CULTO.items():
        if n.startswith("randomizer-gunslingers-" + r): return "pistolero_%s_*" % c
    if n.startswith("wastes-barbarianGunSlinger"): return "granadero_barbaro"
    mm = re.match(r"(?:gunSlinger-(\w+)|(\w+)-gunSlinger)-(pistol|rifle|shotgun|smg|sniper)", n)
    if mm:
        r = mm.group(1) or mm.group(2); a = mm.group(3).replace("sniper", "rifle")
        if "Mongo" in n or "BOSS" in n: return "molybdos"
        return "pistolero_%s_%s" % (CULTO.get(r, "hierro"), a)
    for k, v in (("darkConstr", "constructora_archimaga"), ("mageAssassin", "cazamagos_elite"), ("fellGrenadier", "granadero_paramo")):
        if k in n: return v
    base = re.sub(r"-(bounty|fragment|vs).*$", "", n)
    for k, v in ENT.items():
        if v == base: return k
    toks = base.split("-")
    for k, v in ENT.items():
        if v.split("-")[:2] == toks[:2]: return k
    return None
def estructura(rn, estructuras):
    if rn in estructuras: return rn
    v = by.get(rn)
    if not v or "width" not in v: return None
    W, H = v["width"], v["height"]
    tiles = []
    for x in v["tiles"]:
        n = nm(x) if x["m_PathID"] else ""
        tiles.append(IDX.get(n, -1) if n else -1)
    objs, guardias = [], 0
    for o in v["objects"]:
        n = nm(o["gObj"]); p = o["tilePosition"]
        if ENEMIGO.search(n) or n.startswith(("randomizer-gunslingers", "wastes-barbarianGunSlinger")):
            ide = id_enemigo(n)
            if ide is None: print("  ¿enemigo?", n); continue
            guardias += 1; objs.append(["@enemigo", round(p["x"], 2), round(p["y"], 2), ide, "BOSS" in n or "Bill" in n]); continue
        if n.startswith("chaosRift-eventRift"):
            objs.append(["@falla", round(p["x"], 2), round(p["y"], 2), n]); continue
        if n.startswith("trap-eventSpawner"):
            objs.append(["@emboscada", round(p["x"], 2), round(p["y"], 2), n]); continue
        if objeto(n): objs.append([n, round(p["x"], 2), round(p["y"], 2)])
    tipo = "decor"
    for k, tp in (("bounty", "recompensa"), ("eventRift", "falla"), ("fragment", "fragmento"), ("mapAltar", "altar"), ("surpriseEvent", "emboscada")):
        if k.lower() in rn.lower(): tipo = tp
    estructuras[rn] = dict(ancho=W, alto=H, tiles=tiles, objetos=objs, tipo=tipo, guardias=guardias)
    return rn

def grupo(n):
    v = by.get(n)
    if not v: return []
    rs = v.get("regions", [])
    if rs and isinstance(rs[0], dict) and "m_PathID" in rs[0]: return [nm(r) for r in rs]
    return []

objeto("chaosRift-eventRift-01-Eye")   # la falla del Caos se dibuja en su evento
# 0.10.2: el cartel de recompensas de cada región (en el original están en la Torre; aquí marcan el sitio del evento)
CARTEL = {"imperium": "randomizer-bounty-mechantress", "fell": "randomizer-bounty-orion", "wastes": "randomizer-bounty-kolanna", "barrenSea": "randomizer-bounty-talia"}
for c in CARTEL.values(): objeto(c)
REG = {"imperium": "imperium", "fell": "fell", "wastes": "wastes", "barrenSea": "barrenSea"}
def tier(b):
    if "start" in b: return 0
    mm = re.search(r"-(\d)-", b)
    if mm: return min(3, int(mm.group(1)))
    if "start" in b: return 0
    if "gunslinger" in b: return 2
    return 3
estructuras = {}
regiones = {}
for R in REG:
    biomas = []
    for b in sorted(n for n in by if n and n.startswith(f"biome-{R}-") and "bridge" not in n):
        v = by[b]
        suelo = [[IDX.get(nm(g["tile"]), IDX["tile-imperium-grass"]), round(g["threshold"], 3)] for g in v["groundTiles"]]
        obs = []
        for o in v["objects"]:
            n = nm(o["worldObj"])
            if objeto(n) and o["density"] > 0: obs.append([n, round(o["density"], 3)])
        ests = []
        for r in v["regions"]:
            for rd in r["regionData"]:
                n = nm(rd); lista = grupo(n) if n.startswith("regiongroup") else [n]
                for x in lista:
                    if "chasm" in x: continue   # los abismos del original no entran (atraparían al jugador)
                    if estructura(x, estructuras): ests.append([x, round(max(r["density"], 0.05) / len(lista), 3)])
        biomas.append(dict(id=b, tier=tier(b), suelo=suelo, perlin=round(v["groundPerlinScale"], 4), densidad=round(v["objectDensity"], 4),
                           objetos=obs, estructuras=ests))
    eventos = {}
    for tp, k in (("recompensa", "bounty"), ("falla", "eventRift"), ("fragmento", "fragment"), ("altar", "mapAltar"), ("emboscada", "surpriseEvent")):
        lista = sorted(n for n in by if n and n.startswith("region-") and k.lower() in n.lower() and (f"-{R}-" in n or n.endswith("-" + R))
                       and "UNUSED" not in n and "zDEL" not in n and "boss" not in n.lower() and "-vs" not in n)
        eventos[tp] = [x for x in lista if estructura(x, estructuras)]
    regiones[R] = dict(biomas=biomas, eventos=eventos)
    print(R, "biomas", len(biomas), "eventos", {k: len(v) for k, v in eventos.items()})

# la estatuaria del Imperium de la 0.1 se queda como decorado extra de sus ruinas
DECOR_01 = ["statue-broken", "godsmarble-pillar-01", "statue-magus", "statue-solus", "statue-alchemi"]

out = dict(
    _nota="0.9: generado por tools/datos_09.py desde el worldgen del cliente. Tile = 1 unidad; en pantalla, 32 px de ancho y 32·sin(40°) de alto (cámara del original inclinada 40°).",
    ppu_props=48, carteles=CARTEL, texturas=TEXTURAS, formas=FORMAS, materiales=materiales, regiones=regiones, objetos=objetos, estructuras=estructuras, decor_01=DECOR_01,
)
json.dump(out, open("data/mapas.json", "w"), ensure_ascii=False, separators=(",", ":"))
print("materiales", len(materiales), "texturas", len(TEXTURAS), "formas", len(FORMAS), "objetos", len(objetos), "estructuras", len(estructuras),
      "KB", os.path.getsize("data/mapas.json") // 1024)
