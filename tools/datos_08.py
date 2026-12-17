#!/usr/bin/env python3
"""0.8: los enemigos de las 4 regiones, los cultos pistoleros y el Caos -> data/enemigos.json (enemigos, regiones, modificadores).

La vida sale del prefab del cliente (ECSHealthComponent con su curva) y el daño a distancia del ataque del cliente
(DamageImpactor del prefab attack-*). El daño cuerpo a cuerpo no está en los prefabs (va en las líneas de tiempo de la IA):
se calcula por el nivel del enemigo (T01..T20) con la misma regla que se ajustó en la 0.1 (aojato T01 = 60).
La IA, las velocidades en px/s, las oleadas y los jefes por minuto son del port.
Se ejecuta después de datos_01.py (conserva los 9 enemigos del Imperium y sus jefes).
"""
import json, os, re, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "auditoria"))
from curvas import Tablas

V = os.environ.get("WAG_VOLCADO", "/home/claude/wag/volcado")
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
T = Tablas(json.load(open(f"{V}/tablas.json")))
I2 = json.load(open(f"{V}/i2.json")); ES = I2["langs"].index("ES")
ent = json.load(open(f"{V}/entidades.json"))
danos = json.load(open(f"{V}/danos.json"))
ruta_textos = os.path.join(RAIZ, "data", "textos_originales.json")
textos = json.load(open(ruta_textos))

def tr(term, respaldo=""):
    f = I2["terms"].get(term)
    if not f:
        return respaldo
    s = f[ES] or f[0] or respaldo
    textos[term] = s
    return s

def valor(nv):
    if not nv.get("useTableValue"):
        return float(nv.get("nonTableValue", 0.0))
    i = nv["id"]
    return T.evaluar({2: "damage-number-table", 3: "health-number-table"}.get(i["tableId"]), i["entryId"], nv["evaluationLocation"])

def vida_de(nombre):
    e = ent.get(nombre, {}).get("ECSHealthComponent")
    if not e:
        sys.exit("sin vida en el cliente: " + nombre)
    hm = e["healthMultiplier"]["numberTableValue"]
    mult = valor(hm) if hm.get("useTableValue") and hm["id"]["tableId"] == 3 else 1.0
    return round(e["sharedComponent"]["baseMaxHealth"] * mult)

def dano_de(nombre):
    d = danos.get(nombre)
    if not d:
        sys.exit("sin daño en el cliente: " + nombre)
    return round(valor(d[0]["amount"]), 1)

def nivel_de(nombre):
    m = re.search(r"-T(\d+)", nombre)
    return int(m.group(1)) if m else 1

def melee(nivel):
    return 40 + 12 * nivel   # T01 = 52 (el aojato de la 0.1 hace 60)

