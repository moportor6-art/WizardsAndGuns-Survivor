# 0.19: jefes originales II. Amplía data/jefes.json (de tools/jefes_18.py) con:
# - Talia la Visionaria, la Cazadora ciega (jefa final del mar Árido);
# - el Heraldo del caos (chaos-manowar): crece con el nivel de Caos cuando el Caos despierta, y se puede invocar
#   como jefe final cuando has vencido a los cuatro Jinetes (suelta el alma fracturada);
# - Caos, el Dios exiliado (cryptoboss y sus manos): el Caos verdadero, en el Oculus, con el alma fracturada;
# - los jefes de evento del Caos (event-rift): Lanudo, Consejo de liches, Reina rape y Mecaguardián.
# Sprites renderizados con /tmp/j19/todo.sh y /tmp/j19/grandes.sh (render_jefe.sh por animación) en /tmp/jefes19;
# los enormes (Heraldo, Dios y manos) a la escala a la que se ven, para que la capa no pase de 100 MB.
import json, os, shutil, sys
SRC = sys.argv[1] if len(sys.argv) > 1 else "/tmp/jefes19"
t = json.load(open("/home/claude/wag/volcado/i2.json"))["terms"]
es = lambda k, d="": (t.get(k) or [""] * 5)[4] or d
SPR = ["talia", "manowar", "manowar_1-baby", "manowar_2-child", "manowar_3-teen", "criptojefe", "manos_caos", "papa_colgajo", "liche", "grieta_evento"]
for n in SPR:
    if os.path.isdir(os.path.join(SRC, n)):
        shutil.rmtree("assets/sprites/" + n.replace("-", "_"), ignore_errors=True)
        shutil.copytree(os.path.join(SRC, n), "assets/sprites/" + n.replace("-", "_"), ignore=shutil.ignore_patterns("_*"))
def alias(spr, nuevo, de):   # animación que falta en el esqueleto: usa otra (mismo png)
    ruta = "assets/sprites/" + spr
    if not os.path.isdir(ruta): return
    m = json.load(open(ruta + "/meta.json"))
    if nuevo not in m["anims"] and de in m["anims"]:
        shutil.copy(ruta + "/" + de + ".png", ruta + "/" + nuevo + ".png"); m["anims"][nuevo] = dict(m["anims"][de]); json.dump(m, open(ruta + "/meta.json", "w"), indent=1)
alias("manos_caos", "idle", "idle_i"); alias("criptojefe", "mover", "idle"); alias("grieta_evento", "mover", "idle")
for s_ in ["manowar_1_baby", "manowar_2_child", "manowar_3_teen"]:
    alias(s_, "fase", "aviso")
from PIL import Image
def icono(src, dst, tam=96):
    im = Image.open(src).convert("RGBA"); im = im.crop(im.getbbox()); im.thumbnail((tam, tam)); im.save(dst)
icono("/home/claude/wag/ui16/ui-bounty-talia.png", "assets/recompensas/ui-bounty-talia.png")
os.makedirs("assets/caos", exist_ok=True)
icono("/tmp/alma/ui-resource-shatteredsoul.png", "assets/caos/alma.png")
icono("/tmp/alma/oculus-portal.png", "assets/caos/oculus.png", 160)

