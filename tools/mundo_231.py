# 0.23.1: mundo restante. Va después de tools/contenido_23.py.
# - Procesado en la Torre: Horno, Horno de hechicero, Compostador y Evaporador (sprites del cliente), con carbón y
#   lingote de cobalto como recursos nuevos, y la forja de planos de armas raras.
# - Abismos y puentes del mapa (region-chasm): datos de generación y textura del puente de plomo del cliente.
# - Esqueletos (skeleton-breaker y skeleton-builder), bomba de baba (goobomb) y altar de mapa animado (Spine,
#   renderizados con /tmp/j19/mundo231.sh en /tmp/mundo231r).
# - Emboscadas del original con su texto: mecaguardianes, phibbs, vulfs, cangrejos y el barco pirata («Divisas velas
#   en la distancia...»).
import json, os, shutil, sys
from PIL import Image
t = json.load(open("/home/claude/wag/volcado/i2.json"))["terms"]
es = lambda k, d="": (t.get(k) or [""] * 5)[4] or d
SRC = "/tmp/mundo231"; SPR = sys.argv[1] if len(sys.argv) > 1 else "/tmp/mundo231r"
def img(src, dst, tam):
    im = Image.open(os.path.join(SRC, src + ".png")).convert("RGBA"); im = im.crop(im.getbbox()); im.thumbnail((tam, tam), Image.LANCZOS); im.save(dst)
img("ui-resource-charcoal", "assets/torre/ui-resource-charcoal.png", 96)
img("ui-resource-cobalt-ingot", "assets/torre/ui-resource-cobalt-ingot.png", 96)
for s, n in [("furnace", "estacion-horno"), ("sorcerer-furnace", "estacion-horno-hechicero"), ("composter", "estacion-compostador"), ("crafting-evaporator", "estacion-evaporador")]:
    img(s, "assets/torre/%s.png" % n, 220)
os.makedirs("assets/mapa/abismo", exist_ok=True)
im = Image.open(os.path.join(SRC, "texture-lead-bridge.png")).convert("RGBA"); im.save("assets/mapa/abismo/puente.png")

T = json.load(open("data/torre.json"))
T["recursos"]["carbon"] = {"nombre": es("Name/Item/Resource/Charcoal", "Carbón"), "icono": "res://assets/torre/ui-resource-charcoal.png", "desc": "Madera quemada en el Horno."}
T["recursos"]["cobalto_lingote"] = {"nombre": es("Name/Item/Resource/CobaltIngot", "Lingote de cobalto"), "icono": "res://assets/torre/ui-resource-cobalt-ingot.png",
                                    "desc": "Chatarra de cobalto fundida en el Horno de hechicero."}
T["procesado"] = {
    "horno": {"nombre": es("Name/Building/Furnace", "Horno"), "sprite": "res://assets/torre/estacion-horno.png", "requiere": {"edificio": "horno"},
              "pide": "Construye el Horno en los Planos (o cumple el encargo de Hilda).",
              "recetas": [{"id": "carbon", "da": {"carbon": 1}, "coste": {"madera": 3}}, {"id": "acero", "da": {"acero": 1}, "coste": {"hierro": 2, "carbon": 1}},
                          {"id": "plomo", "da": {"plomo": 2}, "coste": {"hierro": 1, "sal": 1, "carbon": 1}}]},
    "horno_hechicero": {"nombre": es("Name/Building/SorcerersFurnace", "Horno de hechicero"), "sprite": "res://assets/torre/estacion-horno-hechicero.png",
                        "requiere": {"receta": "building-lightningfurnace"}, "pide": "Investiga el Horno eléctrico en la investigación.",
                        "recetas": [{"id": "cobalto_lingote", "da": {"cobalto_lingote": 1}, "coste": {"cobalto": 2, "carbon": 1}},
                                    {"id": "plano_raro", "da": {"plano_raro": 1}, "coste": {"cobalto_lingote": 3, "acero": 2, "arcana": 60},
                                     "nombre": "Forjar un plano de arma rara", "desc": "Aprendes un arma rara del original que no conocías."}]},
    "compostador": {"nombre": es("Name/Building/Composter", "Compostador"), "sprite": "res://assets/torre/estacion-compostador.png", "requiere": {"receta": "building-composter"},
                    "pide": "Investiga el Compostador.", "recetas": [{"id": "vitae", "da": {"vitae": 1}, "coste": {"helecho": 3}}, {"id": "vitae2", "da": {"vitae": 2}, "coste": {"ojos": 2, "pelaje": 1}}]},
    "evaporador": {"nombre": es("Name/Building/Evaporator", "Evaporador"), "sprite": "res://assets/torre/estacion-evaporador.png", "requiere": {"receta": "building-evaporator"},
                   "pide": "Investiga el Evaporador.", "recetas": [{"id": "sal", "da": {"sal": 3}, "coste": {"vitae": 1}}, {"id": "helecho", "da": {"helecho": 2}, "coste": {"sal": 1, "vitae": 1}}]},
}
# el carbón también sale de los árboles quemados... aquí, de la madera en la partida: un poco con cada recurso de madera
json.dump(T, open("data/torre.json", "w"), ensure_ascii=False, indent=1)