# ------------------------------------------------------------------ enemigos nuevos
# id: (entidad, ataque o None, término, sprite, ia, extra)
N = {
    # El Páramo
    "phibb":            ("fell-phibb-T03", None, "Name/NPC/Phibb", "phibb", "ladron", dict(velocidad=150, radio=16, escala=0.75)),
    "mama_phibb":       ("fell-phibb-T06-BOSS-phibbArmy", None, "Name/NPC/PhibbMama", "phibb_mama", "invocador", dict(velocidad=70, radio=34, escala=1.0, invoca="phibb", invoca_n=4, cada=9.0, base_ia="cuerpo")),
    "rrana":            ("fell-phrogg-T06", "attack-phibb-shoot1", "Name/NPC/Phrogg", "rrana", "tirador", dict(velocidad=85, radio=20, escala=0.8, distancia=200, cada=3.6, bala_vel=200, elemento="veneno")),
    "rrana_putrefacta": ("fell-phrogg-T07-BOSS-bigPhrogg", "attack-phibb-BOSS-shoot1", "Name/NPC/DecayedPhrogg", "rrana_putrefacta", "tirador", dict(velocidad=80, radio=30, escala=1.0, distancia=220, cada=2.6, bala_vel=210, rafaga=3, elemento="veneno")),
    "tio":              ("fell-swampUncle-T06", None, "Name/NPC/FellUncle", "tio", "golpe", dict(velocidad=110, radio=20, escala=0.75, area=95, cada=3.2)),
    "miliciano":        ("fell-swampUncle-T08-militia", None, "Name/NPC/Fell Militiaman", "miliciano", "embestida", dict(velocidad=95, radio=22, escala=0.75, cada=4.2)),
    "primo":            ("fell-swampCousin-postboss-T18", None, "Name/NPC/FellCousin", "primo", "oculto", dict(velocidad=95, radio=50, escala=1.0, revela=260, ia_revelado="golpe", area=150, cada=3.4, elemento="veneno")),
    "anarquista":       ("fell-fellBandit-T09", "attack-fellGunSlinger-shoot1", "Name/NPC/FellGunslinger", "anarquista", "tirador", dict(velocidad=100, radio=20, escala=0.75, distancia=250, cada=3.0, bala_vel=280, rafaga=4)),
    "granadero_paramo": ("fell-fellBandit-T10-BOSS-fellGrenadier", None, "Name/NPC/FellGrenadier", "granadero_paramo", "lanzador", dict(velocidad=95, radio=26, escala=0.9, distancia=300, cada=2.8, elemento="veneno", dano_ataque=180)),
    "mecana_corrupta":  ("fell-fellMechana-T07", "attack-fellMechana-shoot1", "Name/NPC/FellMechana", "mecana_corrupta", "tirador", dict(velocidad=70, radio=20, escala=0.8, distancia=240, cada=4.0, bala_vel=200, rafaga=2)),
    "saqueador_pantano":("fell-scavenger-T06", "attack-scavenger-shoot1-Fell", "Name/NPC/FellScavenger", "saqueador_pantano", "lanzador", dict(velocidad=95, radio=22, escala=0.7, distancia=280, cada=4.4, elemento="veneno")),
    "molybdos":         ("gunSlinger-fell-smg-01-T08-BOSS", "attack-gunSlinger-smg-01-shoot2", "Name/NPC/Mongo", "pistolero", "tirador", dict(velocidad=90, radio=30, escala=1.25, distancia=260, cada=2.0, bala_vel=320, rafaga=6, tinte="5a6270")),
    "jeremy":           ("fell-midstrong-neutral-swampGranny", None, "Name/NPC/UndyingHorror", "jeremy", "golpe", dict(velocidad=60, radio=34, escala=0.9, area=130, cada=4.0)),
    # El mar Árido
    "ermitano":         ("barrenSea-hermitCrab-T08", None, "Name/NPC/HermitCrab", "ermitano", "oculto", dict(velocidad=130, radio=18, escala=0.75, revela=200, ia_revelado="embestida", cada=3.0)),
    "violinista":       ("barrenSea-fiddlerCrab-T17", "attack-cactusFiddlerCrab-shoot1-2-coldBubble", "Name/NPC/Fiddler Crab", "violinista", "aliento", dict(velocidad=80, radio=26, escala=0.85, distancia=150, cada=3.8, elemento="frio")),
    "obsidiana":        ("barrenSea-fiddlerCrab-T18-fireCrab", "attack-cactusFiddlerCrab-shoot1-3-fire", "Name/NPC/ObsidianCrab", "obsidiana", "aliento", dict(velocidad=75, radio=28, escala=0.9, distancia=160, cada=3.4, elemento="fuego")),
    "patibulo":         ("barrenSea-fiddlerCrab-T20-BOSS-gallows", "attack-cactusFiddlerCrab-shoot1-3-fire", "Name/NPC/GallowsCrustacean", "patibulo", "aliento", dict(velocidad=80, radio=40, escala=1.1, distancia=170, cada=2.6, elemento="fuego")),
    "rape":             ("barrenSea-landAngler-T11", "attack-landangler-shoot1-2", "Name/NPC/AnglerFish", "rape", "salto", dict(velocidad=115, radio=24, escala=0.85, cada=3.6)),
    "rape_joven":       ("barrenSea-landAnglerSpeeder-T16-biteOnly", None, "Name/NPC/AnglerSpawn", "rape_joven", "cuerpo", dict(velocidad=170, radio=18, escala=0.7)),
    "reina_rape":       ("barrenSea-landAnglerQueen-postBoss-T20", "attack-landangler-shoot1-2", "Name/NPC/LandAnglerQueen", "reina_rape", "invocador", dict(velocidad=80, radio=60, escala=1.0, invoca="rape_joven", invoca_n=4, cada=8.0, base_ia="rayo", elemento="electrico")),
    "cazamagos":        ("barrenSea-mageHunter-T19", "attack-mageHunter-shoot1", "Name/NPC/MageHunter", "cazamagos", "oculto", dict(velocidad=120, radio=20, escala=0.75, revela=420, ia_revelado="francotirador", distancia=380, cada=3.6)),
    "cazamagos_elite":  ("barrenSea-mageHunter-T19-BOSS-mageAssassin", "attack-mageHunter-shoot1-mageAssassin", "Name/NPC/EliteMageHunter", "cazamagos_elite", "francotirador", dict(velocidad=130, radio=28, escala=1.0, distancia=400, cada=2.2, elemento="fuego")),
    "canon_pirata":     ("barrenSea-mechanaTurret-T15-pirateCannon", "attack-mechanaTurret-shoot1", "Name/NPC/PirateCannon", "canon_pirata", "torreta", dict(velocidad=0, radio=22, escala=0.8, cada=3.0, bala_vel=240, rafaga=4)),
    "rey_pirata":       ("barrenSea-scavenger-T17-BOSS-pirateKing", "attack-scavenger-shoot1-Barren", "Name/NPC/PirateKing", "rey_pirata", "lanzador", dict(velocidad=100, radio=34, escala=1.0, distancia=260, cada=2.2, elemento="fuerza")),
    "percebe":          ("barrenSea-scavenger-T16", "attack-scavenger-shoot1-Barren", "Name/NPC/BarnacleScavenger", "percebe", "lanzador", dict(velocidad=95, radio=22, escala=0.7, distancia=280, cada=4.2, elemento="fuego")),
    # Los Yermos gélidos
    "cachorro":         ("wastes-vulfPup-T04", None, "Name/NPC/VulfPup", "cachorro", "cuerpo", dict(velocidad=165, radio=16, escala=0.7, manada=3)),
    "vulf":             ("wastes-vulf-T07", None, "Name/NPC/Vulf", "vulf", "salto", dict(velocidad=145, radio=22, escala=0.8, cada=3.2, manada=3)),
    "vulf_viejo":       ("wastes-vulf-T07-parent", None, "Name/NPC/Vulf", "vulf_viejo", "salto", dict(velocidad=140, radio=24, escala=0.85, cada=3.0)),
    "vulf_real":        ("wastes-darkVulf-T12", "attack-vulf-shoot1", "Name/NPC/DarkVulf", "vulf_real", "aliento", dict(velocidad=150, radio=24, escala=0.85, distancia=150, cada=3.4, elemento="frio")),
    "colmillolargo":    ("wastes-snarl-postboss-T19", "attack-snarl-shoot1", "Name/NPC/Snarl", "colmillolargo", "aliento", dict(velocidad=150, radio=52, escala=1.0, distancia=180, cada=2.6, elemento="frio", salta=True)),
    "colmillolargo_viejo": ("wastes-vulf-T12-BOSS-3vulf-grandparent", "attack-snarl-shoot1", "Name/NPC/Snarl", "colmillolargo_viejo", "aliento", dict(velocidad=140, radio=40, escala=0.95, distancia=170, cada=3.0, elemento="frio")),
    "cachorro_colmillo":("wastes-vulfPup-T19-snarlPup", None, "Name/NPC/SnarlPup", "cachorro_colmillo", "cuerpo", dict(velocidad=170, radio=18, escala=0.75, manada=2)),
    "explorador":       ("wastes-barbarianWarrior-T11", None, "Name/NPC/BarbarianScout", "explorador", "embestida", dict(velocidad=105, radio=22, escala=0.75, cada=3.8)),
    "granadero_barbaro":("wastes-barbarianGunSlinger-T11", "attack-barbarianGunSlinger-shoot2-cold", "Name/NPC/BarbarianGunslinger", "granadero_barbaro", "lanzador", dict(velocidad=85, radio=24, escala=0.8, distancia=300, cada=3.6, elemento="frio", dano_ataque=170)),
    "zyra":             ("wastes-barbarianGunSlinger-T14-BOSS", "attack-barbarianGunSlinger-shoot2-freeze", "Name/NPC/BarbarianGrenadier", "zyra", "lanzador", dict(velocidad=95, radio=32, escala=1.0, distancia=300, cada=1.8, elemento="congelar", dano_ataque=220)),
    "guardia_rey":      ("wastes-barbarianKingsGuard-T14", None, "Name/NPC/Kingsguard", "guardia_rey", "golpe", dict(velocidad=95, radio=26, escala=0.85, area=110, cada=3.6)),
    "general_magna":    ("wastes-barbarianKingsGuard-T15-BOSS-darkKingsguard", None, "Name/NPC/EliteKingsguard", "general_magna", "golpe", dict(velocidad=110, radio=34, escala=1.0, area=150, cada=2.8)),
    "automata":         ("wastes-mechanaWarMech-T15", "attack-mechLander-shoot1", "Name/NPC/WarConstruct", "automata", "rayo", dict(velocidad=60, radio=44, escala=0.85, distancia=320, cada=3.8, elemento="fuego")),
    "automata_averiada":("wastes-mechanaWarmech-T12-miniboss", "attack-mechLander-shoot1", "Name/NPC/BrokenWarConstruct", "automata_averiada", "rayo", dict(velocidad=50, radio=40, escala=0.8, distancia=300, cada=4.4, elemento="fuego")),
    "saqueador_nieve":  ("wastes-scavenger-T11", "attack-scavenger-shoot1-Wastes", "Name/NPC/SnowScavenger", "saqueador_nieve", "lanzador", dict(velocidad=95, radio=22, escala=0.7, distancia=280, cada=4.2, elemento="frio")),
    # Imperium: la Mecana (las que invoca la Mecantadora, también en oleadas)
    "mecana_base":      ("imperium-lilMechana-T01-mechantress", "attack-lilMechana-shoot1", "Name/NPC/Mechana", "mechana", "tirador", dict(velocidad=75, radio=16, escala=0.8, distancia=220, cada=4.6, bala_vel=190, tinte="c9a27a")),
    "constructora_archimaga": ("imperium-mechanaConstruct-T17-postBoss-darkConstruct", "attack-lilMechana-shoot1-mechanaTurret-darkConstruct", "Name/NPC/ArchmagesConstruct", "constructo", "golpe", dict(velocidad=80, radio=40, escala=1.0, area=150, cada=3.4, tinte="6a4cff", mult_vida=0.12)),
    # el Caos (en todas las regiones a partir del minuto 12)
    "acaro":            ("chaos-chaosMite-T01", None, "Name/NPC/ChaosMite", "acaro", "explota", dict(velocidad=135, radio=18, escala=0.75, area=95, elemento="caos")),
    "ojo_caos":         ("chaos-chaosEye-T04", None, "Name/NPC/EyeOfChaos", "ojo_caos", "rayo", dict(velocidad=95, radio=26, escala=0.85, distancia=280, cada=3.6, elemento="caos", dano_ataque=140)),
    "devorador":        ("chaos-chaosSlug-T09", None, "Name/NPC/ChaosDevourer", "devorador", "invocador", dict(velocidad=55, radio=30, escala=0.85, invoca="acaro", invoca_n=2, cada=10.0, base_ia="lanzador", distancia=260, elemento="caos", dano_ataque=150)),
    "emisario":         ("chaos-chaosEmissary-T14", None, "Name/NPC/EmissaryOfChaos", "emisario", "golpe", dict(velocidad=110, radio=40, escala=0.9, area=140, cada=3.0, elemento="caos")),
    "testigo":          ("chaos-chaosWitness-T19", None, "Name/NPC/WitnessOfChaos", "testigo", "rayo", dict(velocidad=70, radio=40, escala=0.9, distancia=340, cada=2.8, elemento="caos", rafaga=3, dano_ataque=180)),
}
# los cultos pistoleros: 4 metales x (pistolero con su arma, o bombardero)
CULTOS = {"hierro": ("imperium", "Name/NPC/CultofIron", "b0533a"), "plomo": ("fell", "Name/NPC/CultofLead", "6b7480"),
          "cobalto": ("wastes", "Name/NPC/CultofCobalt", "3a6fd8"), "acero": ("barrenSea", "Name/NPC/CultofSteel", "c4ccd6")}
