# 0.23: contenido restante I. Amplía mejoras.json, balas.json, familias_armas.json, jefes.json y torre.json:
# - balas que faltaban: orden (repair) I–V, electrificante (shocker) I–V, curativa (life), reanimación I–II e
#   invocación de suelo (la ardiente IV–V del cliente es la bala interna de la Corona Roja y sigue fuera);
# - 14 pólvoras que faltaban (las 5 de relleno del cliente, «base», «random», «wavy», «removedamage» y la búsqueda
#   de aliados, siguen fuera);
# - armas de jefe (Propagaplagas, Martillo de Solus, Tercer ojo, Acusación y Wallace con sus fases) y 33 armas
#   raras del original con sus niveles e iconos (sprites gun-* del cliente, sacados con /tmp/ext23/ext_tex.py);
# - recetas especiales de la investigación: estaciones de investigación (bono de daño de su elemento en la partida)
#   y venenos (pociones arrojadizas del Caldero).
import json, os
from PIL import Image
M = json.load(open("data/mejoras.json")); B = json.load(open("data/balas.json")); F = json.load(open("data/familias_armas.json"))
A = json.load(open("data/armas.json")); I = json.load(open("data/investigacion.json"))["recetas"]

# ---------------------------------------------------------------- balas
M["familias"].update({
    "repair": {"color": "ffe6a0", "nombre_corto": "Orden", "sonido": "disparo"},
    "shocker": {"color": "9fc4ff", "nombre_corto": "Electrificante", "sonido": "disparo_chispa"},
    "life": {"color": "9cff9c", "nombre_corto": "Curativa", "sonido": "disparo"},
    "resurrection": {"color": "f6f0b0", "nombre_corto": "Reanimación", "sonido": "disparo"},
    "summon-ground": {"color": "b08a5a", "nombre_corto": "Suelo", "sonido": "disparo"},
})
ROM = ["I", "II", "III", "IV", "V"]
for n in range(1, 6):
    k = "shocker-%d" % n
    if k in B: B[k]["nombre"] = "Bala electrificante " + ROM[n - 1]
for n in range(1, 3):
    k = "resurrection-%d" % n
    if k in B: B[k]["nombre"] = "Bala de reanimación " + ROM[n - 1]
B["summon-ground"]["desc"] = "Invoca una losa de suelo: frena a los enemigos que la pisan y tapa los abismos (puente)."
B["life"]["desc"] = "Una bala que cura a lo que impacta. En el survivor, cada impacto te cura a ti una parte."
B["resurrection-1"]["desc"] = B["resurrection-2"]["desc"] = "Reanima a un enemigo herido de muerte como aliado durante un rato (solo enemigos comunes con poca vida)."
# ---------------------------------------------------------------- pólvoras
NUEVAS = ["addhealovertime", "applyinitialforce", "homing-chaos", "homing-wavy", "oil-grounding", "passthrough", "removefear", "removefire",
          "removepoison", "stasis-on-summoned", "summonedEntityDuration", "summonedEntityHealth", "trail-order", "trail-summon-ground"]
for f in NUEVAS:
    if f not in M["polvoras"]["jugables"]: M["polvoras"]["jugables"].append(f)
M["polvoras"]["_nota"] = M["polvoras"].get("_nota", "") + " 0.23: +14 familias (quedan fuera 5 de relleno del cliente)."
M["polvoras"]["afinidad"].update({"life": ["addhealovertime", "removefire", "removepoison", "removefear"], "summon": ["summonedEntityDuration", "summonedEntityHealth", "stasis-on-summoned", "applyinitialforce"],
                                  "repair": ["trail-order", "homing-chaos"], "oil": ["oil-grounding"]})
P = json.load(open("data/polvoras.json"))
P["removefire"]["nombre"] = "Pólvora apagafuegos"; P["removefire"]["desc"] = "Cada disparo te quita el fuego de encima."
P["removepoison"]["nombre"] = "Pólvora antídoto"; P["removepoison"]["desc"] = "Cada disparo te quita el veneno."
P["removefear"]["nombre"] = "Pólvora de valor"; P["removefear"]["desc"] = "Cada disparo te quita el frío y la congelación."
for k in P:
    if P[k]["familia"] == "applyinitialforce":
        P[k]["desc"] = "Las invocaciones de esta bala salen rodando (pedruscos y esferas) y los impactos empujan más."
json.dump(P, open("data/polvoras.json", "w"), ensure_ascii=False, indent=1, sort_keys=True)

# ---------------------------------------------------------------- armas de jefe y raras
os.makedirs("assets/iconos/armas", exist_ok=True)
def icono(src, aids):
    ruta = "/tmp/armas23/%s.png" % src
    if not os.path.exists(ruta): print("sin icono", src); return
    im = Image.open(ruta).convert("RGBA"); im = im.crop(im.getbbox()); im.thumbnail((128, 128), Image.LANCZOS)
    for a in aids: im.save("assets/iconos/armas/%s.png" % a)
