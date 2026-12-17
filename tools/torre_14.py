# 0.14 / 0.15: la Torre. Escribe data/torre.json y copia los sprites del original (sacados con
# /home/claude/wagtools/torre_ext.py a /home/claude/wag/torre) a assets/torre/.
# Recursos, de dónde salen, recetas de las estaciones (mortero, caldero, máquina de coser), escaneo,
# baúl y venta; y (0.15) edificios, decoración, logros y tienda permanente.
import json, os, shutil, sys
from PIL import Image

SRC = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/wag/torre"
OUT = "assets/torre"
os.makedirs(OUT, exist_ok=True)

def copiar(nombre, tope):
    im = Image.open(os.path.join(SRC, nombre + ".png")).convert("RGBA")
    bb = im.getbbox()
    if bb:
        im = im.crop(bb)
    im.thumbnail((tope, tope), Image.LANCZOS)
    im.save(os.path.join(OUT, nombre.replace(" ", "_") + ".png"))
    return "res://%s/%s.png" % (OUT, nombre.replace(" ", "_"))

RECURSOS = [
    ("hierro", "Lingote de hierro", "ui-resource-ironingot", "De los pistoleros y bombarderos de hierro y de los hierros del Imperium."),
    ("plomo", "Lingote de plomo", "ui-resource-leadingot", "Del culto del plomo."),
    ("acero", "Lingote de acero", "ui-resource-steelingot", "Del culto del acero."),
    ("cobalto", "Chatarra de cobalto", "ui-resource-cobaltScrap", "Del culto del cobalto y de los depósitos del Páramo."),
    ("mecana", "Tripas de mecana", "ui-resource-mechanaguts", "De las mecanas, autómatas, constructoras y torretas."),
    ("helecho", "Helecho", "item-resource-fiddleheadfern", "De los helechos del Imperium y de ácaros y rranas."),
    ("pelaje", "Pelaje arrancado", "ui-resource-uprootedfur", "De vulfs, cachorros, colmillolargos y cabricornios."),
    ("ojos", "Ojos frescos", "ui-resource-fresheyeballs", "De aojatos, testigos y ojos del Caos."),
    ("sal", "Trozo de sal", "ui-resource-saltchunk", "De los depósitos de sal del Mar Yermo y de sus criaturas."),
    ("madera", "Madera", "ui-resource-wood", "De los saqueadores, milicianos y gente del Fell."),
    ("vitae", "Vitae", "ui-resource-vitae", "La esencia de la vida: la suelta cualquier enemigo de vez en cuando."),
    ("caos", "Corazón del Caos", "ui-resource-chaos-heart", "De los jefes, las élites, las fallas y los fragmentos."),
]
# palabra del enemigo -> recurso (la primera que encaje)
FUENTES = [["plomo", "plomo"], ["acero", "acero"], ["cobalto", "cobalto"], ["hierro", "hierro"],
    ["mecana", "mecana"], ["automata", "mecana"], ["mecaguardian", "mecana"], ["constructora", "mecana"], ["torreta", "mecana"],
    ["vulf", "pelaje"], ["cachorro", "pelaje"], ["colmillo", "pelaje"], ["cabricornio", "pelaje"],
    ["aojato", "ojos"], ["testigo", "ojos"], ["ojo_caos", "ojos"], ["rrana", "helecho"], ["acaro", "helecho"],
    ["percebe", "sal"], ["rape", "sal"], ["pirata", "sal"],
    ["saqueador", "madera"], ["miliciano", "madera"], ["ermitano", "madera"], ["explorador", "madera"], ["anarquista", "madera"], ["granadero", "madera"]]
REGION_DEFECTO = {"imperium": "hierro", "fell": "madera", "wastes": "cobalto", "barrenSea": "sal"}
OBJETOS_MAPA = [["iron", "hierro"], ["fern", "helecho"], ["mechana", "mecana"], ["cobalt", "cobalto"], ["salt", "sal"]]