ARMAS = {"pistol": dict(ia="tirador", rafaga=1, cada=3.0, bala_vel=300, distancia=260),
         "rifle": dict(ia="francotirador", rafaga=1, cada=3.8, distancia=400),
         "shotgun": dict(ia="tirador", rafaga=5, cada=3.4, bala_vel=260, distancia=200, abanico=0.14),
         "smg": dict(ia="tirador", rafaga=4, cada=2.8, bala_vel=320, distancia=240)}
for metal, (reg, term, tinte) in CULTOS.items():
    for arma, ex in ARMAS.items():
        e = "gunSlinger-%s-%s-01-T%02d" % (reg, arma, {"imperium": 1, "fell": 6, "wastes": 11, "barrenSea": 16}[reg])
        N["pistolero_%s_%s" % (metal, arma)] = (e, "attack-gunSlinger-%s-01-shoot1" % arma, term, "pistolero", ex["ia"],
            dict(velocidad=95, radio=20, escala=0.75, tinte=tinte, culto=metal, arma=arma, **{k: v for k, v in ex.items() if k != "ia"}))
    e = "gunSlinger-%s-pistol-01-T%02d" % (reg, {"imperium": 1, "fell": 6, "wastes": 11, "barrenSea": 16}[reg])
    N["bombardero_%s" % metal] = (e, None, term, "pistolero", "lanzador", dict(velocidad=85, radio=20, escala=0.75, tinte=tinte, culto=metal,
        distancia=300, cada=3.4, elemento="fuerza", bombardero=True))

