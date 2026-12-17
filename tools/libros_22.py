# 0.22: libros del original. Escribe data/libros.json y assets/libros/:
# - los libros con texto real del cliente (i2 «Book/*»), sin los de relleno («Cuerpo cuerpo», «nulo») ni duplicados;
# - escuela (alquimista, general, mago, hechicero, brujo, diarios y cartas, carteles de «Se busca»), autor y lomo;
# - dónde se encuentran: atriles de cada escuela en el mapa (sprites del cliente) o al vencer o encantar a un Jinete;
# - premio al leerlos y bono permanente por escuela completa.
# Sprites sacados con ext_nombres.py a /tmp/libros22 (ver ROADMAP).
import json, os, re
from PIL import Image
t = json.load(open("/home/claude/wag/volcado/i2.json"))["terms"]
es = lambda k, d="": (t.get(k) or [""] * 5)[4] or d
SRC = "/tmp/libros22"
os.makedirs("assets/libros", exist_ok=True)

def img(src, dst, tam):
    im = Image.open(os.path.join(SRC, src + ".png")).convert("RGBA"); im = im.crop(im.getbbox())
    if tam: im.thumbnail((tam, tam), Image.LANCZOS)
    im.save("assets/libros/" + dst + ".png")
for i in range(1, 9): img("book%d" % i, "lomo%d" % i, 160)
for s, n in [("bookoftransformation", "atril_alquimista"), ("bookofcreation", "atril_mago"), ("bookofdestruction", "atril_hechicero"), ("book-of-corruption", "atril_brujo"), ("book-stack", "atril_general")]:
    img(s, n, 220)
for s, n in [("alchemist-bookshelf", "estante_alquimista"), ("magus-bookshelf", "estante_mago"), ("sorcerer-bookshelf", "estante_hechicero"),
             ("warlock-bookshelf", "estante_brujo"), ("general-bookshelf", "estante_general")]:
    img(s, n, 200)
img("unread-book-2", "sin_leer", 96); img("ui-resource-book", "libro", 128); img("journal-bg", "pergamino", 0); img("Wanted1", "cartel", 0)
for s, n in [("wanted_hilda", "se_busca_hilda"), ("wanted_mechantress", "se_busca_isa"), ("wanted_orion", "se_busca_orion"),
             ("wanted_abdicantheir", "se_busca_kolanna"), ("wanted_huntress", "se_busca_talia")]:
    img(s, n, 420)

def limpia(s):
    s = s.replace("\r", "")
    s = re.sub(r"<color=(#[0-9A-Fa-f]{6})>", r"[color=\1]", s).replace("</color>", "[/color]")
    s = s.replace("<b>", "[b]").replace("</b>", "[/b]").replace("<i>", "[i]").replace("</i>", "[/i]")
    s = re.sub(r"<[^>]+>", "", s)
    return s.strip()
AUTOR = {"Gladwell": es("Description/Item/BookByline/Gladwell"), "Hilda": es("Description/Item/BookByLineHilda"), "Cena": es("Description/Item/BookByline/Shopkeeper"),
         "Xavier": es("Description/Item/BookByline/Archwizard"), "Marcus": es("Description/Item/BookByline/Marcus"), "Orion": es("Description/Item/BookByline/Orion"),
         "Flora": es("Description/Item/BookByline/Flora"), "Magus": es("Description/Item/BookByline/Magus"), "Alchemi": es("Description/Item/BookByline/Alchemi"),
         "Solus": es("Description/Item/BookByline/Solus")}
def autor(k):
    if re.match(r"book-general-0[0-4]", k): return AUTOR["Gladwell"]
    if re.match(r"book-general-1[0-2]", k): return AUTOR["Hilda"]
    if re.match(r"book-general-1[34]|book-sorcerer-03-A", k): return AUTOR["Cena"]
    if k in ("book-sorceror-06", "FinalWordsOfArchwizard"): return AUTOR["Xavier"]
    if k.startswith("book-warlock-0") or k.startswith("book-warlock-10") or k.startswith("Marcus"): return AUTOR["Marcus"]
    if k.startswith("Orion"): return AUTOR["Orion"]
    if k in ("book-magus-16",) or k.startswith("Floras"): return AUTOR["Flora"]
    if k == "MagusFinalWords": return AUTOR["Magus"]
    if k == "AlchemisLetter": return AUTOR["Alchemi"]
    return ""
NOMBRE_EXTRA = {"MarcusB": "Las pedagógicas aventuras de Marcus el Magnífico (II)", "OrionJournalA": "Diario de Orión", "FlorasJournalA": "Diario de Flora (I)",
                "FlorasJournalB": "Diario de Flora (II)", "IntertwinedJournalB": "Diario entrelazado (II)", "ChaosJournal": "Diario del Caos"}
