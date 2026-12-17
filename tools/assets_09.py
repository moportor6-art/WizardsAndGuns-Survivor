# 0.9: copia al proyecto los objetos del mundo pre-renderizados (tools/props/render_props.gd, 64 px/unidad -> 48, 256 colores con alfa),
# las texturas de suelo (512 px) y las formas de borde entintado (ground-shape-*, 2x2 variantes, 512 px). Solo lo que usa data/mapas.json.
import json, os, shutil
from PIL import Image
D = json.load(open("data/mapas.json"))
PNG = "/home/claude/wag/props09_png"; SUE = "/home/claude/wag/suelo09"
F = 48 / 64
def cuantiza(im):
    a = im.getchannel("A")
    q = im.convert("RGB").quantize(255, method=Image.Quantize.FASTOCTREE).convert("RGBA"); q.putalpha(a); return q
n = 0
shutil.rmtree("assets/mapa/props", ignore_errors=True)
for nombre, o in D["objetos"].items():
    os.makedirs(f"assets/mapa/props/{nombre}", exist_ok=True)
    for i in range(len(o["sprites"])):
        im = Image.open(f"{PNG}/{nombre}/{i}.png").convert("RGBA")
        im = im.resize((max(1, round(im.width * F)), max(1, round(im.height * F))), Image.LANCZOS)
        cuantiza(im).save(f"assets/mapa/props/{nombre}/{i}.png", optimize=False); n += 1
os.makedirs("assets/mapa/suelo", exist_ok=True)
for t in D["texturas"]:
    im = Image.open(f"{SUE}/{t}-T.png").convert("RGB").resize((512, 512), Image.LANCZOS); im.save(f"assets/mapa/suelo/{t}.png")
for t in D["formas"]:
    im = Image.open(f"{SUE}/{t}-T.png").convert("RGBA").resize((512, 512), Image.LANCZOS); im.save(f"assets/mapa/suelo/{t}.png")
print("props", n, "suelos", len(D["texturas"]), "formas", len(D["formas"]))