ruta = os.path.join(RAIZ, "data", "enemigos.json")
E = json.load(open(ruta))
for eid, (entidad, ataque, term, sprite, ia, ex) in N.items():
    o = {"entidad": entidad, "termino": term, "sprite": sprite, "ia": ia, "exp": 1, "oro": 1}
    o.update(ex)
    o["vida"] = vida_de(entidad)
    o["nivel"] = nivel_de(entidad)
    if "dano_ataque" not in o:
        o["dano_ataque"] = dano_de(ataque) if ataque else melee(o["nivel"])
    if ataque:
        o["ataque_entidad"] = ataque
    o["exp"] = 1 + o["nivel"] // 10   # los de nivel alto dan algo más, sin disparar el nivel del jugador
    o["oro"] = 1 + o["nivel"] // 10
    nombre = tr(term, eid)
    if eid.startswith(("pistolero_", "bombardero_")):
        nombre = "%s (%s)" % (nombre, {"pistol": "pistola", "rifle": "rifle", "shotgun": "trabuco", "smg": "varitralladora"}.get(ex.get("arma"), "bombardero"))
    o["nombre"] = nombre
    E["enemigos"][eid] = o

# ------------------------------------------------------------------ regiones: oleadas y jefes por minuto
def jefe(base, minuto, **k):
    j = dict(E["enemigos"][base]); j.update(base=base, minuto=minuto); j.update(k)
    return j

