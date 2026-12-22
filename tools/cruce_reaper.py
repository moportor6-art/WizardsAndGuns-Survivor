# Copia la Reaper de MagicCraft (assets/personajes/8) a Wizards and Guns (assets/sprites/reaper), a la escala del Gunmancer.
import json, os, sys
from PIL import Image
MC = "/home/claude/moportor6-art/magiccraft-survivors/assets/personajes/8"
OUT = "/home/claude/wizardsandguns-survivor/assets/sprites/reaper"
ESC = 0.58
os.makedirs(OUT, exist_ok=True)
m = json.load(open(MC + "/meta.json"))
NOM = {"GroundIdleDown": "idle", "GroundIdleUp": "idle_atras", "GroundWalkDown": "mover", "GroundWalkUp": "mover_atras", "Dead": "morir"}
meta = {"fps": 12, "anims": {}, "_nota": "Crossover: la Reaper de MagicCraft Survivors (personaje 8), reescalada a la talla del Gunmancer"}
for k, n in NOM.items():
    a = m["anims"][k]
    im = Image.open("%s/%s.png" % (MC, k)).convert("RGBA")
    cols, fr = a["cols"], a["frames"]
    w, h = a["w"], a["h"]
    nw, nh = round(w * ESC), round(h * ESC)
    filas = (fr + cols - 1) // cols
    hoja = Image.new("RGBA", (nw * cols, nh * filas))
    for i in range(fr):
        c = im.crop(((i % cols) * w, (i // cols) * h, (i % cols + 1) * w, (i // cols + 1) * h)).resize((nw, nh), Image.LANCZOS)
        hoja.paste(c, ((i % cols) * nw, (i // cols) * nh))
    hoja.save("%s/%s.png" % (OUT, n))
    meta["anims"][n] = {"fps": 12, "frames": fr, "cols": cols, "w": nw, "h": nh,
                        "pivot": [a["pivot"][0] * ESC, a["pivot"][1] * ESC], "loop": n != "morir"}
json.dump(meta, open(OUT + "/meta.json", "w"), ensure_ascii=False, indent=1)
# iconos: la Guadaña de muerte (varita 81, icono 8) para los 5 niveles del arma, la Segadora (reliquia 934) y el retrato
IC = "/home/claude/wizardsandguns-survivor/assets/iconos"
os.makedirs(IC + "/cruce", exist_ok=True)
v = Image.open("/home/claude/moportor6-art/magiccraft-survivors/assets/iconos/varitas/8.png").convert("RGBA")
for i in range(1, 6):
    v.save("%s/armas/guadana-muerte-%d.png" % (IC, i))
Image.open("/home/claude/moportor6-art/magiccraft-survivors/assets/iconos/reliquias/934.png").convert("RGBA").save(IC + "/cruce/segadora.png")
a = m["anims"]["GroundIdleDown"]
Image.open(MC + "/GroundIdleDown.png").convert("RGBA").crop((0, 0, a["w"], a["h"])).resize((round(a["w"] * 0.5), round(a["h"] * 0.5)), Image.LANCZOS).save(IC + "/cruce/reaper.png")
print("ok", {k: (v["w"], v["h"]) for k, v in meta["anims"].items()})
