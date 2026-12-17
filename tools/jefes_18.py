# 0.18: jefes originales I. Copia los esqueletos renderizados (Mechantress, Orión y Kolanna; render.mjs por animación,
# ver /tmp/j18/render_jefe.sh en el ROADMAP) a assets/sprites/ y escribe data/jefes.json:
# los tres jefes finales con sus fases y ataques, su sala y su prueba de caza, y los minijefes del original.
import json, os, shutil, sys
SRC = sys.argv[1] if len(sys.argv) > 1 else "/tmp/jefes18"
t = json.load(open("/home/claude/wag/volcado/i2.json"))["terms"]
es = lambda k, d="": (t.get(k) or [""] * 5)[4] or d
for n in ["mechantress", "orion", "kolanna"]:
    if os.path.isdir(os.path.join(SRC, n)):
        shutil.rmtree("assets/sprites/" + n, ignore_errors=True)
        shutil.copytree(os.path.join(SRC, n), "assets/sprites/" + n)
os.makedirs("assets/recompensas", exist_ok=True)
from PIL import Image
for n in ["ui-bounty-isa", "ui-bounty-orion", "ui-bounty-kolanna"]:
    im = Image.open("/home/claude/wag/ui16/%s.png" % n).convert("RGBA"); im = im.crop(im.getbbox()); im.thumbnail((96, 96)); im.save("assets/recompensas/%s.png" % n)

# ataques: tipo, animación, parámetros
JEFES = {
    "isa": {"region": "imperium", "nombre": es("Name/NPC/IsaGladwell", "Isa Gladwell") + ", " + es("Name/NPC/Mechantress", "la Mecantadora").lower().replace("la ", "la "),
        "sprite": "mechantress", "vida": 4500, "radio": 52, "escala": 1.0, "velocidad": 100, "dano_ataque": 110, "elemento": "",
        "prueba": "isa", "arma": "wallace", "voz": "mechantress",
        "fases": [
            {"hasta": 0.66, "cada": 2.4, "ataques": ["escopeta", "escopeta", "embestida", "invocar"]},
            {"hasta": 0.33, "cada": 2.0, "ataques": ["escopeta", "embestida", "escopeta", "torretas", "invocar"]},
            {"hasta": 0.0, "cada": 1.6, "ataques": ["escopeta", "embestida", "embestida", "torretas", "invocar", "giro"]}],
        "params": {"escopeta": {"anim": "disparar", "n": 7, "abanico": 0.13, "rafagas": 2, "vel": 340}, "embestida": {"anim": "embestir", "aviso": "aviso", "vel": 4.0, "t": 0.7},
            "invocar": {"anim": "invocar", "tipo": "mecana", "n": 3}, "torretas": {"anim": "invocar", "tipo": "torreta", "n": 2}, "giro": {"anim": "disparar", "n": 18, "vel": 240}}},
    "orion": {"region": "fell", "nombre": es("Name/NPC/Orion", "Orión") + ", el Mago Desquiciado", "sprite": "orion", "vida": 4500, "radio": 50, "escala": 1.0, "velocidad": 105,
        "dano_ataque": 105, "elemento": "veneno", "prueba": "orion", "arma": "minigun", "voz": "orion",
        "fases": [
            {"hasta": 0.66, "cada": 2.4, "ataques": ["granadas", "ametralla", "embestida"]},
            {"hasta": 0.33, "cada": 2.0, "ataques": ["granadas", "tentaculos", "ametralla", "embestida", "invocar"]},
            {"hasta": 0.0, "cada": 1.5, "ataques": ["giro", "tentaculos", "ametralla", "embestida", "tentaculos", "invocar"]}],
        "params": {"granadas": {"anim": "granada", "n": 4, "radio": 75}, "ametralla": {"anim": "ametralla", "n": 14, "cada": 0.08, "vel": 360, "dispersion": 0.12},
            "tentaculos": {"como": "erupcion", "anim": "tentaculos", "aviso": "tent_aviso", "n": 5, "radio": 75, "t": 0.9},
            "giro": {"anim": "giro", "n": 22, "vel": 250, "vueltas": 2}, "embestida": {"anim": "embestir", "aviso": "aviso", "vel": 4.6, "t": 0.6},
            "invocar": {"anim": "atacar", "tipo": "rrana", "n": 3}}},
    "kolanna": {"region": "wastes", "nombre": es("Name/NPC/Kolanna", "Kolanna") + ", la Heredera que Abdicó", "sprite": "kolanna", "vida": 4800, "radio": 50, "escala": 1.0,
        "velocidad": 110, "dano_ataque": 120, "elemento": "frio", "prueba": "kolanna", "arma": "redcrown", "voz": "kolanna",
        "fases": [
            {"hasta": 0.66, "cada": 2.4, "ataques": ["disparo", "mortero", "salto"]},
            {"hasta": 0.33, "cada": 2.0, "ataques": ["mortero", "hielo", "salto", "disparo", "invocar"]},
            {"hasta": 0.0, "cada": 1.5, "ataques": ["hielo", "mortero", "salto", "salto", "disparo", "invocar"]}],
        "params": {"disparo": {"anim": "atacar", "n": 3, "abanico": 0.18, "rafagas": 3, "vel": 380}, "mortero": {"anim": "mortero", "n": 5, "radio": 80},
            "hielo": {"anim": "hielo", "n": 6, "radio": 70, "dur": 5.0}, "salto": {"anim": "golpe", "aviso": "salto", "area": 170, "t": 0.8},
            "invocar": {"anim": "fase", "tipo": "vulf", "n": 4}}},
}
MINIJEFES = {  # cada región: dos minijefes del original (minutos 5 y 17), élites con nombre, barra y su prueba de caza
    "imperium": [{"base": "cazamagos", "nombre": es("Name/NPC/MageHunter", "Cazamagos")}, {"base": "constructora", "nombre": "Constructo oscuro"}],
    "fell": [{"base": "rrana", "nombre": es("Name/NPC/Phrogg", "Rrrana")}, {"base": "mama_phibb", "nombre": es("Name/NPC/Phibb", "Phibb") + " el grande"}],
    "wastes": [{"base": "colmillolargo_viejo", "nombre": es("Name/NPC/Snarl", "Colmillolargo")}, {"base": "pistolero_cobalto_shotgun", "nombre": "Gunslinger del Cobalto"}],
    "barrenSea": [{"base": "patibulo", "nombre": "Gallows, " + "crustáceo del patíbulo"}, {"base": "pistolero_acero_rifle", "nombre": "Gunslinger del Acero"}],
}
d = {"_nota": "0.18: jefes originales I (tools/jefes_18.py)", "jefes": JEFES, "minijefes": MINIJEFES, "minutos_minijefe": [7, 17], "minijefe_vida": 6.0,
     "sala": {"radio": 640, "color": "ff6a3c"}, "transicion": 1.6,
     "pruebas": {"isa": {"nombre": es("Name/Item/BountyIsa", "Prueba de caza de Isa"), "icono": "res://assets/recompensas/ui-bounty-isa.png"},
                 "orion": {"nombre": es("Name/Item/BountyOrion", "Prueba de caza de Orión"), "icono": "res://assets/recompensas/ui-bounty-orion.png"},
                 "kolanna": {"nombre": es("Name/Item/BountyKolanna", "Prueba de caza de Kolanna"), "icono": "res://assets/recompensas/ui-bounty-kolanna.png"}}}
json.dump(d, open("data/jefes.json", "w"), ensure_ascii=False, indent=1)
print("jefes:", list(JEFES), "minijefes:", sum(len(v) for v in MINIJEFES.values()))