d = json.load(open("data/jefes.json"))
J = d["jefes"]
J["talia"] = {"region": "barrenSea", "nombre": es("Name/NPC/Talia Stareyes", "Talia la Visionaria") + ", " + es("Name/NPC/boss-huntress", "la Cazadora ciega").lower(),
    "sprite": "talia", "vida": 5000, "radio": 46, "escala": 1.0, "velocidad": 120, "dano_ataque": 115, "elemento": "", "prueba": "talia", "arma": "tommygun",
    "intro": [es("Dialogue/Talia-0-1", "Tú."), es("Dialogue/Talia-0-7", "Por fin vas a ser un desafío."), es("Dialogue/Talia-0-8", "¿Empezamos?")],
    "fases": [
        {"hasta": 0.66, "cada": 2.3, "ataques": ["tajo", "francotiro", "granadas", "teleporte"]},
        {"hasta": 0.33, "cada": 1.9, "ataques": ["teleporte", "tajo", "francotiro", "granadas", "salto"]},
        {"hasta": 0.0, "cada": 1.5, "ataques": ["teleporte", "francotiro", "tajo", "salto", "invocar", "granadas", "francotiro"]}],
    "params": {"tajo": {"anim": "atacar", "aviso": "aviso", "area": 160, "t": 0.55}, "francotiro": {"anim": "apuntar", "t": 0.9, "vel": 950, "largo": 900},
        "granadas": {"anim": "granada", "n": 3, "radio": 70}, "teleporte": {"anim": "tele_llega", "aviso": "tele_ir", "t": 0.45, "dist": 190},
        "salto": {"anim": "golpe", "aviso": "salto", "area": 160, "t": 0.8}, "invocar": {"anim": "fase", "tipo": "cazamagos", "n": 2}}}
# El Heraldo del caos (Man-o-War): el del Caos despierto y el invocado
MANOWAR = {"fases": [
        {"hasta": 0.66, "cada": 2.4, "ataques": ["zarpazo", "huevos", "embestida"]},
        {"hasta": 0.33, "cada": 2.0, "ataques": ["zarpazo", "rayo", "vomito", "huevos", "embestida"]},
        {"hasta": 0.0, "cada": 1.6, "ataques": ["rayo", "zarpazo", "vomito", "rayo", "embestida", "huevos"]}],
    "params": {"zarpazo": {"como": "tajo", "anim": "atacar", "aviso": "aviso", "area": 190, "t": 0.6},
        "rayo": {"como": "rayo", "anim": "laser", "aviso": "laser_aviso", "t": 0.85, "largo": 850, "ancho": 34, "n": 1},
        "vomito": {"como": "granadas", "anim": "vomito", "n": 5, "radio": 70},
        "huevos": {"como": "invocar", "anim": "huevos", "tipo": "acaro", "n": 4},
        "embestida": {"anim": "embestir", "aviso": "aviso", "vel": 4.2, "t": 0.7}}}
J["manowar"] = dict(MANOWAR, region="", nombre=es("Name/Achievement/DefeatManowar", "El Heraldo del caos"), sprite="manowar", vida=1700, radio=52, escala=1.0,
    velocidad=120, dano_ataque=200, elemento="caos", prueba="", arma="",
    sprite_nivel=["manowar_1_baby", "manowar_1_baby", "manowar_2_child", "manowar_3_teen", "manowar", "manowar"],
    escala_nivel=[1.0, 1.0, 1.0, 1.0, 1.0, 1.0])   # se renderizan ya a su tamaño (grandes.sh)
J["heraldo"] = dict(MANOWAR, region="", nombre=es("Name/Achievement/DefeatManowar", "El Heraldo del caos"), sprite="manowar", vida=6500, radio=56, escala=1.0,
    velocidad=125, dano_ataque=180, elemento="caos", prueba="", arma="", modo="heraldo",
    intro=["Hilda|" + es("Dialogue/dialogue-hilda-6-0-killed-bosses", "El jefe del caos te espera."), "Hilda|" + es("Dialogue/Hilda-5-4", "")])