POSE = {"pistol": "pistol", "rifle": "rifle", "shotgun": "shotgun", "smg": "smg", "smg2h": "tommygun", "mortar": "mortar", "minigun": "minigun"}
def fam(fid, tipo, niveles, icon, jefe=False):
    niv = [a for a in niveles if a in A]
    if not niv: print("sin niveles", fid); return
    F[fid] = {"nombre": A[niv[-1]]["nombre"], "niveles": niv, "especial": True, "rara": not jefe, "jefe": jefe, "pose": POSE[tipo]}
    icono(icon, niv)
fam("jefe_orion", "minigun", ["minigun-orion-base", "minigun-orion-2", "minigun-orion-3", "minigun-orion-4", "minigun-orion-5"], "boss-gun-orion", True)
fam("jefe_kolanna", "mortar", ["mortar-kolanna-base", "mortar-kolanna-phase3", "mortar-kolanna-phase4", "mortar-kolanna-phase5"], "boss-gun-kolanna", True)
fam("jefe_talia", "rifle", ["rifle-huntress-base", "rifle-huntress-phase4", "rifle-huntress-phase5"], "boss-gun-talia", True)
fam("jefe_osiris", "pistol", ["pistol-osiris-base", "pistol-osiris-phase5"], "boss-gun-osiris", True)
F["wallace"]["niveles"] = ["shotgun-mechantress-base"] + ["shotgun-mechantress-phase%d" % i for i in range(1, 6)]
F["wallace"]["jefe"] = True
icono("boss-gun-isa", F["wallace"]["niveles"])
R = lambda base, a, b: ["%s-%d" % (base, i) for i in range(a, b + 1)]
RARAS = [
    ("pistol", "pistol-artdeco", 1, 5, "gun-pistol-artdeco"), ("pistol", "pistol-demon", 1, 5, "gun-pistol-demonic"), ("pistol", "pistol-zodiac", 1, 5, "gun-pistol-zodiac"),
    ("pistol", "pistol-repair", 1, 5, "gun-pistol-repair"), ("pistol", "pistol-heart", 1, 5, "gun-pistol-heart"), ("pistol", "pistol-magnum", 1, 5, "gun-pistol-magnum"),
    ("pistol", "pistol-handcannon", 4, 5, "gun-pistol-handcannon"), ("pistol", "pistol-barnacle", 4, 5, "gun-pistol-barnacle"), ("pistol", "pistol-dragon", 5, 5, "gun-pistol-dragon"),
    ("pistol", "pistol-godsmarble", 5, 5, "gun-pistol-godsmarble"), ("pistol", "pistol-lava", 5, 5, "gun-pistol-lava"), ("pistol", "pistol-star", 5, 5, "gun-pistol-star"),
    ("rifle", "rifle-artdeco", 1, 5, "gun-rifle-artdeco"), ("rifle", "rifle-crystal", 1, 5, "gun-rifle-crystal"), ("rifle", "rifle-demonic", 1, 5, "gun-rifle-demonic"),
    ("rifle", "rifle-zodiac", 1, 5, "gun-rifle-zodiac"), ("rifle", "rifle-repair", 1, 5, "gun-rifle-repair"), ("rifle", "rifle-ice", 3, 5, "gun-rifle-ice"),
    ("rifle", "rifle-vulf", 3, 5, "gun-rifle-vulfsniper"), ("rifle", "rifle-fishskull", 4, 5, "gun-rifle-fishskull"),
    ("shotgun", "shotgun-artdeco", 1, 5, "gun-shotgun-artdeco"), ("shotgun", "shotgun-demonic", 1, 5, "gun-shotgun-demonic"), ("shotgun", "shotgun-zodiac", 1, 5, "gun-shotgun-zodiac"),
    ("shotgun", "shotgun-repair", 1, 5, "gun-shotgun-repair"), ("shotgun", "shotgun-electric", 1, 5, "gun-shotgun-electric"), ("shotgun", "shotgun-sawedoff", 1, 5, "gun-shotgun-sawedoff"),
    ("shotgun", "shotgun-poison", 2, 5, "gun-shotgun-poison"), ("shotgun", "shotgun-serpent", 2, 5, "gun-shotgun-serpent"), ("shotgun", "shotgun-bejeweled", 3, 5, "gun-shotgun-bejeweled"),
    ("smg", "smg-artdeco", 1, 5, "gun-smg-artdeco"), ("smg", "smg-demonic", 1, 5, "gun-smg-demonic"), ("smg", "smg-zodiac", 1, 5, "gun-smg-zodiac"),
    ("smg", "smg-repair", 1, 5, "gun-smg-repair"), ("smg", "smg-rotten", 2, 5, "gun-smg-rotten"), ("smg", "smg-ice", 3, 5, "gun-smg-ice"), ("smg", "smg-fire", 4, 5, "gun-smg-fire"),
    ("smg", "smg-soul", 5, 5, "gun-smg-soul"), ("smg2h", "smg2h-artdeco", 1, 4, "gun-smg-2h-artdeco"),
    ("mortar", "mortar-demonic", 1, 5, "gun-mortar-demon"), ("mortar", "mortar-repair", 1, 5, "gun-mortar-repair"), ("mortar", "mortar-rotten", 1, 5, "gun-mortar-mushroom"),
]
for tipo, base, a, b, ic in RARAS:
    fam("r_" + base.replace("-", "_"), tipo, R(base, a, b), ic)
