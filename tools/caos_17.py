# 0.17: el Caos. Copia los sprites (grieta de emboscada, «El Caos ha despertado», marcos del reloj del Caos)
# y escribe data/caos.json con su configuración, los textos del original (i2) y los enemigos nuevos.
# Sprites: render.mjs de ambush-rift y chaos-has-awoken a /tmp/caos17 y ext_nombres.py a /home/claude/wag/ui16.
import json, os, shutil, sys
from PIL import Image
SRC = sys.argv[1] if len(sys.argv) > 1 else "/tmp/caos17"
UI = "/home/claude/wag/ui16"
t = json.load(open("/home/claude/wag/volcado/i2.json"))["terms"]
es = lambda k, d="": (t.get(k) or [""] * 5)[4] or d
if os.path.isdir(os.path.join(SRC, "grieta_emboscada")):
    shutil.rmtree("assets/sprites/grieta_emboscada", ignore_errors=True)
    shutil.copytree(os.path.join(SRC, "grieta_emboscada"), "assets/sprites/grieta_emboscada")
    os.makedirs("assets/caos", exist_ok=True)
    shutil.copytree(os.path.join(SRC, "caos_despierta"), "assets/caos/despierta", dirs_exist_ok=True)
    for n in ["hud-chaosclock-normal-frame", "hud-chaosclock-countdown-frame", "hourglass"]:
        im = Image.open(os.path.join(UI, n + ".png")).convert("RGBA")
        im = im.crop(im.getbbox())
        im.save("assets/caos/%s.png" % n)
d = {
    "_nota": "0.17: el Caos (tools/caos_17.py). Tiempos en segundos.",
    "inicio": 900, "acelera_por_nivel": 0.1, "nivel_max": 5, "nivel_vida": 0.08, "nivel_dano": 0.08, "nivel_premio": 0.1,
    "gana": {"falla": 120, "grieta": 45, "recompensa": 60, "fragmento": 30, "jefe": 240, "heraldo": 360},
    "sifon_seg_por_unidad": 4.5, "sifon_max": 900,
    "mensajes": [[420, es("UI/Modal/ChaosMessage1", "El caos está creciendo...")], [180, es("UI/Modal/ChaosMessage2", "El caos se fortalece...")],
        [60, es("UI/Modal/ChaosMessage3", "El fin está cerca...")], [20, es("UI/Modal/ChaosMessage4", "¡El mundo está llegando a su fin!")]],
    "ayuda": [es("UI/Modal/Chaos1"), es("UI/Modal/Chaos2"), es("UI/Modal/Chaos3"), es("UI/Modal/Chaos4")],
    "despierta": "¡El Caos ha despertado!", "retrocede": es("Description/Quest/FinalChaosFinished", "¡Por fin has hecho retroceder al caos! Por ahora..."),
    "fin_mundo": "El Caos ha devorado el mundo. Vuelves a la Torre.",
    "liberado": {"vida": 1.3, "dano": 1.3, "cada": 6.0, "invoca": ["acaro", "ojo_caos"], "plazo": 120},
    "grietas": {"cada": 150, "desde_seg": 240, "por_pico": 2, "dist": 330, "aviso": es("UI/Prompt/ChaosNearbyPrompt", "¡Ha aparecido una grieta del caos cerca!")},
    "nombres": {"grieta": es("Name/Building/AmbushRift", "Grieta de emboscada"), "falla": es("Name/Building/ChallengeRift", "Grieta latente"),
        "desc_grieta": es("Description/Building/AmbushRift"), "desc_falla": es("Description/Building/ChallengeRift")},
    "baba": {"cada": 0.9, "radio": 46, "dur": 4.0, "dano": 0.3},
    "enemigos": {
        "grieta_emboscada": {"nombre": es("Name/Building/AmbushRift", "Grieta de emboscada"), "sprite": "grieta_emboscada", "ia": "invocador", "base_ia": "cuerpo",
            "velocidad": 0, "vida": 900, "radio": 40, "escala": 0.75, "exp": 4, "oro": 2, "cada": 4.0, "invoca": "acaro", "invoca_n": 2, "dano_ataque": 0, "elemento": "caos", "grieta": True},
        "heraldo_caos": {"nombre": "Heraldo del caos", "sprite": "emisario", "ia": "golpe", "velocidad": 120, "vida": 1700, "radio": 52, "escala": 1.35, "exp": 30, "oro": 30,
            "area": 170, "cada": 2.5, "dano_ataque": 260, "elemento": "caos", "minuto": 0, "tinte": "ff4fa0", "heraldo": True},
    },
    "hud": {"marco": "res://assets/caos/hud-chaosclock-normal-frame.png", "marco_cuenta": "res://assets/caos/hud-chaosclock-countdown-frame.png", "reloj": "res://assets/caos/hourglass.png"},
}
json.dump(d, open("data/caos.json", "w"), ensure_ascii=False, indent=1)
# las pociones del Caos (sifones) ya funcionan
o = json.load(open("data/objetos.json"))
for k in ["reduce-chaos-weak", "reduce-chaos-med"]:   # el «enorme» no existe en el original: sigue fuera
    o["pociones"][k].pop("llega", None)
o["pociones"]["reduce-chaos-strong"]["llega"] = "nunca (no está en el original)"
json.dump(o, open("data/objetos.json", "w"), ensure_ascii=False, indent=1)
print("caos:", len(d["enemigos"]), "enemigos nuevos, sifones activados")