# ---------------------------------------------------------------- sprites (Spine) y enemigos
for n in ["esqueleto_rompedor", "esqueleto_constructor", "bomba_baba", "altar_mapa"]:
    if os.path.isdir(os.path.join(SPR, n)):
        shutil.rmtree("assets/sprites/" + n, ignore_errors=True)
        shutil.copytree(os.path.join(SPR, n), "assets/sprites/" + n, ignore=shutil.ignore_patterns("_*"))
E = json.load(open("data/enemigos.json"))
E["enemigos"]["esqueleto_rompedor"] = {"nombre": "Esqueleto rompedor", "sprite": "esqueleto_rompedor", "ia": "golpe", "velocidad": 95, "vida": 520, "radio": 22,
    "escala": 0.85, "exp": 3, "oro": 2, "area": 95, "cada": 2.6, "dano_ataque": 70, "elemento": ""}
E["enemigos"]["esqueleto_constructor"] = {"nombre": "Esqueleto constructor", "sprite": "esqueleto_constructor", "ia": "embestida", "velocidad": 105, "vida": 440, "radio": 22,
    "escala": 0.85, "exp": 3, "oro": 2, "cada": 3.4, "dano_ataque": 60, "elemento": ""}
E["enemigos"]["bomba_baba"] = {"nombre": "Bomba de baba", "sprite": "bomba_baba", "ia": "explota", "velocidad": 70, "vida": 260, "radio": 20, "escala": 0.8,
    "exp": 2, "oro": 1, "area": 110, "dano_ataque": 140, "elemento": "caos"}
json.dump(E, open("data/enemigos.json", "w"), ensure_ascii=False, indent=1)
C = json.load(open("data/caos.json"))
if "bomba_baba" not in C["liberado"]["invoca"]: C["liberado"]["invoca"].append("bomba_baba")
json.dump(C, open("data/caos.json", "w"), ensure_ascii=False, indent=1)

# ---------------------------------------------------------------- mapa: abismos, esqueletos y emboscadas del original
M = json.load(open("data/mapas.json"))
M["abismos"] = {"prob": {"imperium": 0.14, "fell": 0.1, "wastes": 0.16, "barrenSea": 0.12}, "desde_trozos": 2.2, "rx": [150, 260], "ry_prop": 0.6,
                "prob_puente": 0.75, "ancho_puente": 54, "puente": "res://assets/mapa/abismo/puente.png", "color": "07060c", "borde": "3a2c22"}
M["esqueletos"] = {"prob": 0.08, "n": [3, 5], "tipos": ["esqueleto_rompedor", "esqueleto_constructor"], "radio": 220, "aviso": "¡Los huesos se levantan!"}
M["emboscadas_originales"] = {
    "imperium": {"texto": es("Name/Quest/EventMechlanderAmbush", "Captas un fuerte olor a óxido y aceite..."), "tipos": ["mecaguardian", "mecaguardian_endeble", "mecana"]},
    "fell": {"texto": es("Name/Quest/EventPhibbAmbush", "Sientes cómo el suelo tiembla bajo tus pies..."), "tipos": ["phibb", "rrana", "rrana_putrefacta"]},
    "wastes": {"texto": es("Name/Quest/EventVulfAmbush", "Escuchas un aullido a lo lejos..."), "tipos": ["vulf", "vulf_viejo", "cachorro"]},
    "barrenSea": {"texto": es("Name/Quest/EventCrabAmbush", "El desierto cobra vida a tu alrededor..."), "tipos": ["obsidiana", "percebe"]},
    "barco": {"texto": es("Name/Quest/EventDropship", "Divisas velas en la distancia..."), "tipos": ["canon_pirata", "saqueador", "pistolero_acero_pistol"], "prob": 0.25},
    "prob": 0.7}
json.dump(M, open("data/mapas.json", "w"), ensure_ascii=False, indent=1)
print("procesado", list(T["procesado"]), "recursos", len(T["recursos"]))