J["dios"] = {"region": "", "modo": "oculus", "nombre": es("Name/NPC/ChaosGod", "Caos, el Dios exiliado"), "sprite": "criptojefe", "vida": 9500, "radio": 70, "escala": 1.0,
    "velocidad": 55, "dano_ataque": 150, "elemento": "caos", "prueba": "", "arma": "", "manos": True,
    "intro": [es("Dialogue/ChaosBossIntro1", "Libérame, cañomante..."), es("Dialogue/ChaosBossIntro2", "Y te mostraré los secretos del universo.")],
    "fases": [
        {"hasta": 0.75, "cada": 2.6, "ataques": ["escupir", "elementos", "manos"]},
        {"hasta": 0.5, "cada": 2.2, "ataques": ["elementos", "rayo", "escupir", "manos"]},
        {"hasta": 0.25, "cada": 1.9, "ataques": ["rayo", "elementos", "escupir", "manos", "rayo"]},
        {"hasta": 0.0, "cada": 1.5, "ataques": ["escupir", "rayo", "elementos", "rayo", "manos", "invocar"]}],
    "params": {"escupir": {"como": "giro", "anim": "escupir", "n": 24, "vel": 220, "vueltas": 3},
        "elementos": {"como": "elementos", "n": 7, "radio": 85, "dur": 5.0, "anims": {"fuego": "fuego", "frio": "hielo", "rayo": "rayo", "veneno": "veneno"}},
        "rayo": {"como": "rayo", "anim": "laser", "aviso": "laser_aviso", "t": 1.0, "largo": 1150, "ancho": 46, "n": 3, "barrido": 0.35},
        "manos": {"como": "manos", "anim": "manos"},
        "invocar": {"anim": "fase", "tipo": "ojo_caos", "n": 3}}}
# jefes de evento del Caos
J["lanudo"] = {"region": "", "evento": True, "nombre": es("Name/NPC/AdultDangle", "Lanudo"), "sprite": "papa_colgajo", "vida": 2600, "radio": 50, "escala": 0.9,
    "velocidad": 110, "dano_ataque": 120, "elemento": "", "prueba": "", "arma": "",
    "fases": [{"hasta": 0.5, "cada": 2.6, "ataques": ["embestida", "tajo"]}, {"hasta": 0.0, "cada": 2.0, "ataques": ["embestida", "tajo", "embestida"]}],
    "params": {"embestida": {"anim": "mover", "aviso": "aviso", "vel": 4.0, "t": 0.8}, "tajo": {"anim": "atacar", "aviso": "aviso", "area": 170, "t": 0.6}}}
J["liche"] = {"region": "", "evento": True, "nombre": es("Name/NPC/Lich", "Liche"), "sprite": "liche", "vida": 1100, "radio": 30, "escala": 1.1,
    "velocidad": 80, "dano_ataque": 100, "elemento": "frio", "prueba": "", "arma": "",
    "fases": [{"hasta": 0.0, "cada": 2.6, "ataques": ["rayo", "hielo", "rayo"]}],
    "params": {"rayo": {"como": "rayo", "anim": "atacar", "aviso": "aviso", "t": 0.8, "largo": 650, "ancho": 24, "n": 1},
        "hielo": {"anim": "golpe", "n": 3, "radio": 65, "dur": 4.0}}}
J["reina_evento"] = {"region": "", "evento": True, "nombre": es("Name/NPC/AnglerQueen", "Reina rape"), "sprite": "reina_rape", "vida": 3200, "radio": 60, "escala": 1.0,
    "velocidad": 85, "dano_ataque": 110, "elemento": "rayo", "prueba": "", "arma": "",
    "fases": [{"hasta": 0.5, "cada": 2.6, "ataques": ["lluvia", "crias"]}, {"hasta": 0.0, "cada": 2.0, "ataques": ["lluvia", "rayo", "crias"]}],
    "params": {"lluvia": {"como": "granadas", "anim": "atacar", "n": 6, "radio": 60}, "crias": {"como": "invocar", "anim": "atacar", "tipo": "rape_joven", "n": 3},
        "rayo": {"como": "rayo", "anim": "atacar", "t": 0.8, "largo": 700, "ancho": 26, "n": 2, "barrido": 0.3}}}
