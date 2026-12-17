# 0.22.1: el Grimorio (la wiki interna del original). Escribe data/grimorio.json y assets/grimorio/:
# páginas de enemigos, criaturas del Caos, jefes, aliados, edificios de la Torre y libros, con su icono
# (primer cuadro del idle de cada esqueleto) y cómo se descubre cada entrada; bonos por porcentaje descubierto.
import json, os
from PIL import Image
os.makedirs("assets/grimorio", exist_ok=True)
E = json.load(open("data/enemigos.json"))["enemigos"]
C = json.load(open("data/caos.json"))["enemigos"]
J = json.load(open("data/jefes.json"))
H = json.load(open("data/historia.json"))
T = json.load(open("data/torre.json"))
t = json.load(open("/home/claude/wag/volcado/i2.json"))["terms"]
es = lambda k, d="": (t.get(k) or [""] * 5)[4] or d

def icono(spr):
    dst = "assets/grimorio/%s.png" % spr
    if os.path.exists(dst): return "res://" + dst
    ruta = "assets/sprites/%s/meta.json" % spr
    if not os.path.exists(ruta): return ""
    m = json.load(open(ruta))["anims"]
    a = "idle" if "idle" in m else ("mover" if "mover" in m else list(m)[0])
    x = m[a]
    im = Image.open("assets/sprites/%s/%s.png" % (spr, a)).convert("RGBA").crop((0, 0, x["w"], x["h"]))
    bb = im.getbbox()
    if not bb: return ""
    im = im.crop(bb); im.thumbnail((112, 112), Image.LANCZOS); im.save(dst)
    return "res://" + dst

CAOS = {k for k, v in E.items() if v.get("elemento") == "caos"} | set(C)
pag = {}
vistos = set()
ent = []
for k, v in E.items():
    if k in CAOS: continue
    # los pistoleros del culto (16 variantes) van en una entrada por culto
    clave = k
    if k.startswith("pistolero_") or k.startswith("bombardero_"):
        culto = k.split("_")[1]
        clave = "culto_" + culto
        if clave in vistos: continue
        ent.append({"id": clave, "nombre": "Pistoleros del culto del " + {"acero": "Acero", "cobalto": "Cobalto", "hierro": "Hierro", "plomo": "Plomo"}[culto],
                    "icono": icono(v["sprite"]), "cond": "escan_prefijo:enemigo:pistolero_%s|enemigo:bombardero_%s" % (culto, culto)})
        vistos.add(clave); continue
    ent.append({"id": k, "nombre": v.get("nombre", k), "icono": icono(v["sprite"]), "cond": "escan:enemigo:" + k})
pag["enemigos"] = {"nombre": "Enemigos", "bono": "experiencia", "entradas": ent, "como": "Escanéalos en la partida."}
ent = []
for k in sorted(CAOS):
    v = E.get(k) or C.get(k)
    ent.append({"id": k, "nombre": v.get("nombre", k), "icono": icono(v["sprite"]), "cond": ("vencido:manowar" if k == "heraldo_caos" else "escan:enemigo:" + k)})
ent.append({"id": "grieta_evento", "nombre": "Grieta de evento", "icono": icono("grieta_evento"), "cond": "vencido_alguno:lanudo,liche,reina_evento,mecaguardian_evento"})
pag["caos"] = {"nombre": "El Caos", "bono": "vida_pct", "entradas": ent, "como": "Escanea a las criaturas del Caos y vence a sus heraldos."}
ent = []
for k, v in J["jefes"].items():
    ent.append({"id": k, "nombre": v["nombre"].split(",")[0], "icono": icono(v["sprite"]), "cond": "vencido:" + k})
for r, l in J["minijefes"].items():
    for m in l:
        ent.append({"id": "mini_" + m["base"], "nombre": m["nombre"], "icono": icono(E[m["base"]]["sprite"]), "cond": "escan:enemigo:" + m["base"]})
pag["jefes"] = {"nombre": "Jefes", "bono": "oro", "entradas": ent, "como": "Vence a los jefes y escanea a los minijefes."}
ent = []
for k, v in H["npcs"].items():
    if k in ("dios", "tablon"): continue
    ent.append({"id": k, "nombre": v["nombre"].split(",")[0], "icono": v["retrato"], "cond": "aliado:" + k})
pag["aliados"] = {"nombre": "Aliados", "bono": "vida_pct", "entradas": ent, "como": "Habla con los NPC, encanta a los Jinetes y repara el Batel."}
ent = []
for k, v in T["edificios"].items():
    ent.append({"id": k, "nombre": v["nombre"], "icono": v["sprite"], "cond": "edificio:" + k})
pag["edificios"] = {"nombre": "Edificios", "bono": "oro", "entradas": ent, "como": "Construye las salas de la Torre."}
pag["libros"] = {"nombre": "Libros", "bono": "experiencia", "entradas": [], "como": "Lee los libros de la Biblioteca.", "de_libros": True}
d = {"_nota": "0.22.1: el Grimorio (tools/grimorio_22.py)", "nombre": "Grimorio", "desc": "La enciclopedia de la Rotura. Cada página da un bono permanente cuanto más la completas.",
     "orden": ["enemigos", "caos", "jefes", "aliados", "edificios", "libros"], "paginas": pag, "tramos": [0.25, 0.5, 0.75, 1.0], "bono_tramo": 0.01,
     "icono": "res://assets/libros/libro.png"}
json.dump(d, open("data/grimorio.json", "w"), ensure_ascii=False, indent=1)
print({k: len(v["entradas"]) for k, v in pag.items()})