def escuela(k):
    if k.startswith("Wanted"): return "se_busca"
    m = re.match(r"book-(alchemist|general|magus|sorceror|warlock)-", k)
    if m: return {"alchemist": "alquimista", "general": "general", "magus": "mago", "sorceror": "hechicero", "warlock": "brujo"}[m.group(1)]
    return "diarios"
libros, textos = [], set()
for k, v in t.items():
    if not k.startswith("Book/"): continue
    n = k[5:]; txt = (v[4] or "").strip()
    if len(txt) < 60 or "cuerpo cuerpo" in txt.lower() or n in ("TheBarrenSea001", "TheFellSwamps001", "TheTower001"): continue
    clave = re.sub(r"\s+", " ", txt)[:300]
    if clave in textos: continue
    textos.add(clave)
    titulo = es("Name/Item/" + n) or NOMBRE_EXTRA.get(n, "")
    if titulo == "" or titulo.startswith("<"): titulo = NOMBRE_EXTRA.get(n, "Libro")
    if n.startswith("Wanted"): titulo = "Se busca: " + titulo
    libros.append({"id": n, "titulo": titulo, "autor": autor(n), "escuela": escuela(n), "texto": limpia(txt), "lomo": "res://assets/libros/lomo%d.png" % (len(libros) % 8 + 1)})
# títulos repetidos (Diario de Hilda, Diario de Marcus...): se numeran
vistos = {}
for l in libros:
    vistos[l["titulo"]] = vistos.get(l["titulo"], 0) + 1
cuenta = {}
for l in libros:
    if vistos[l["titulo"]] > 1:
        cuenta[l["titulo"]] = cuenta.get(l["titulo"], 0) + 1
        l["titulo"] += " (%s)" % ["I", "II", "III", "IV", "V", "VI"][cuenta[l["titulo"]] - 1]
ESC = {
    "alquimista": {"nombre": "Alquimista", "atril": "res://assets/libros/atril_alquimista.png", "estante": "res://assets/libros/estante_alquimista.png", "bono": "oro", "valor": 0.04},
    "general": {"nombre": "Biblioteca general", "atril": "res://assets/libros/atril_general.png", "estante": "res://assets/libros/estante_general.png", "bono": "experiencia", "valor": 0.04},
    "mago": {"nombre": "Mago", "atril": "res://assets/libros/atril_mago.png", "estante": "res://assets/libros/estante_mago.png", "bono": "vida_pct", "valor": 0.04},
    "hechicero": {"nombre": "Hechicero", "atril": "res://assets/libros/atril_hechicero.png", "estante": "res://assets/libros/estante_hechicero.png", "bono": "experiencia", "valor": 0.04},
    "brujo": {"nombre": "Brujo", "atril": "res://assets/libros/atril_brujo.png", "estante": "res://assets/libros/estante_brujo.png", "bono": "oro", "valor": 0.04},
    "diarios": {"nombre": "Diarios y cartas", "atril": "res://assets/libros/atril_general.png", "estante": "res://assets/libros/estante_general.png", "bono": "vida_pct", "valor": 0.03},
    "se_busca": {"nombre": "Carteles de «Se busca»", "atril": "", "estante": "res://assets/libros/cartel.png", "bono": "oro", "valor": 0.03},
}
d = {"_nota": "0.22: libros del original (tools/libros_22.py)", "libros": libros, "escuelas": ESC,
     "region_escuelas": {"imperium": ["mago", "general"], "fell": ["brujo", "alquimista"], "wastes": ["hechicero", "general"], "barrenSea": ["alquimista", "hechicero"]},
     "volumen_region": {"imperium": "book-general-01", "fell": "book-general-02", "wastes": "book-general-03", "barrenSea": "book-general-04"},
     "se_busca": {"isa": "WantedIsa", "orion": "WantedOrion", "kolanna": "WantedKolanna", "talia": "WantedTalia", "hilda": "WantedHilda"},
     "carteles": {"WantedIsa": "res://assets/libros/se_busca_isa.png", "WantedOrion": "res://assets/libros/se_busca_orion.png", "WantedKolanna": "res://assets/libros/se_busca_kolanna.png",
                  "WantedTalia": "res://assets/libros/se_busca_talia.png", "WantedHilda": "res://assets/libros/se_busca_hilda.png"},
     "mapa": {"atriles": 2, "desde_seg": 60, "hasta_seg": 1500, "dist": 600, "radio": 70},
     "arcana_leer": 20, "nombre": "Biblioteca", "desc": "Los libros que encuentras en los atriles del mapa y los carteles de «Se busca» de los Jinetes. Leer cada uno da arcana; completar una escuela da un bono permanente."}
json.dump(d, open("data/libros.json", "w"), ensure_ascii=False, indent=1)
import collections
print(len(libros), "libros", collections.Counter(l["escuela"] for l in libros))