POCIONES = {"healing-01": {"vitae": 1, "helecho": 1}, "healing-02": {"vitae": 2, "helecho": 2}, "healing-03": {"vitae": 3, "pelaje": 2},
    "healing-04": {"vitae": 5, "ojos": 2, "caos": 1}, "regen-weak": {"vitae": 1, "helecho": 2}, "coffee-1": {"helecho": 2, "sal": 1},
    "coffee-2": {"helecho": 3, "sal": 2}, "coffee-3": {"helecho": 4, "sal": 3, "vitae": 1}, "speedUp-1": {"mecana": 2, "vitae": 1},
    "water-burst-1": {"sal": 3}, "resistPoison-weak": {"ojos": 1, "vitae": 1},
    "reduce-chaos-weak": {"caos": 1, "vitae": 1}, "reduce-chaos-med": {"caos": 2, "ojos": 1, "vitae": 1}}
# pólvora (por palabra de su familia) -> coste para molerla en el mortero
POLVORAS = [["fire", {"madera": 2, "sal": 1}], ["oil", {"madera": 2, "sal": 1}], ["cold", {"sal": 2, "helecho": 1}], ["freeze", {"sal": 2, "helecho": 1}],
    ["electric", {"cobalto": 2, "mecana": 1}], ["lightning", {"cobalto": 2, "mecana": 1}], ["poison", {"ojos": 1, "helecho": 2}],
    ["fear", {"ojos": 2, "vitae": 1}], ["charm", {"ojos": 1, "vitae": 1}], ["crit", {"acero": 2, "hierro": 1}],
    ["force", {"hierro": 2, "acero": 1}], ["shatter", {"hierro": 2, "acero": 1}], ["telekinesis", {"hierro": 2, "mecana": 1}],
    ["constitution", {"pelaje": 2, "hierro": 1}], ["strength", {"pelaje": 2, "hierro": 1}],
    ["homing", {"mecana": 2, "plomo": 1}], ["speed", {"mecana": 2, "plomo": 1}], ["boomerang", {"mecana": 2, "plomo": 1}],
    ["wave", {"mecana": 1, "plomo": 2}], ["random", {"mecana": 1, "plomo": 2}], ["trail-water", {"sal": 2, "vitae": 1}],
    ["aoe", {"plomo": 2, "hierro": 1}], ["passthrough", {"plomo": 2, "acero": 1}], ["damagetoforce", {"hierro": 2, "acero": 1}],
    ["reverse", {"hierro": 2, "acero": 1}], ["max-charm", {"ojos": 1, "vitae": 1}], ["", {"hierro": 2, "plomo": 1}]]

ESTACIONES = {
    "carga": {"nombre": "Mesa de carga", "sprite": "loading-bench", "desc": "Prepara la próxima partida: arma y bala iniciales, pólvora, encantamientos y pociones."},
    "mortero": {"nombre": "Mortero", "sprite": "crafting-mortarandpestle", "desc": "Muele pólvoras que ya encontraste para empezar con ellas."},
    "costura": {"nombre": "Máquina de coser", "sprite": "sewing-mechana", "desc": "Cose en tu ropa los encantamientos que ya encontraste."},
    "caldero": {"nombre": "Caldero", "sprite": "crafting-cauldron", "desc": "Prepara pociones con los recursos de tus partidas."},
    "investigacion": {"nombre": "Investigación", "sprite": "research-sorcerer-fire", "desc": "Los árboles de investigación del original (arcana)."},
    "baul": {"nombre": "Baúl", "sprite": "storagechest-wood", "desc": "Lo que guardaste al acabar, lo que preparaste y tus recursos."},
    "bestiario": {"nombre": "Escáner", "sprite": "scanning-gun-book", "desc": "Lo que escaneaste: enemigos, jefes y edificios."},
    # 0.15
    "construir": {"nombre": "Planos", "sprite": "workbench", "desc": "Construye y mejora las salas de la Torre."},
    "tienda": {"nombre": "Tienda de la Torre", "sprite": "alchemist-cabinet", "desc": "Decoración, paquetes de recursos y mejoras permanentes (arcana)."},
    "logros": {"nombre": "Logros", "sprite": "statue-magus", "desc": "Tus hazañas y lo que desbloquean."},
}