def cultos(metal, desde):
    return [{"cada": 9.0, "desde": desde, "grupo": 2, "hasta": 30, "tipos": {"pistolero_%s_pistol" % metal: 3, "pistolero_%s_rifle" % metal: 1, "pistolero_%s_shotgun" % metal: 2, "pistolero_%s_smg" % metal: 2, "bombardero_%s" % metal: 2}}]

CAOS = [{"cada": 9.0, "desde": 12, "grupo": 2, "hasta": 30, "tipos": {"acaro": 1}, "caos": True},
        {"cada": 16.0, "desde": 16, "grupo": 1, "hasta": 30, "tipos": {"ojo_caos": 1}, "caos": True},
        {"cada": 20.0, "desde": 20, "grupo": 1, "hasta": 30, "tipos": {"devorador": 1}, "caos": True},
        {"cada": 26.0, "desde": 24, "grupo": 1, "hasta": 30, "tipos": {"emisario": 1}, "caos": True},
        {"cada": 34.0, "desde": 27, "grupo": 1, "hasta": 30, "tipos": {"testigo": 1}, "caos": True}]

reg = {
    "imperium": {"nombre": tr("Name/Location/Imperium", "Imperium"), "suelo": "cobblestone-01", "brillo": [2.1, 1.95, 1.85], "estrellas": 1,
                 "musica": "imperium", "mult_vida": 1.0, "mult_dano": 1.0,
                 "oleadas": E["oleadas"] + [{"cada": 7.0, "desde": 4, "grupo": 2, "hasta": 30, "tipos": {"mecana_base": 1}},
                                             {"cada": 45.0, "desde": 26, "grupo": 1, "hasta": 30, "tipos": {"constructora_archimaga": 1}}] + cultos("hierro", 7) + CAOS,
                 "jefes": E["jefes"]},
    "fell": {"nombre": tr("Name/Location/TheFell", "El Páramo"), "suelo": "grass", "brillo": [2.2, 2.3, 2.0], "estrellas": 2,
             "musica": "imperium", "mult_vida": 0.5, "mult_dano": 0.55,
             "oleadas": [{"cada": 3.0, "desde": 0, "grupo": 2, "hasta": 30, "tipos": {"rrana": 1, "tio": 2}},
                         {"cada": 8.0, "desde": 1, "grupo": 1, "hasta": 30, "tipos": {"phibb": 1}},
                         {"cada": 4.5, "desde": 3, "grupo": 1, "hasta": 30, "tipos": {"saqueador_pantano": 1, "mecana_corrupta": 1}},
                         {"cada": 4.0, "desde": 6, "grupo": 2, "hasta": 30, "tipos": {"miliciano": 1, "tio": 1}},
                         {"cada": 5.0, "desde": 10, "grupo": 1, "hasta": 30, "tipos": {"anarquista": 1}},
                         {"cada": 16.0, "desde": 17, "grupo": 1, "hasta": 30, "tipos": {"jeremy": 1}},
                         {"cada": 1.2, "desde": 22, "grupo": 3, "hasta": 30, "tipos": {"rrana": 2, "tio": 1, "phibb": 1}}] + cultos("plomo", 7) + CAOS,
             "jefes": [jefe("mama_phibb", 10, mult_vida=0.6, escala=1.15), jefe("granadero_paramo", 15, elite=True),
                       jefe("molybdos", 20, mult_vida=1.0), jefe("rrana_putrefacta", 25, elite=True),
                       jefe("primo", 30, final=True, mult_vida=0.4)]},
    "barrenSea": {"nombre": tr("Name/Location/TheBarrenSea", "El mar Árido"), "suelo": "sand-01", "brillo": [1.7, 1.6, 1.5], "estrellas": 4,
                  "musica": "imperium", "mult_vida": 0.36, "mult_dano": 0.7,
                  "oleadas": [{"cada": 2.4, "desde": 0, "grupo": 2, "hasta": 30, "tipos": {"ermitano": 2, "rape_joven": 2}},
                              {"cada": 4.5, "desde": 2, "grupo": 1, "hasta": 30, "tipos": {"percebe": 1}},
                              {"cada": 14.0, "desde": 5, "grupo": 1, "hasta": 30, "tipos": {"canon_pirata": 1}},
                              {"cada": 4.0, "desde": 6, "grupo": 1, "hasta": 30, "tipos": {"rape": 2, "violinista": 1}},
                              {"cada": 9.0, "desde": 11, "grupo": 1, "hasta": 30, "tipos": {"cazamagos": 1}},
                              {"cada": 10.0, "desde": 16, "grupo": 1, "hasta": 30, "tipos": {"obsidiana": 1}},
                              {"cada": 1.2, "desde": 22, "grupo": 3, "hasta": 30, "tipos": {"ermitano": 2, "rape_joven": 2, "rape": 1}}] + cultos("acero", 8) + CAOS,
                  "jefes": [jefe("rey_pirata", 10, mult_vida=0.45), jefe("obsidiana", 15, elite=True, escala=1.1),
                            jefe("cazamagos_elite", 20, mult_vida=0.4), jefe("patibulo", 25, elite=True),
                            jefe("reina_rape", 30, final=True, mult_vida=0.3)]},
    "wastes": {"nombre": tr("Name/Location/TheFrozenWastes", "Los Yermos gélidos"), "suelo": "snow-01", "brillo": [1.05, 1.08, 1.15], "estrellas": 3,
               "musica": "imperium", "mult_vida": 0.4, "mult_dano": 0.7,
               "oleadas": [{"cada": 2.6, "desde": 0, "grupo": 1, "hasta": 30, "tipos": {"cachorro": 3, "vulf": 1}},
                           {"cada": 4.5, "desde": 2, "grupo": 1, "hasta": 30, "tipos": {"saqueador_nieve": 1, "explorador": 1}},
                           {"cada": 5.0, "desde": 5, "grupo": 1, "hasta": 30, "tipos": {"granadero_barbaro": 1, "vulf_viejo": 1}},
                           {"cada": 6.0, "desde": 9, "grupo": 1, "hasta": 30, "tipos": {"vulf_real": 1, "guardia_rey": 1}},
                           {"cada": 14.0, "desde": 13, "grupo": 1, "hasta": 30, "tipos": {"automata_averiada": 1}},
                           {"cada": 8.0, "desde": 18, "grupo": 1, "hasta": 30, "tipos": {"cachorro_colmillo": 1}},
                           {"cada": 1.2, "desde": 22, "grupo": 2, "hasta": 30, "tipos": {"cachorro": 2, "vulf": 2, "explorador": 1}}] + cultos("cobalto", 7) + CAOS,
               "jefes": [jefe("zyra", 10, mult_vida=0.35), jefe("colmillolargo_viejo", 15, elite=True),
                         jefe("general_magna", 20, mult_vida=1.0), jefe("automata", 25, elite=True),
                         jefe("colmillolargo", 30, final=True, mult_vida=1.0)]},
}
E["regiones"] = reg
E["orden_regiones"] = ["imperium", "fell", "wastes", "barrenSea"]

