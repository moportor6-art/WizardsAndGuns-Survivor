#!/usr/bin/env python3
"""0.1: copia al proyecto los recursos ya convertidos (sprites pre-renderizados, iconos, suelo y decorado)."""
import os, shutil, json
from PIL import Image
W = os.environ.get("WAG", "/home/claude/wag")
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = os.path.join(RAIZ, "assets")
def cp(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True); shutil.copy(src, dst)
# sprites (tools/spine/lote.sh)
# se copia encima (sin borrar) para conservar los .import y que los parches solo lleven lo que cambió
shutil.copytree(os.path.join(W, "sprites"), os.path.join(A, "sprites"), dirs_exist_ok=True)
# iconos de balas
for f in os.listdir(os.path.join(W, "iconos_items")):
    if f.startswith("item-bullet-"):
        im = Image.open(os.path.join(W, "iconos_items", f)).convert("RGBA")
        im.thumbnail((96, 96)); os.makedirs(os.path.join(A, "iconos/balas"), exist_ok=True)
        im.save(os.path.join(A, "iconos/balas", f[len("item-bullet-"):]))
# iconos de encantamientos (mejoras pasivas)
for k, m in json.load(open(os.path.join(RAIZ, "tools", "mejoras_01.json")))["pasivas"].items():
    im = Image.open(os.path.join(W, "iconos_items", m["icono"] + ".png")).convert("RGBA"); im.thumbnail((96, 96))
    os.makedirs(os.path.join(A, "iconos/pasivas"), exist_ok=True); im.save(os.path.join(A, "iconos/pasivas", k + ".png"))
# 0.3/0.4: iconos de todas las armas de las familias y de las pólvoras
fams = json.load(open(os.path.join(RAIZ, "data", "familias_armas.json")))
for f, v in fams.items():
    for i, aid in enumerate(v["niveles"]):
        src = os.path.join(W, "iconos_items", "item-gun-%s.png" % aid)
        if os.path.exists(src):
            im = Image.open(src).convert("RGBA"); im.thumbnail((128, 128))
            os.makedirs(os.path.join(A, "iconos/armas"), exist_ok=True); im.save(os.path.join(A, "iconos/armas", "%s.png" % aid))
for f in os.listdir(os.path.join(W, "iconos_items")):
    if f.startswith("item-powder-"):
        im = Image.open(os.path.join(W, "iconos_items", f)).convert("RGBA"); im.thumbnail((80, 80))
        os.makedirs(os.path.join(A, "iconos/polvoras"), exist_ok=True); im.save(os.path.join(A, "iconos/polvoras", f[len("item-powder-"):]))
# pistolas por nivel (el original comparte iconos entre variantes)
PIST = {1: "item-gun-pistol-0-charm", 2: "item-gun-pistol-2-offensive", 3: "item-gun-pistol-3a-fire", 4: "item-gun-pistol-4-oil", 5: "item-gun-pistol-5-offensive"}
for n, f in PIST.items():
    im = Image.open(os.path.join(W, "iconos_items", f + ".png")).convert("RGBA"); im.thumbnail((128, 128))
    os.makedirs(os.path.join(A, "iconos/armas"), exist_ok=True); im.save(os.path.join(A, "iconos/armas", "pistola-%d.png" % n))
# suelo del Imperium y decorado
for t in ("ground-texture-cobblestone-01", "ground-texture-godsmarble", "ground-texture-stonetile"):
    cp(os.path.join(W, "tiles", t + ".png"), os.path.join(A, "suelo", t.replace("ground-texture-", "") + ".png"))
for d in ("statue-broken", "godsmarble-pillar-01", "foliage-rubble-1", "foliage-rubble-2", "foliage-rubble-3", "foliage-rubble-4", "foliage-rubble-5", "statue-magus", "statue-solus", "statue-alchemi"):
    im = Image.open(os.path.join(W, "decor", d + ".png")).convert("RGBA"); im.thumbnail((256, 256))
    os.makedirs(os.path.join(A, "decor"), exist_ok=True); im.save(os.path.join(A, "decor", d + ".png"))
# icono de la app: cara del Gunmancer (primer cuadro de reposo)
m = json.load(open(os.path.join(A, "sprites/gunmancer/meta.json")))["anims"]["idle"]
im = Image.open(os.path.join(A, "sprites/gunmancer/idle.png")).crop((0, 0, m["w"], m["h"]))
bb = im.getbbox(); im = im.crop(bb)
lado = max(im.size); fondo = Image.new("RGBA", (lado + 40, lado + 40), (43, 32, 58, 255))
fondo.alpha_composite(im, ((lado + 40 - im.width) // 2, (lado + 40 - im.height) // 2))
fondo.resize((192, 192), Image.LANCZOS).save(os.path.join(RAIZ, "icon.png"))
print("ok")
