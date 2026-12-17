# 0.25: comparación completa con el original -> docs/COMPARACION.md
# Lee el volcado del cliente (WAG_VOLCADO, por defecto /home/claude/wag/volcado) y los datos del juego, y cuenta qué
# hay del original y qué falta, por apartado. No sube nada del cliente: solo nombres de ids y recuentos.
import json, os, re, collections
V = os.environ.get("WAG_VOLCADO", "/home/claude/wag/volcado")
AUD = os.environ.get("WAG_AUDIO", "/home/claude/wag/audio")
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def j(f): return json.load(open(os.path.join(R, "data", f)))
def gos(f): return [v["m_Name"] for v in json.load(open(os.path.join(V, f))).values() if v.get("_tipo") == "GameObject"]
items, recetas = gos("items.json"), gos("recipes.json")
ent = json.load(open(os.path.join(V, "entidades.json")))
filas, faltas = [], {}
# ids del original sin terminar (nombre provisional «LifePotion01», ataques «placeholder», marcados deprecated o de tutorial):
# no cuentan como que falten
SIN_TERMINAR = {"antidote", "cleanse", "immunePoison-deprecated", "chaos-chaosMite-mini-tutorial-T01", "necro-dangle-T00",
                "necro-bigDangle-T00", "necro-dangleHerder-T00", "mortar-base"}

def apartado(nombre, orig, nuestro, nota="", mostrar=40):
    orig, nuestro = set(orig) - SIN_TERMINAR, set(nuestro)
    hay = orig & nuestro
    falta = sorted(orig - nuestro)
    pc = 100.0 * len(hay) / max(1, len(orig))
    filas.append((nombre, len(orig), len(hay), pc, nota))
    if falta and mostrar > 0:
        faltas[nombre] = falta[:mostrar] + (["… y %d más" % (len(falta) - mostrar)] if len(falta) > mostrar else [])

# enemigos: entidades del original con escalón (-T<n>) que tienen vida, contra los "entidad" de nuestros datos
en = j("enemigos.json")["enemigos"]
nuestras = {str(v.get("entidad", "")) for v in en.values()}
for f, k in (("caos.json", "enemigos"), ("jefes.json", "enemigos"), ("jefes.json", "jefes")):
    for v in j(f).get(k, {}).values():
        nuestras |= {str(v.get("entidad", ""))} | set(v.get("entidades_extra", []))
sinf = j("sinfin.json")
nuestras |= {"chaos-chaosMite-mini-T01"} if any(float(e.get("vida", 1)) < 1 for g in sinf["grupos"] for e in g["enemigos"]) else set()
ori_en = [k for k, v in ent.items() if re.search(r"-T\d+$", k) and "ECSHealthComponent" in v and not k.startswith(("tmp", "delete", "z-", "player", "towerObject", "buildObject", "trap"))]
por_region = collections.defaultdict(list)
for k in ori_en:
    por_region[k.split("-")[0]].append(k)
for reg in sorted(por_region, key=lambda r: -len(por_region[r])):
    if len(por_region[reg]) >= 3:
        apartado("Enemigos · " + reg, por_region[reg], nuestras, "por entidad del original (`-T<escalón>`)")

# balas, pólvoras, pociones, encantamientos, armas
apartado("Balas", [x[len("item-bullet-"):] for x in recetas if x.startswith("item-bullet-")], j("balas.json").keys())
pol_jug = set()
for fam, d in j("mejoras.json").get("polvoras", {}).items():
    pol_jug.add(fam)
apartado("Pólvoras (datos)", [x[len("item-powder-"):] for x in recetas if x.startswith("item-powder-")], j("polvoras.json").keys(),
         "las que no hacen nada en un survivor (base, random, wavy, removedamage, homing-friendly) no se juegan")
ob = j("objetos.json")
apartado("Pociones", [x[len("item-potion-"):] for x in items if x.startswith("item-potion-")], ob["pociones"].keys(), "+4 venenos de receta")
apartado("Encantamientos", [x[len("item-enchantment-"):] for x in items if x.startswith("item-enchantment-")], ob["encantamientos"].keys())
niveles = set()
for f in j("familias_armas.json").values():
    for n in f.get("niveles", []):
        niveles.add(str(n if not isinstance(n, dict) else n.get("id", "")))
guns = [x[len("item-gun-"):] for x in items if x.startswith("item-gun-")]
# armas del jugador (sin las de los enemigos, construir, escáner y ejemplos): por modelo (sin el nivel ni la tirada)
def modelo(g): return re.sub(r"-\d.*$", "", g)
jugables = [g for g in guns if not g.startswith(("projectile-", "build-", "scan")) and not re.search(r"(tutorial|example)", g)]
fam_nuestras = {modelo(n) for n in niveles} | set(j("familias_armas.json").keys())
apartado("Armas (modelos)", {modelo(g) for g in jugables}, fam_nuestras, "cada modelo con sus niveles; las tiradas al azar del original van en el mismo modelo")
for cat in ("hat", "robes", "masks", "gloves", "boots", "amulet", "eyes", "backpack"):
    apartado("Equipo · " + cat, [x for x in items if x.startswith("item-%s-" % cat)], [], "plan: los *glamours* de la 1.2.1", 0)

# música
son = j("sonidos.json")
usados = {os.path.splitext(str(v))[0] for v in son.get("origen", {}).values()}
mus = [os.path.splitext(f)[0] for f in os.listdir(os.path.join(AUD, "Music")) if f.endswith(".ogg")]
apartado("Música (pistas y capas)", mus, usados, "cuenta las capas de noche, combate y Caos; lo que queda son mezclas alternativas de esas capas (Vapor, Dark Pulses), las versiones sin frío de los Yermos, las capas del atraco y trozos de cinemática", 60)

o = ["# Comparación con el original (0.25)", "",
     "Generada con `tools/auditoria/comparar_025.py` sobre el volcado del cliente. Cuenta ids del original contra los datos del juego.",
     "No cuentan los ids que el original dejó sin terminar: " + ", ".join("`%s`" % x for x in sorted(SIN_TERMINAR)) + ".", "",
     "| Apartado | Original | En el juego | % | Nota |", "|---|---:|---:|---:|---|"]
for n, a, b, pc, nota in filas:
    o.append("| %s | %d | %d | %.0f %% | %s |" % (n, a, b, pc, nota))
o += ["", "## Lo que falta, por apartado", ""]
for n, l in faltas.items():
    if l:
        o.append("**%s**: %s" % (n, ", ".join("`%s`" % x for x in l)))
        o.append("")
os.makedirs(os.path.join(R, "docs"), exist_ok=True)
open(os.path.join(R, "docs", "COMPARACION.md"), "w").write("\n".join(o) + "\n")
for n, a, b, pc, nota in filas:
    print("%-34s %4d %4d %5.0f%%" % (n, a, b, pc))
