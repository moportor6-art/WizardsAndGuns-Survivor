# 0.16: recompensas y desafíos. Escribe data/recompensas.json y copia iconos del original a assets/recompensas/.
# Pruebas de caza (nombres del original, i2), la Mecana de recompensas y sus frases, el Tablón de objetivos
# (contratos), los desafíos con multiplicador y las misiones de cada región.
# Iconos: /home/claude/wagtools/ext_nombres.py /home/claude/wag/ui16 '^(ui-bounty-|Wanted1$|...)'
import json, os, shutil
from PIL import Image

UI = "/home/claude/wag/ui16"
I2 = "/home/claude/wag/volcado/i2.json"
OUT = "assets/recompensas"
os.makedirs(OUT, exist_ok=True)
t = json.load(open(I2))["terms"]
def es(k, defecto=""):
    v = t.get(k)
    return v[4] if v and v[4] else defecto

def copiar(n, tope, origen=UI):
    im = Image.open(os.path.join(origen, n + ".png")).convert("RGBA")
    bb = im.getbbox()
    if bb: im = im.crop(bb)
    im.thumbnail((tope, tope), Image.LANCZOS)
    im.save(os.path.join(OUT, n + ".png"))
    return "res://%s/%s.png" % (OUT, n)

PRUEBAS = {
    "imperium": ["Name/Item/BountyImperium", "ui-bounty-imperium"],
    "fell": ["Name/Item/BountyFell", "ui-bounty-fell"],
    "wastes": ["Name/Item/BountyFrozenWastes", "ui-bounty-wastes"],
    "barrenSea": ["Name/Item/BountyBarrenSea", "ui-bounty-barrensea"],
    "dorada": ["Name/Item/GoldenBounty", "ui-bounty-general"],
    "jefe": ["Name/Item/BountyIsa", "ui-bounty-isa"],
}
pruebas = {}
for k, (term, ic) in PRUEBAS.items():
    nombre = es(term, k)
    if k == "jefe":
        nombre = "Prueba de caza de jefe"
    pruebas[k] = {"nombre": nombre, "icono": copiar(ic, 96)}
# premios al canjear en la Mecana de recompensas
CANJE = {
    "region": {"recursos_region": 6, "arcana": 15, "receta": 0.25},
    "dorada": {"arcana": 40, "recursos": {"caos": 2, "vitae": 2}, "encantamiento": 1},
    "jefe": {"arma_especial": 1, "arcana": 60, "recursos": {"caos": 3}},
}
FRASES = {}
for r, pref in [("imperium", "Imperium"), ("fell", "Fell"), ("wastes", "Wastes"), ("barrenSea", "BarrenSea")]:
    FRASES[r] = [es("Dialogue/BountyDispenser%s%d" % (pref, i)) for i in range(1, 6) if es("Dialogue/BountyDispenser%s%d" % (pref, i))]
FRASES["nada"] = [es("Dialogue/BountyDispenserNoBounties", "¿Has capturado a algún objetivo?")]

DESAFIOS = [  # id, nombre, descripción, multiplicador, efecto
    ["rapidos", "Enemigos rápidos", "Los enemigos van un 25 % más rápido.", 1.2, {"velocidad": 1.25}],
    ["duros", "Enemigos duros", "Los enemigos tienen un 50 % más de vida.", 1.3, {"vida": 1.5}],
    ["fuertes", "Golpes fuertes", "Los enemigos hacen un 40 % más de daño.", 1.3, {"dano": 1.4}],
    ["elites", "Élites a montones", "Salen el triple de élites.", 1.25, {"elites": 3.0}],
    ["sin_pociones", "Sin pociones", "No puedes beber pociones.", 1.2, {"sin_pociones": True}],
    ["sin_armero", "Sin Armero", "El Armero no monta su forja.", 1.15, {"sin_armero": True}],
    ["sin_curacion", "Sin curación", "Los corazones y la regeneración no curan.", 1.25, {"sin_curacion": True}],
    ["cristal", "Cañón de cristal", "Empiezas con la mitad de la vida máxima.", 1.5, {"vida_jugador": 0.5}],
]
OBJETIVOS = [  # tipo, texto, cantidad base (por dificultad sube)
    ["recompensas", "Caza {n} objetivos de recompensa", 2],
    ["jefe", "Derrota al jefe del minuto {n}", 10],
    ["sobrevive", "Sobrevive hasta el minuto {n}", 15],
    ["escaneos", "Escanea {n} cosas nuevas", 4],
    ["bajas", "Derrota {n} enemigos", 1500],
    ["fallas", "Cierra {n} fallas del Caos", 1],
]
MISIONES = {}
for r in ["imperium", "fell", "wastes", "barrenSea"]:
    MISIONES[r] = [
        {"id": r + "_jefe10", "texto": "Derrota al jefe del minuto 10", "stat": "jefes", "n": 1, "premio": {"arcana": 30}},
        {"id": r + "_jefe20", "texto": "Derrota a los jefes de los minutos 10 y 20 en una partida", "stat": "jefes_partida", "n": 2, "premio": {"arcana": 50}},
        {"id": r + "_gana", "texto": "Gana la región", "stat": "victorias", "n": 1, "premio": {"arcana": 80, "prueba": "dorada"}},
        {"id": r + "_estrellas3", "texto": "Gana con ★★★ o más", "stat": "dificultad", "n": 3, "premio": {"arcana": 150}},
        {"id": r + "_cazas", "texto": "Caza 5 objetivos de recompensa (en total)", "stat": "recompensas", "n": 5, "premio": {"prueba": "dorada", "arcana": 40}},
        {"id": r + "_contrato", "texto": "Cumple un contrato del Tablón aquí", "stat": "contratos", "n": 1, "premio": {"arcana": 60}},
        {"id": r + "_desafio", "texto": "Gana con desafíos de ×1,5 o más", "stat": "victoria_desafio", "n": 1, "premio": {"prueba": "jefe"}},
    ]
d = {
    "_nota": "0.16: recompensas y desafíos (tools/recompensas_16.py)",
    "pruebas": pruebas, "canje": CANJE, "frases": FRASES,
    "mecana": {"nombre": es("Name/Building/BountyDispenser", "Mecana de recompensas"), "desc": es("Description/Building/BountyMechana"), "sprite": "res://assets/mapa/props/towerObject-bountydispenser/0.png"},
    "tablon": {"nombre": es("Name/Building/BountyBoard", "Tablón de objetivos"), "sprite": "res://assets/mapa/props/randomizer-bounty-mechantress/0.png"},
    "icono_contrato": copiar("map-icon-bounty", 64), "icono_cartel": copiar("Wanted1", 128),
    "desafios": [{"id": a, "nombre": b, "desc": c, "mult": m, "efecto": e} for a, b, c, m, e in DESAFIOS],
    "objetivos": [{"tipo": a, "texto": b, "n": n} for a, b, n in OBJETIVOS],
    "contratos": 3, "renovar": 10, "prob_dorada": 0.2,
    "misiones": MISIONES,
    "ayuda": [es("UI/Modal/Bounty1"), es("UI/Modal/Bounty2")],
}
json.dump(d, open("data/recompensas.json", "w"), ensure_ascii=False, indent=1)
print("recompensas:", len(pruebas), "pruebas,", len(DESAFIOS), "desafíos,", sum(len(v) for v in MISIONES.values()), "misiones")