# ------------------------------------------------------------------ modificadores de élite del original (mod-table-generic-phase1)
E["modificadores"] = {
    "fuerte":         {"nombre": "Fuerte", "dano": 2.0, "color": "ff5a3c", "mod_set": 6},
    "robusto":        {"nombre": "Robusto", "vida": 1.5, "dano": 1.75, "color": "c08040", "mod_set": 7},
    "veloz":          {"nombre": "Veloz", "velocidad": 2.0, "color": "ffe14a", "mod_set": 8},
    "inmune":         {"nombre": "Inmune", "inmune": ["fuego", "frio", "congelar", "veneno", "miedo", "aturdir"], "color": "ffffff", "mod_set": 61},
    "regenera":       {"nombre": "Regenerador", "regen": 0.02, "regen_cada": 0.55, "color": "5aff7a", "mod_set": 12},
    "igneo":          {"nombre": "Ígneo", "inmune": ["fuego"], "resiste": "fuego", "rastro": "fuego", "color": "ff7a1a", "mod_set": 9},
    "gelido":         {"nombre": "Gélido", "inmune": ["frio", "congelar"], "resiste": "frio", "rastro": "frio", "color": "8fd8ff", "mod_set": 10},
    "venenoso":       {"nombre": "Venenoso", "inmune": ["veneno"], "resiste": "veneno", "rastro": "veneno", "color": "8cff3a", "mod_set": 11},
    "electrico":      {"nombre": "Eléctrico", "resiste": "electrico", "rastro": "electrico", "color": "c8a0ff", "mod_set": 13},
    "mortero_fuego":  {"nombre": "Mortero de fuego", "inmune": ["fuego"], "resiste": "fuego", "mortero": "fuego", "color": "ff9a3a", "mod_set": 38},
    "mortero_frio":   {"nombre": "Mortero de hielo", "inmune": ["frio", "congelar"], "resiste": "frio", "mortero": "frio", "color": "a8e4ff", "mod_set": 43},
    "mortero_veneno": {"nombre": "Mortero de veneno", "inmune": ["veneno"], "resiste": "veneno", "mortero": "veneno", "color": "b4ff6a", "mod_set": 32},
    "mortero_electrico": {"nombre": "Mortero eléctrico", "resiste": "electrico", "mortero": "electrico", "color": "d6b8ff", "mod_set": 48},
    "mortero_fuerza": {"nombre": "Mortero de fuerza", "mortero": "fuerza", "color": "d0c0a0", "mod_set": 53},
    "onda_fuerza":    {"nombre": "Onda de fuerza", "onda": "fuerza", "color": "e8d8b0", "mod_set": 59},
    "gravedad":       {"nombre": "Gravedad", "onda": "gravedad", "color": "9a6aff", "mod_set": 60},
    "anillo":         {"nombre": "Anillo de proyectiles", "anillo": 8, "color": "ff6ad8", "mod_set": 62},
    "vida_doble":     {"nombre": "Vida doble", "vida": 2.0, "color": "ff4a6a", "mod_set": 5},
}

json.dump(E, open(ruta, "w"), ensure_ascii=False, indent=1, sort_keys=True)
json.dump(textos, open(ruta_textos, "w"), ensure_ascii=False, indent=1, sort_keys=True)
print("enemigos", len(E["enemigos"]), "| nuevos", len(N), "| regiones", list(reg), "| modificadores", len(E["modificadores"]))
