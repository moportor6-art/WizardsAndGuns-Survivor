# 0.20.1: pulido de historia y jefes. Va después de tools/historia_20.py y tools/jefes_19.py.
# - Marcos de viñeta del original (dialogue-*): cuerpo sin rabito (para estirarlo como nine-patch) y el rabito aparte.
# - Voces de los NPC: sílabas del banco FMOD «NPCs» (genéricas, rápidas de las mecanas, del Bardo, pitidos del
#   Criptomante) y gruñidos de los Jinetes del banco «Bosses», recortadas a 1,6 s.
# - Encargos de los NPC con sus diálogos del original: la chatarra y la arcana de Hilda (cañón de mobiliario y
#   Horno), los planos del Armero, liberar a Darnaby, los escaneos de Faunaby, el sombrero de corsario de Barnaby
#   y los suministros del Tabernero.
# - Snarl, Bill y Jynx (y el Constructo de la archimaga) como jefes con IA propia por fases.
import json, os, subprocess
from PIL import Image
import numpy as np

# ---------------------------------------------------------------- marcos
for n in ["dialogue-hilda", "dialogue-cryptomancer", "dialogue-bard", "dialogue-amberwizard"]:
    im = Image.open("assets/historia/%s.png" % n).convert("RGBA"); a = np.array(im); h, w, _ = a.shape
    y_cuerpo = h
    for y in range(h // 2, h):
        xs = np.where(a[y, :, 3] > 40)[0]
        if len(xs) == 0 or xs.max() - xs.min() < w * 0.5:
            y_cuerpo = y; break
    im.crop((0, 0, w, y_cuerpo)).save("assets/historia/%s-cuerpo.png" % n)
    xs = np.where(a[y_cuerpo:, :, 3].max(axis=0) > 40)[0]
    im.crop((max(0, xs.min() - 10), y_cuerpo - 14, min(w, xs.max() + 10), h)).save("assets/historia/%s-cola.png" % n)
    print(n, "cuerpo", y_cuerpo)

# ---------------------------------------------------------------- voces
NPCS = "/home/claude/wag/audio/NPCs/"; JEF = "/home/claude/wag/audio/Bosses/"
VOCES = {
    "generica": [NPCS + "Generic Vocals v2 - %02d.ogg" % i for i in range(1, 8)],
    "mecana": [NPCS + "Generic Vocals v2 fast - %02d.ogg" % i for i in range(1, 8)],
    "bardo": [NPCS + "Bard Vocals v2 - %02d.ogg" % i for i in range(1, 11)],
    "cripto": [NPCS + "cryptomancer dialog open - %02d.ogg" % i for i in range(1, 9)],
    "hilda": [NPCS + "Short - %02d.ogg" % i for i in range(1, 23)],
    "talia": [JEF + "Cane Swing Vocal - %02d.ogg" % i for i in range(1, 4)] + [JEF + "Aggro Vocal.ogg"],
    "kolanna": [JEF + "Kolanna Melee Vocal - %02d.ogg" % i for i in range(1, 3)] + [JEF + "Kolanna Transition vocal.ogg"],
    "dios": [JEF + "Manowar Vocals v2 - %02d.ogg" % i for i in range(1, 8)],
}
VOZ_N = {}
for k, fs in VOCES.items():
    n = 0
    for f in fs:
        if not os.path.exists(f): continue
        n += 1
        subprocess.run(["ffmpeg", "-y", "-v", "quiet", "-i", f, "-t", "1.6", "-af", "afade=t=out:st=1.3:d=0.3", "-ac", "1", "-q:a", "3", "assets/audio/vz_%s_%d.ogg" % (k, n)], check=True)
    VOZ_N[k] = n
print("voces", VOZ_N)
VOZ_NPC = {"hilda": "hilda", "criptomante": "cripto", "bardo": "bardo", "darnaby": "mecana", "marnaby": "mecana", "barnaby": "mecana", "faunaby": "mecana",
           "talia": "talia", "kolanna": "kolanna", "dios": "dios", "voidskimmer": "mecana", "tablon": "mecana"}

# ---------------------------------------------------------------- historia: marcos, voces y encargos
H = json.load(open("data/historia.json"))
for k, n in H["npcs"].items():
    n["voz"] = VOZ_NPC.get(k, "generica")
    base = n["marco"].replace(".png", "")
    n["marco_cuerpo"] = base + "-cuerpo.png"; n["marco_cola"] = base + "-cola.png"
H["voces"] = VOZ_N
H["marco_margen"] = {"izq": 60, "der": 60, "arr": 42, "aba": 40}
C = H["conversaciones"]
def L(g, a=None, b=None):
    ls = C[g]["lineas"][a:b]
    return ls
ENC = [
    {"id": "hilda_chatarra", "npc": "hilda", "nombre": "La chatarra de Hilda", "pedir": L("hilda-dialogue-0-find-scrap"),
     "pide": {"recursos": {"hierro": 10}}, "hecho": ["Bien. Con esto podrás fabricar más balas."], "premio": {"arcana": 60}, "siguiente": "hilda_arcana", "etapa": 0},
    {"id": "hilda_arcana", "npc": "hilda", "nombre": "Un regalo de Hilda", "pedir": L("hilda-dialogue-0-gather-arcana"),
     "pide": {"recursos": {"arcana": 150}}, "hecho": L("hilda-dialogue-0-furniture-gun", 0, 3) + L("Hilda-Furnace", 1, 3),
     "premio": {"edificio": "horno", "escaneo": 0.25}, "premio_texto": "El cañón de mobiliario: escaneas un 25 % más rápido. Y el Horno, construido.", "etapa": 0},
    {"id": "armero_planos", "npc": "armero", "nombre": "Los planos del Armero", "pedir": L("Gunsmith-0-dialogue-0"),
     "pide": {"cultos": 3}, "progreso": "Escanea a pistoleros de tres cultos distintos (Hierro, Plomo, Cobalto o Acero).",
     "hecho": L("Gunsmith-0-dialogue-1"), "premio": {"descuento_armero": 0.2}, "premio_texto": "El Armero te hace un 20 % de descuento para siempre.", "etapa": 0},
    {"id": "darnaby", "npc": "darnaby", "nombre": "Libera a Darnaby", "pedir": L("DarnabyAtrapado"),
     "pide": {"recursos": {"madera": 8, "hierro": 4}}, "progreso": "Fabrica el Creasuelos: 8 de madera y 4 lingotes de hierro, y vuelve a buscarlo al Imperium.",
     "hecho": L("DarnabyRescatado"), "premio": {"recursos": {"madera": 12}, "vecino": True}, "premio_texto": "Darnaby se muda a la Torre.", "etapa": 0},
    {"id": "faunaby", "npc": "faunaby", "nombre": "Ayuda a Faunaby en su investigación", "pedir": L("Faunaby", 0, 7),
     "pide": {"escaneos": 8}, "progreso": "Escanea 8 criaturas más y vuelve al Páramo.", "hecho": L("Faunaby", 7, 10),
     "premio": {"recursos": {"ojos": 6, "helecho": 6}, "arcana": 80}, "etapa": 0},
    {"id": "barnaby", "npc": "barnaby", "nombre": "Únete a la tripulación de Barnaby", "pedir": L("Barnaby", 0, 5),
     "pide": {"recursos": {"sal": 6, "pelaje": 4}}, "progreso": "Fabrica el sombrero de corsario: 6 trozos de sal y 4 de pelaje.",
     "hecho": L("Barnaby", 5, 7), "premio": {"recursos": {"cobalto": 8}, "arcana": 100}, "etapa": 0},
    {"id": "tabernero", "npc": "bartender", "nombre": "Suministros para la taberna", "pedir": L("Bartender-0-quest-0"),
     "pide": {"recursos": {"helecho": 6, "madera": 6}}, "hecho": ["¡Justo lo que necesitaba! Toma, por las molestias."], "premio": {"arcana": 70, "recursos": {"vitae": 3}}, "etapa": 0},
]
H["encargos"] = ENC
for g in ["hilda-dialogue-0-find-scrap", "hilda-dialogue-0-gather-arcana", "hilda-dialogue-0-furniture-gun", "Gunsmith-0-dialogue-0", "Gunsmith-0-dialogue-1",
          "DarnabyAtrapado", "DarnabyRescatado", "Faunaby", "Barnaby", "Bartender-0-quest-0"]:
    C[g]["tipo"] = "encargo"
for m in H["misiones"]:
    for p in m["pasos"]:
        p["cond"] = {"visto:DarnabyRescatado": "encargo:darnaby", "visto:Barnaby": "encargo:barnaby", "visto:Faunaby": "encargo:faunaby"}.get(p["cond"], p["cond"])
    if m["id"] == "FaunabyQuest":
        m["pasos"] = [{"texto": "Ayuda a Faunaby en el Páramo: escanea a la fauna local", "cond": "encargo:faunaby"}]
    if m["id"] == "BarnabyQuest":
        m["pasos"] = [{"texto": "Fabrica el sombrero de corsario y vuelve con Barnaby", "cond": "encargo:barnaby"}]
json.dump(H, open("data/historia.json", "w"), ensure_ascii=False, indent=1)

# ---------------------------------------------------------------- Snarl, Bill, Jynx y el Constructo de la archimaga
J = json.load(open("data/jefes.json"))
t = json.load(open("/home/claude/wag/volcado/i2.json"))["terms"]
es = lambda k, d="": (t.get(k) or [""] * 5)[4] or d
def jefe(nombre, sprite, vida, vel, dano, elem, fases, params, radio=34, escala=1.0):
    return {"region": "", "propio": True, "nombre": nombre, "sprite": sprite, "vida": vida, "radio": radio, "escala": escala, "velocidad": vel,
            "dano_ataque": dano, "elemento": elem, "prueba": "", "arma": "", "fases": fases, "params": params}
J["jefes"]["jynx"] = jefe(es("Name/NPC/JynxMother", "Madre de todos los aojatos"), "jynx_sable", 400, 140, 100, "",
    [{"hasta": 0.5, "cada": 2.4, "ataques": ["embestida", "crias"]}, {"hasta": 0.0, "cada": 1.8, "ataques": ["embestida", "crias", "maldicion"]}],
    {"embestida": {"anim": "atacar", "aviso": "idle", "vel": 4.5, "t": 0.6}, "crias": {"como": "invocar", "anim": "atacar", "tipo": "aojato", "n": 4},
     "maldicion": {"como": "giro", "anim": "atacar", "n": 14, "vel": 220}})
J["jefes"]["bill"] = jefe(es("Name/NPC/Bill", "Bill"), "billycorn_rey", 900, 120, 120, "",
    [{"hasta": 0.5, "cada": 2.4, "ataques": ["embestida", "pisoton", "crias"]}, {"hasta": 0.0, "cada": 1.8, "ataques": ["embestida", "embestida", "pisoton", "crias"]}],
    {"embestida": {"anim": "atacar", "aviso": "idle", "vel": 4.8, "t": 0.7}, "pisoton": {"como": "tajo", "anim": "atacar", "area": 170, "t": 0.6},
     "crias": {"como": "invocar", "anim": "atacar", "tipo": "cria_cabricornio", "n": 3}}, radio=40)
J["jefes"]["snarl"] = jefe("Snarl, el " + es("Name/NPC/Snarl", "Colmillolargo").lower() + " viejo", "colmillolargo_viejo", 1500, 115, 120, "frio",
    [{"hasta": 0.5, "cada": 2.4, "ataques": ["aliento", "salto", "manada"]}, {"hasta": 0.0, "cada": 1.8, "ataques": ["aliento", "salto", "aliento", "manada"]}],
    {"aliento": {"como": "rayo", "anim": "atacar", "aviso": "idle", "t": 0.8, "largo": 420, "ancho": 60, "n": 2, "barrido": 0.4},
     "salto": {"anim": "atacar", "aviso": "idle", "area": 150, "t": 0.8}, "manada": {"como": "invocar", "anim": "atacar", "tipo": "cachorro_colmillo", "n": 3}}, radio=40)
J["jefes"]["constructo_archimaga"] = jefe("Constructo de la archimaga", "constructo", 1400, 70, 120, "",
    [{"hasta": 0.5, "cada": 2.6, "ataques": ["pisoton", "mecanas"]}, {"hasta": 0.0, "cada": 2.0, "ataques": ["pisoton", "mecanas", "giro"]}],
    {"pisoton": {"como": "tajo", "anim": "atacar", "area": 160, "t": 0.6}, "mecanas": {"como": "invocar", "anim": "atacar", "tipo": "mecana", "n": 3},
     "giro": {"anim": "atacar", "n": 16, "vel": 220}}, radio=44)
# a quién sustituyen en la lista de jefes de cada región (por minuto)
J["propios"] = {"imperium": {"10": "jynx", "20": "bill"}, "wastes": {"15": "snarl"}}
J["minijefes"]["imperium"][1] = {"base": "constructora_archimaga", "nombre": "Constructo de la archimaga", "jefe_id": "constructo_archimaga"}
json.dump(J, open("data/jefes.json", "w"), ensure_ascii=False, indent=1)
print("encargos", len(ENC), "jefes propios", list(J["propios"]))
