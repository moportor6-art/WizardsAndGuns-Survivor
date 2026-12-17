# 0.20: NPC e historia I. Escribe data/historia.json y assets/historia/:
# - los NPC del original (retratos del cliente) y dónde aparecen (la Torre o el mapa de una región);
# - los diálogos en español del cliente (i2), agrupados en conversaciones (139), con la etapa de la historia
#   desde la que se pueden oír;
# - las 16 misiones de la historia con sus pasos, comprobados con el progreso;
# - las cinemáticas (Oculus, final bueno y final malo) y el Batel del Vacío (Voidskimmer) con sus 4 piezas.
# Retratos sacados con /home/claude/wagtools/ext_nombres.py a /tmp/npc20 (ver ROADMAP).
import json, os, re, shutil
from PIL import Image
t = json.load(open("/home/claude/wag/volcado/i2.json"))["terms"]
es = lambda k, d="": (t.get(k) or [""] * 5)[4] or d
SRC = "/tmp/npc20"
os.makedirs("assets/historia", exist_ok=True)

def retrato(src, dst, tam=192):
    im = Image.open(src).convert("RGBA"); im = im.crop(im.getbbox()); im.thumbnail((tam, tam), Image.LANCZOS); im.save(dst)

def retrato_sprite(spr, dst, tam=192):   # primer cuadro de la animación idle de un jefe
    m = json.load(open("assets/sprites/%s/meta.json" % spr))["anims"]["idle"]
    im = Image.open("assets/sprites/%s/idle.png" % spr).convert("RGBA").crop((0, 0, m["w"], m["h"]))
    im = im.crop(im.getbbox()); im.thumbnail((tam, tam), Image.LANCZOS); im.save(dst)