EDIFICIOS = {
    "biblioteca": {"nombre": "Biblioteca", "sprite": "general-bookshelf", "max": 3, "bono": "experiencia", "por_nivel": 0.05, "desc": "+5 % de experiencia por nivel.", "coste": {"madera": 6, "helecho": 3, "arcana": 40}},
    "armeria": {"nombre": "Armería", "sprite": "workbench", "max": 2, "bono": "recamaras", "por_nivel": 1, "desc": "+1 recámara en el arma inicial por nivel.", "coste": {"hierro": 8, "acero": 4, "arcana": 60}},
    "jardin": {"nombre": "Jardín", "sprite": "planter box", "max": 3, "bono": "vida", "por_nivel": 0.04, "desc": "+4 % de vida máxima por nivel.", "coste": {"helecho": 6, "vitae": 2, "arcana": 40}},
    "horno": {"nombre": "Horno", "sprite": "furnace", "max": 3, "bono": "oro", "por_nivel": 0.06, "desc": "+6 % de oro por nivel.", "coste": {"madera": 5, "hierro": 4, "arcana": 40}},
    "altar": {"nombre": "Altar de resurrección", "sprite": "resurrection-altar", "max": 1, "bono": "resurreccion", "por_nivel": 1, "desc": "Una vez por partida, vuelves a la vida con la mitad de la vida.", "coste": {"caos": 5, "vitae": 6, "ojos": 4, "arcana": 200}},
    "almacen": {"nombre": "Almacén", "sprite": "storagechest-iron", "max": 2, "bono": "baul", "por_nivel": 2, "desc": "+2 huecos en el baúl y en el almacén por nivel.", "coste": {"madera": 6, "hierro": 4, "arcana": 30}},
    "sastreria": {"nombre": "Sastrería", "sprite": "sewingmachine", "max": 2, "bono": "encantamientos", "por_nivel": 1, "desc": "+1 encantamiento cosido al empezar por nivel.", "coste": {"pelaje": 6, "acero": 3, "mecana": 3, "arcana": 80}},
    "laboratorio": {"nombre": "Laboratorio", "sprite": "research-magus-life", "max": 2, "bono": "investigacion", "por_nivel": 0.08, "desc": "Te devuelve el 8 % de la arcana de cada investigación por nivel.", "coste": {"cobalto": 5, "sal": 5, "ojos": 3, "arcana": 80}},
    "observatorio": {"nombre": "Observatorio", "sprite": "research-mechana", "max": 2, "bono": "escaneo", "por_nivel": 0.5, "desc": "+50 % de arcana al escanear por nivel.", "coste": {"mecana": 6, "cobalto": 3, "arcana": 50}},
}
DECO = [  # id (sprite), nombre, precio en arcana (0: solo por logro)
    ("statue-magus", "Estatua del Magus", 0), ("statue-alchemi", "Estatua de Alchemi", 120), ("statue-solus", "Estatua de Solus", 120), ("statue-broken", "Estatua rota", 60),
    ("magus-bookshelf", "Librería del Magus", 90), ("sorcerer-bookshelf", "Librería del hechicero", 90), ("warlock-bookshelf", "Librería del brujo", 0), ("alchemist-bookshelf", "Librería del alquimista", 90),
    ("painting", "Cuadro", 50), ("soulfragmentlamp", "Lámpara de fragmentos de alma", 0), ("airplants", "Plantas del aire", 40), ("magus-floating-planter", "Macetero flotante", 70),
    ("leadlinedplanter", "Macetero de plomo", 50), ("alchemist-bigflask", "Gran matraz", 80), ("alchemist-snowglobe", "Bola de nieve", 0), ("alchemist-weighingscale", "Balanza", 60),
    ("alchemist-desk", "Escritorio del alquimista", 70), ("wood-table-cluttered", "Mesa abarrotada", 40), ("wood-shelf-large", "Estantería grande", 50), ("wooden-wardrobe", "Armario", 60),
    ("cobaltcask", "Barril de cobalto", 40), ("deadwoodstool", "Taburete de madera muerta", 30), ("sorcerer-tower", "Torre del hechicero", 0), ("research-warlock-insanity", "Estación de la locura", 150),
    ("research-sorcerer-lightning", "Estación del rayo", 150), ("research-alchemist-frost", "Estación de la escarcha", 0)]