# la Esquirol completa (minigun 1–5) y la Revientacultos (1–5)
F["minigun"]["niveles"] = R("minigun", 1, 5); icono("icon-minigun-iron", F["minigun"]["niveles"])
F["tommygun"]["niveles"] = ["smg2h-tommygun-1"] + R("smg2h-tommygun", 2, 5); icono("gun-smg-tommy", F["tommygun"]["niveles"])
for f in ("redcrown", "minigun", "tommygun"):
    F[f].setdefault("pose", {"redcrown": "shotgun", "minigun": "minigun", "tommygun": "tommygun"}[f])
json.dump(F, open("data/familias_armas.json", "w"), ensure_ascii=False, indent=1)
# las pruebas de los Jinetes dan su arma de jefe
J = json.load(open("data/jefes.json"))
for k, f in (("orion", "jefe_orion"), ("kolanna", "jefe_kolanna"), ("talia", "jefe_talia")):
    J["jefes"][k]["arma"] = f
json.dump(J, open("data/jefes.json", "w"), ensure_ascii=False, indent=1)
# ---------------------------------------------------------------- recetas especiales
T = json.load(open("data/torre.json"))
EST = {"building-fire": "fuego", "building-frost": "frio", "building-lightning": "electrico", "building-poison": "veneno",
       "building-fear": "miedo", "building-force": "fuerza", "building-order": "orden", "building-life": "vida"}
T["estaciones_investigacion"] = {r: {"elemento": e, "bono": 0.06, "nombre": I[r]["nombre"]} for r, e in EST.items() if r in I}
T["venenos"] = {
    "mindpoison-01": {"nombre": I["mindpoison-01"]["nombre"], "coste": {"helecho": 2, "ojos": 1}, "pilas": 3, "radio": 120, "miedo": 2.0},
    "poison-02": {"nombre": I["poison-02"]["nombre"], "coste": {"helecho": 3, "vitae": 1}, "pilas": 5, "radio": 130},
    "poison-03": {"nombre": I["poison-03"]["nombre"], "coste": {"helecho": 4, "vitae": 2}, "pilas": 8, "radio": 150},
    "poison-04": {"nombre": I["poison-04"]["nombre"], "coste": {"helecho": 4, "vitae": 2, "caos": 1}, "pilas": 12, "radio": 170},
}
# los venenos son pociones arrojadizas: se preparan en el Caldero (receta investigada o encontrada)
O = json.load(open("data/objetos.json"))
for vid, v in T["venenos"].items():
    T["pociones"][vid] = v["coste"]
    ef = {"tipo": "veneno", "pilas": v["pilas"], "radio": v["radio"]}
    if "miedo" in v: ef["miedo"] = v["miedo"]
    O["pociones"][vid] = {"desc": I[vid]["desc"] + " Lánzala y envenena a los enemigos de alrededor.", "efectos": [ef], "id": vid, "nombre": v["nombre"], "pila": 5,
                          "rareza": 1 + int(vid[-1]) // 2 if vid[-1].isdigit() else 1, "recarga": 1.5, "uso": 0.3, "valor": 8 + v["pilas"]}
    im = Image.open("assets/iconos/objetos/pocion-resistPoison-weak.png").convert("RGBA")
    tinte = {"mindpoison-01": (170, 110, 255), "poison-02": (120, 220, 80), "poison-03": (60, 170, 60), "poison-04": (40, 90, 40)}[vid]
    px = im.load()
    for x in range(im.width):
        for y in range(im.height):
            r, g, b, a = px[x, y]
            if a > 0 and abs(r - g) + abs(g - b) > 40:   # solo el líquido (lo que tiene color), no el cristal ni el contorno
                l = (r + g + b) / 765.0
                px[x, y] = (int(tinte[0] * l * 1.4) % 256, int(tinte[1] * l * 1.4) % 256, int(tinte[2] * l * 1.4) % 256, a)
    im.save("assets/iconos/objetos/pocion-%s.png" % vid)
json.dump(O, open("data/objetos.json", "w"), ensure_ascii=False, indent=1)
json.dump(T, open("data/torre.json", "w"), ensure_ascii=False, indent=1)
json.dump(M, open("data/mejoras.json", "w"), ensure_ascii=False, indent=1)
json.dump(B, open("data/balas.json", "w"), ensure_ascii=False, indent=1, sort_keys=True)
print("familias de armas", len(F), "raras", sum(1 for f in F.values() if f.get("rara")), "jefe", sum(1 for f in F.values() if f.get("jefe")),
      "pólvoras jugables", len(M["polvoras"]["jugables"]), "balas", len(M["familias"]))