NPC = {   # id: nombre, retrato, marco de la viñeta, dónde vive
    "hilda": {"nombre": "Hilda", "img": "hilda", "marco": "dialogue-hilda", "donde": "torre"},
    "criptomante": {"nombre": es("Name/NPC/Cryptomancer", "Criptomante"), "img": "cryptomancer", "marco": "dialogue-cryptomancer", "donde": "torre"},
    "armero": {"nombre": es("Name/NPC/Gunsmith", "Joven Joshua") + ", el Armero", "img": "@map-icon-young-joshua", "marco": "dialogue-hilda", "donde": "torre"},
    "bardo": {"nombre": es("Name/NPC/TheBard", "El Último bardo"), "img": "the-bard", "marco": "dialogue-bard", "donde": "mapa", "regiones": ["imperium", "fell", "wastes", "barrenSea"], "se_muda": True},
    "barnaby": {"nombre": es("Name/NPC/Barnaby", "Barnaby"), "img": "barnaby", "marco": "dialogue-hilda", "donde": "mapa", "regiones": ["barrenSea"]},
    "faunaby": {"nombre": es("Name/NPC/Faunaby", "Faunaby"), "img": "faunaby", "marco": "dialogue-hilda", "donde": "mapa", "regiones": ["fell"]},
    "darnaby": {"nombre": es("Name/NPC/Darnaby", "Darnaby"), "img": "darnaby", "marco": "dialogue-hilda", "donde": "mapa", "regiones": ["imperium"], "se_muda": True},
    "marnaby": {"nombre": es("Name/NPC/Marnaby", "Marnaby"), "img": "marnaby", "marco": "dialogue-hilda", "donde": "mapa", "regiones": ["wastes"]},
    "abuela": {"nombre": "La Abuela del Páramo", "img": "fell-granny", "marco": "dialogue-hilda", "donde": "mapa", "regiones": ["fell"]},
    "bartender": {"nombre": es("Name/NPC/Bartender", "Viejo Joshua") + ", el Tabernero", "img": "fell-bartender", "marco": "dialogue-hilda", "donde": "mapa", "regiones": ["fell"]},
    "barbaro": {"nombre": es("Name/NPC/OldManBarbarian", "Viejo bárbaro"), "img": "npc-barbarian-wanderer", "marco": "dialogue-hilda", "donde": "mapa", "regiones": ["wastes"]},
    "mago_ambar": {"nombre": es("Name/NPC/WizardInAmber", "El mago en ámbar"), "img": "wizard_in_amber", "marco": "dialogue-amberwizard", "donde": "mapa", "regiones": ["imperium", "fell", "wastes", "barrenSea"], "se_muda": True, "raro": True},
    "voidskimmer": {"nombre": "El Batel del Vacío", "img": "@voidskimmer", "marco": "dialogue-hilda", "donde": "torre"},
    "tablon": {"nombre": "El Tablón de recompensas", "img": "bounty-npc", "marco": "dialogue-hilda", "donde": "torre"},
    "isa": {"nombre": "Isa Gladwell", "img": "#mechantress", "marco": "dialogue-hilda", "donde": "jinete"},
    "orion": {"nombre": "Orión", "img": "#orion", "marco": "dialogue-hilda", "donde": "jinete"},
    "kolanna": {"nombre": "Kolanna", "img": "#kolanna", "marco": "dialogue-hilda", "donde": "jinete"},
    "talia": {"nombre": "Talia", "img": "#talia", "marco": "dialogue-hilda", "donde": "jinete"},
    "dios": {"nombre": es("Name/NPC/ChaosGod", "Caos, el Dios exiliado"), "img": "#criptojefe", "marco": "dialogue-cryptomancer", "donde": "ninguno"},
}
for k, n in NPC.items():
    img = n.pop("img"); dst = "assets/historia/%s.png" % k
    if img.startswith("#"): retrato_sprite(img[1:], dst)
    elif img == "@map-icon-young-joshua": retrato("assets/ui/map-icon-young-joshua.png", dst, 128)
    elif img == "@voidskimmer":
        ims = [Image.open("/tmp/npc20/ui-resource-voidskimmer-%s.png" % p).convert("RGBA") for p in ["sail", "wheel", "airbag", "book"]]
        c = Image.new("RGBA", (256, 256)); [c.paste(i.resize((128, 128)), ((j % 2) * 128, (j // 2) * 128), i.resize((128, 128))) for j, i in enumerate(ims)]; c.save(dst)
    else: retrato(os.path.join(SRC, img + ".png"), dst)
    n["retrato"] = "res://" + dst
    n["marco"] = "res://assets/historia/%s.png" % n["marco"]
for k in NPC:   # icono para las flechas del borde de la pantalla
    im = Image.open("assets/historia/%s.png" % k).convert("RGBA"); im.thumbnail((56, 56), Image.LANCZOS)
    c = Image.new("RGBA", (64, 64)); c.paste(im, ((64 - im.width) // 2, (64 - im.height) // 2), im); c.save("assets/ui/map-icon-npc-%s.png" % k)
for m in ["dialogue-hilda", "dialogue-cryptomancer", "dialogue-bard", "dialogue-amberwizard"]:
    shutil.copy(os.path.join(SRC, m + ".png"), "assets/historia/%s.png" % m)
for p in ["sail", "wheel", "airbag", "book"]:
    retrato("/tmp/npc20/ui-resource-voidskimmer-%s.png" % p, "assets/historia/pieza-%s.png" % p, 96)

# ------------------------------------------------------------ conversaciones
def npc_de(k):
    kl = k.lower()
    for pre, n in [("hilda", "hilda"), ("dialogue-hilda", "hilda"), ("good-end", "hilda"), ("tutorial-dialogue-loading", "hilda"), ("cryptomancer", "criptomante"),
                   ("tutorial-dialogue-oneshots", "criptomante"), ("bard", "bardo"), ("gunsmith", "armero"), ("bartender", "bartender"), ("dialogue-bartender", "bartender"),
                   ("granny", "abuela"), ("darnaby", "darnaby"), ("marnaby", "marnaby"), ("barnaby", "barnaby"), ("faunaby", "faunaby"), ("wizardinamber", "mago_ambar"),
                   ("osiris", "mago_ambar"), ("gunslinger", "barbaro"), ("farewell", "barbaro"), ("mechantress", "isa"), ("isa", "isa"), ("orion", "orion"),
                   ("kolanna", "kolanna"), ("talia", "talia"), ("chaosbossintro", "dios"), ("bountydispenser", "tablon")]:
        if kl.startswith(pre): return n
    return None
def limpia(s):
    s = re.sub(r"\$[A-Za-z.]+\$", "", s)   # glifos de botones del teclado
    return s.replace("<b>", "[b]").replace("</b>", "[/b]").replace("<i>", "[i]").replace("</i>", "[/i]").strip()
def orden(k):
    return [int(x) if x.isdigit() else x for x in re.split(r"(\d+)", k)]
conv = {}
for k, v in t.items():
    if not k.startswith("Dialogue/") or len(v) < 5 or not (v[4] or "").strip() or "test" in k.lower(): continue
    c = k[9:]; g = re.sub(r"[-_]?\d+[a-z]?$", "", c); n = npc_de(c)
    if n is None: continue
    conv.setdefault(g, {"npc": n, "claves": []})["claves"].append(c)
for g in conv:
    conv[g]["claves"].sort(key=orden)
    conv[g]["lineas"] = [limpia(t["Dialogue/" + c][4]) for c in conv[g].pop("claves")]
    conv[g]["lineas"] = [l for l in conv[g]["lineas"] if l]
# conversaciones de una línea que en el original van seguidas: se juntan
def juntar(nuevo, grupos):
    if not all(g in conv for g in grupos): return
    conv[nuevo] = {"npc": conv[grupos[0]]["npc"], "lineas": sum((conv.pop(g)["lineas"] for g in grupos), [])}
juntar("Hilda-7", ["Hilda-7-1-b-has-soul", "Hilda-7-1-c-take-soul"])
juntar("dialogue-hilda-7", ["dialogue-hilda-7-0-killed-chaosBoss", "dialogue-hilda-7-1-killed-chaosBoss"])
juntar("Hilda-8-inicio", ["Hilda-8-0-a", "Hilda-8-0-b", "Hilda-8-1-a", "Hilda-8-1-b", "Hilda-8-1-c", "Hilda-8-get-riders"])
juntar("Hilda-8-final", ["Hilda-8-6-a", "Hilda-8-6-b", "Hilda-8-6-c"])
juntar("DarnabyAtrapado", ["DarnabyTrapped", "DarnabyWantsHelp", "DarnabyPlea"])
juntar("DarnabyRescatado", ["DarnabyFreed", "DarnabyRescued"])
juntar("Barnaby-saludo", ["BarnabyGreeting", "BarnabyLeave"])
juntar("Faunaby-saludo", ["FaunabyGreeting", "FaunabyLeave"])
juntar("Marnaby-saludo", ["MarnabyGreet", "MarnabyFarewell"])
# etapas: 0 inicio, 1 Isa, 2 Orión, 3 Kolanna, 4 Talia (los cuatro), 5 alma fracturada (Heraldo), 6 Dios exiliado
ETAPA = {"Hilda-0": 0, "Hilda-1": 0, "Hilda-2": 1, "Hilda-3": 2, "Hilda-4": 3, "Hilda-5": 4, "dialogue-hilda-6-0-killed-bosses": 4,
         "Cryptomancer-0": 0, "Cryptomancer-1": 1, "Cryptomancer-2": 1, "Cryptomancer-2a": 1, "Cryptomancer-3": 2, "Cryptomancer-6": 2,
         "Cryptomancer-7": 3, "Cryptomancer-8": 3, "Cryptomancer-9": 3, "Cryptomancer-10": 4, "Cryptomancer-11": 6, "Cryptomancer-11a": 6, "cryptomancer-oculus-1": 6,
         "Bard-0": 0, "Bard-1": 0, "Bard-2": 1, "Bard-3": 2, "Bard-4": 3,
         "dialogue-hilda-7": 5, "Hilda-7": 5, "Hilda-8-inicio": 5}
SALUDOS = re.compile(r"(?i)-saludo$|greet|farewell|leave|-interaction|^Farewell$|^Gunslinger$")
ESPECIALES = re.compile(r"(?i)charm|return|goodending|badending|good-end|bad-end|hilda-end|chaosbossintro|^Hilda-8$|^Hilda-8-final|death|chaosmeter|chaosrift|oneshots|Hilda-7-0-b-no-soul")
for g, c in conv.items():
    if SALUDOS.search(g): c["tipo"] = "saludo"
    elif re.search(r"(?i)charm", g): c["tipo"] = "encanto"
    elif re.search(r"(?i)return", g): c["tipo"] = "vuelta"
    elif ESPECIALES.search(g): c["tipo"] = "especial"
    else: c["tipo"] = "historia"
    c["etapa"] = ETAPA.get(g, 0)
    c["principal"] = g in ETAPA
    if g in ("Isa-0", "Mechantress", "Orion-0", "Kolanna-0", "Talia-0"): c["tipo"] = "intro"   # antes de su pelea
    if g in ("DarnabyGreetAgain", "DarnabyThanksAgain"): c["tipo"] = "saludo"
# Hilda-8: una línea por Jinete convencido; 8-6: final con el Batel reparado
conv["Hilda-8"]["tipo"] = "especial"
# ------------------------------------------------------------ cinemáticas
def L(npc, *grupos):
    r = []
    for g in grupos:
        for l in conv.get(g, {}).get("lineas", []): r.append([npc, l])
    return r
cine = {
    "oculus": {"titulo": es("Name/Building/oculus", "El Oculus"), "fondo": "res://assets/caos/oculus.png", "lineas": L("hilda", "hilda-end") + L("dios", "ChaosBossIntro")},
    "final_bueno": {"titulo": "Final: la puerta hacia el infinito", "fondo": "res://assets/caos/oculus.png",
        "lineas": L("hilda", "hilda-good-end-cinematic") + L("isa", "IsaGoodEnding") + L("orion", "OrionGoodEnding") + L("kolanna", "KolannaGoodEnding") + L("talia", "TaliaGoodEnding") + L("hilda", "HildaGoodEnding")},
    "final_malo": {"titulo": "Final: el sacrificio de Hilda", "fondo": "res://assets/caos/oculus.png",
        "lineas": L("hilda", "hilda-bad-end-cinematic") + L("hilda", "HildaBadEnding")},
}
# ------------------------------------------------------------ misiones (16)
def Q(id, nombre, desc, pasos, premio):
    return {"id": id, "nombre": nombre, "desc": desc, "pasos": [{"texto": p[0], "cond": p[1]} for p in pasos], "premio": premio}
MIS = [
    Q("RegionQuest1", es("Name/Quest/RegionQuest1"), es("Description/Quest/RegionQuest1-start"), [[es("UI/Title/TQ1-1", "Ponte en marcha"), "stat:partidas:1"]], {"arcana": 50}),
    Q("OverworldQuest1", es("Name/Quest/OverworldQuest1"), es("Description/Quest/OverworldQuest1-start"), [[es("UI/Title/quest-find-hilda"), "visto:Hilda-0"]], {"arcana": 80}),
    Q("TowerQuest1", es("Name/Quest/TowerQuest1"), es("Description/Quest/TowerQuest1-start"), [[es("UI/Title/TQ2-2", "Explora la Torre"), "visto:Cryptomancer-0"], ["Construye un edificio en la Torre", "stat:edificios:1"]], {"arcana": 100}),
    Q("FirstEdition", es("Name/Quest/FirstEdition"), es("Description/Quest/FirstEditionSubtitle"), [[es("UI/Title/TQ2a-2", "Escanea cinco construcciones"), "stat:escaneos:5"], ["Escanea veinte cosas", "stat:escaneos:20"]], {"arcana": 120}),
    Q("TheFirstRider", es("Name/Quest/TheFirstRider"), es("Description/Quest/MechantressQuestSubtitle"), [[es("UI/Title/quest-defeat-mechantress"), "jinete:isa"], ["Habla con Hilda", "visto:Hilda-2"]], {"arcana": 200}),
    Q("Orion", es("Name/Quest/Orion"), es("Description/Quest/OrionSubtitle"), [[es("UI/Title/BQ2-DefeatOrion"), "jinete:orion"], ["Habla con Hilda", "visto:Hilda-3"]], {"arcana": 250}),
    Q("Kolanna", es("Name/Quest/Kolanna"), es("Description/Quest/KolannaSubtitle"), [[es("UI/Title/BQ3-DefeatKolanna"), "jinete:kolanna"], ["Habla con Hilda", "visto:Hilda-4"]], {"arcana": 300}),
    Q("Huntress", es("Name/Quest/Huntress"), es("Description/Quest/HuntressSubtitle"), [[es("UI/Title/BQ4-DefeatTalia"), "jinete:talia"], ["Habla con Hilda", "visto:Hilda-5"]], {"arcana": 350}),
    Q("FinalChaos", es("Name/Quest/FinalChaos"), es("Description/Quest/FinalChaosSubtitle"), [[es("Description/Quest/BQ5-1-defeat-chaos-boss"), "alma"]], {"arcana": 500}),
    Q("BQ6", es("Name/Quest/BQ6-defeat-true-chaos"), es("Description/Quest/BQ6-subtitle"), [[es("Description/Quest/BQ6-1-find-hilda"), "visto:Hilda-7"], [es("Description/Quest/BQ6-4-defeat-chaos"), "vencido:dios"]], {"arcana": 800}),
    Q("FindHildaAgain", es("Name/Quest/FindHildaAgain"), es("Description/Quest/Darnaby"), [[es("Find Hilda Again/FreeDarnaby", "Libera a Darnaby"), "visto:DarnabyRescatado"]], {"arcana": 150}),
    Q("TheMechanaSmith", es("Name/Quest/TheMechanaSmith"), "Convence a Isa Gladwell con un hechizo cautivador.", [["Encanta a la Mecantadora con una bala de Encanto", "encantado:isa"]], {"arcana": 300}),
    Q("TQ5", es("Name/Quest/TQ5"), es("Description/Quest/Enchanting"), [["Construye la Sastrería en la Torre", "edificio:sastreria"]], {"arcana": 150}),
    Q("BarnabyQuest", es("Name/Quest/BarnabyQuest"), es("Description/Quest/BarnabyQuestSubtitle"), [["Habla con Barnaby en el mar Árido", "visto:Barnaby"]], {"arcana": 150}),
    Q("FaunabyQuest", es("Name/Quest/FaunabyQuest"), es("Description/Quest/FaunabyQuestSubtitle"), [["Habla con Faunaby en el Páramo", "visto:Faunaby"], ["Escanea cincuenta cosas", "stat:escaneos:50"]], {"arcana": 200}),
    Q("TQ6", es("Name/Quest/TQ6-bounty-quest-sequence"), es("Description/Quest/TQ6-bounty-quest-sequence-begin"), [[es("Description/Quest/TQ6-2-pick-up-bounty"), "stat:pruebas_canjeadas:1"]], {"arcana": 150}),
]
for m in MIS:
    m["nombre"] = m["nombre"] or m["id"]
d = {"_nota": "0.20: NPC e historia (tools/historia_20.py)", "npcs": NPC, "conversaciones": conv, "cinematicas": cine, "misiones": MIS,
     "voidskimmer": {"piezas": {"imperium": ["sail", "Vela del Batel"], "fell": ["airbag", "Globo del Batel"], "wastes": ["wheel", "Timón del Batel"], "barrenSea": ["book", "Cuaderno de bitácora del Batel"]},
                     "texto": es("Dialogue/Hilda-8-1-a", "")},
     "encuentro": {"desde_seg": 120, "hasta_seg": 420, "dist": 520, "radio": 70, "arcana": 25},
     "encanto": {"vida_max": 0.2, "jinetes": ["isa", "orion", "kolanna", "talia"]},
     "etapas": ["El comienzo", "Isa vencida", "Orión vencido", "Kolanna vencida", "Los cuatro Jinetes", "El alma fracturada", "El Dios exiliado"]}
json.dump(d, open("data/historia.json", "w"), ensure_ascii=False, indent=1)
print("npcs", len(NPC), "conversaciones", len(conv), "lineas", sum(len(c["lineas"]) for c in conv.values()), "misiones", len(MIS))