J["mecaguardian_evento"] = {"region": "", "evento": True, "nombre": es("Name/NPC/Mechlander", "Mecaguardián"), "sprite": "mechlander", "vida": 3000, "radio": 34, "escala": 1.0,
    "velocidad": 80, "dano_ataque": 120, "elemento": "", "prueba": "", "arma": "",
    "fases": [{"hasta": 0.5, "cada": 2.4, "ataques": ["canon", "tajo"]}, {"hasta": 0.0, "cada": 1.9, "ataques": ["canon", "tajo", "canon"]}],
    "params": {"canon": {"como": "francotiro", "anim": "atacar", "t": 0.7, "vel": 700, "largo": 800}, "tajo": {"anim": "atacar", "area": 140, "t": 0.5}}}
d["eventos"] = {"cada": 300, "desde_seg": 420, "dist": 380, "eclosiona": 12.0, "cerca": 220,
    "jefes": [["lanudo"], ["liche", "liche", "liche"], ["reina_evento"], ["mecaguardian_evento"]],
    "nombres": {"liche": es("Name/NPC/CouncilOfLiches", "Consejo de liches")}, "tintes_liche": ["ffffff", "a8d8ff", "ffb0e0"],
    "aviso": "¡Una grieta de evento del Caos! Algo está a punto de salir", "gana": 90, "nombre_grieta": "Grieta de evento"}
d["manos"] = {"vida": 1500, "radio": 40, "sep": 200, "alto": -30, "cada": 3.2, "golpe_area": 130, "rayo_largo": 900, "rayo_ancho": 30}
d["jinetes"] = ["isa", "orion", "kolanna", "talia"]
d["modos"] = {
    "normal": {"nombre": "Partida normal", "desc": "El jefe final de la región."},
    "heraldo": {"nombre": "Invocar al Heraldo del caos", "desc": es("Dialogue/Hilda-5-3", "El avatar del caos anda suelto por el mundo. Tendrás que encontrar una forma de invocarlo."),
        "pide": "Vence a los cuatro Jinetes: Isa, Orión, Kolanna y Talia.", "icono": "res://assets/caos/alma.png"},
    "oculus": {"nombre": es("Name/Quest/BQ6-defeat-true-chaos", "Hacia el Oculus") + ": " + es("Name/NPC/ChaosGod", "Caos, el Dios exiliado"),
        "desc": es("Description/Quest/BQ6-subtitle", "Has recuperado un alma fracturada por derrotar al Caos."),
        "pide": "Consigue el alma fracturada venciendo al Heraldo del caos invocado.", "icono": "res://assets/caos/oculus.png",
        "caos_nivel": 3, "caos_inicio": 600}}
d["alma"] = {"nombre": "Alma fracturada", "icono": "res://assets/caos/alma.png", "texto": es("Dialogue/Hilda-7-0-b-no-soul", "")}
d["fin_dios"] = es("Description/Quest/BQ6-finished", "Has derrotado al Dios exiliado. El Caos vuelve a estar aprisionado.")
d["pruebas"]["talia"] = {"nombre": es("Name/Item/BountyTalia", "Prueba de caza de Talia"), "icono": "res://assets/recompensas/ui-bounty-talia.png"}
d["_nota"] = "0.18 + 0.19: jefes originales (tools/jefes_18.py y tools/jefes_19.py)"
d["enemigos"] = {
    "mano_caos": {"nombre": "Mano del Caos", "sprite": "manos_caos", "ia": "mano_caos", "velocidad": 0, "vida": 1500, "radio": 40, "escala": 1.0, "exp": 6, "oro": 4,
        "dano_ataque": 140, "elemento": "caos"},
    "grieta_evento": {"nombre": "Grieta de evento", "sprite": "grieta_evento", "ia": "cuerpo", "velocidad": 0, "vida": 99999, "radio": 44, "escala": 0.8, "exp": 0, "oro": 0,
        "dano_ataque": 0, "grieta_evento": True, "inmune": True}}
json.dump(d, open("data/jefes.json", "w"), ensure_ascii=False, indent=1)
print("jefes:", list(J))