LOGROS = [  # id, nombre, descripción, [estadística, cantidad], premio
    ("partida1", "Primera salida", "Juega una partida.", ["partidas", 1], {"arcana": 20}),
    ("partida10", "Veterano", "Juega 10 partidas.", ["partidas", 10], {"arcana": 60}),
    ("partida50", "Incansable", "Juega 50 partidas.", ["partidas", 50], {"deco": "soulfragmentlamp"}),
    ("victoria1", "Primera victoria", "Gana una partida.", ["victorias", 1], {"arcana": 80}),
    ("victoria5", "Pistolero de oficio", "Gana 5 partidas.", ["victorias", 5], {"arcana": 150}),
    ("victoria20", "Leyenda del Gunmancer", "Gana 20 partidas.", ["victorias", 20], {"deco": "statue-magus"}),
    ("imperium", "Señor del Imperium", "Gana en el Imperium.", ["region_imperium", 1], {"recursos": {"hierro": 10}}),
    ("fell", "Superviviente del Fell", "Gana en el Fell.", ["region_fell", 1], {"recursos": {"madera": 10}}),
    ("wastes", "Rey del Páramo", "Gana en el Páramo.", ["region_wastes", 1], {"recursos": {"cobalto": 10}}),
    ("barrenSea", "Pirata del Mar Yermo", "Gana en el Mar Yermo.", ["region_barrenSea", 1], {"deco": "sorcerer-tower"}),
    ("estrellas5", "Pesadilla", "Gana con ★★★★★.", ["mejor_dificultad", 5], {"arcana": 500}),
    ("bajas1k", "Mil bajas", "Derrota 1.000 enemigos en total.", ["bajas", 1000], {"arcana": 40}),
    ("bajas10k", "Diez mil bajas", "Derrota 10.000 enemigos en total.", ["bajas", 10000], {"arcana": 120}),
    ("bajas50k", "Exterminador", "Derrota 50.000 enemigos en total.", ["bajas", 50000], {"deco": "warlock-bookshelf"}),
    ("jefes5", "Cazajefes", "Derrota 5 jefes.", ["jefes", 5], {"recursos": {"caos": 3}}),
    ("jefes25", "Matarreyes", "Derrota 25 jefes.", ["jefes", 25], {"arcana": 200}),
    ("nivel50", "Bien armado", "Llega al nivel 50 en una partida.", ["nivel_max", 50], {"arcana": 50}),
    ("nivel100", "Armado hasta los dientes", "Llega al nivel 100 en una partida.", ["nivel_max", 100], {"arcana": 120}),
    ("escaneo10", "Curioso", "Escanea 10 cosas.", ["escaneos", 10], {"arcana": 40}),
    ("escaneo40", "Naturalista", "Escanea 40 cosas.", ["escaneos", 40], {"deco": "alchemist-snowglobe"}),
    ("escaneo80", "Enciclopedista", "Escanea 80 cosas.", ["escaneos", 80], {"arcana": 250}),
    ("recursos100", "Recolector", "Consigue 100 recursos.", ["recursos", 100], {"arcana": 40}),
    ("recursos1000", "Acaparador", "Consigue 1.000 recursos.", ["recursos", 1000], {"deco": "research-alchemist-frost"}),
    ("construir1", "Primera piedra", "Construye o mejora una sala.", ["edificios", 1], {"arcana": 30}),
    ("construir10", "Arquitecto", "Construye o mejora 10 veces.", ["edificios", 10], {"arcana": 150}),
    ("construir_todo", "La Torre completa", "Lleva todas las salas al máximo.", ["edificios_max", 1], {"arcana": 400}),
    ("deco4", "Hogar", "Coloca 4 decoraciones.", ["deco_puestas", 4], {"arcana": 40}),
    ("deco8", "Hogar, dulce hogar", "Llena los 8 huecos de decoración.", ["deco_puestas", 8], {"arcana": 100}),
    ("pociones10", "Boticario", "Prepara 10 pociones en el caldero.", ["pociones_hechas", 10], {"recursos": {"vitae": 5}}),
    ("polvoras10", "Polvorista", "Muele 10 pólvoras.", ["polvoras_hechas", 10], {"recursos": {"sal": 6}}),
    ("arcana5k", "Erudito", "Consigue 5.000 de arcana en total.", ["arcana_total", 5000], {"arcana": 150}),
]
TIENDA = [  # paquetes de recursos y mejoras permanentes (la decoración con precio también se vende aquí)
    {"id": "paquete_hierro", "nombre": "Paquete de hierro y plomo", "precio": 40, "recursos": {"hierro": 5, "plomo": 3}},
    {"id": "paquete_madera", "nombre": "Paquete de madera y helecho", "precio": 40, "recursos": {"madera": 5, "helecho": 4}},
    {"id": "paquete_vitae", "nombre": "Frasco de vitae", "precio": 60, "recursos": {"vitae": 4}},
    {"id": "paquete_raro", "nombre": "Cofre de cobalto, sal y acero", "precio": 70, "recursos": {"cobalto": 3, "sal": 3, "acero": 3}},
    {"id": "cinturon", "nombre": "Cinturón ampliado", "precio": 150, "max": 2, "mejora": "cinturon", "desc": "+1 poción preparada al empezar (por nivel)."},
    {"id": "polvorin", "nombre": "Polvorín", "precio": 180, "max": 1, "mejora": "polvorin", "desc": "Empiezas con 2 pólvoras del almacén en vez de 1."},
]

datos = {
    "_nota": "0.14/0.15: la Torre (tools/torre_14.py). Recursos y de dónde salen, recetas, escaneo, baúl; edificios, decoración, logros y tienda.",
    "recursos": {}, "fuentes": FUENTES, "region_defecto": REGION_DEFECTO, "objetos_mapa": OBJETOS_MAPA,
    "prob_recurso": 0.05, "prob_vitae": 0.015, "elite_recursos": 2, "jefe_recursos": 6, "jefe_caos": 2, "evento_caos": 1,
    "pociones": POCIONES, "polvoras": POLVORAS,
    "coser": {"base": {"pelaje": 2, "helecho": 1}, "caro": {"caos": 1}, "valor_caro": 50},
    "escaneo": {"seg": 1.5, "radio_enemigo": 170, "radio_objeto": 140, "arcana_enemigo": 6, "arcana_jefe": 25, "arcana_objeto": 3},
    "baul": {"pociones": 3, "almacen": 6},
    "venta": {"pocion": 2, "oro_por_arcana": 50, "oro_max": 6},
    "inicio": {"encantamientos": 1, "pociones": 1, "polvoras": 1},
    "estaciones": {}, "edificios": {}, "deco": [], "deco_huecos": 8, "deco_bono": 0.005, "logros": [], "tienda": TIENDA,
}
for rid, nom, ic, desc in RECURSOS:
    datos["recursos"][rid] = {"nombre": nom, "icono": copiar(ic, 96), "desc": desc}
for k, e in ESTACIONES.items():
    e = dict(e); e["sprite"] = copiar(e["sprite"], 260); datos["estaciones"][k] = e
for k, e in EDIFICIOS.items():
    e = dict(e); e["sprite"] = copiar(e["sprite"], 220); datos["edificios"][k] = e
for sid, nom, precio in DECO:
    datos["deco"].append({"id": sid, "nombre": nom, "precio": precio, "sprite": copiar(sid, 200)})
for lid, nom, desc, cond, premio in LOGROS:
    datos["logros"].append({"id": lid, "nombre": nom, "desc": desc, "stat": cond[0], "cantidad": cond[1], "premio": premio})
datos["suelo"] = copiar("ground-texture-floorboards", 512)
datos["icono_escaner"] = copiar("scannable-icon", 64)
datos["icono_torre"] = copiar("tower", 96)
json.dump(datos, open("data/torre.json", "w"), ensure_ascii=False, indent=1)
print("torre:", len(datos["recursos"]), "recursos,", len(datos["estaciones"]), "estaciones,", len(datos["edificios"]), "edificios,", len(datos["deco"]), "decoraciones,", len(datos["logros"]), "logros")
