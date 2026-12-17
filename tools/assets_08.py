#!/usr/bin/env python3
"""0.8: copia al proyecto los enemigos pre-renderizados (tools/spine/lote_08.sh -> /home/claude/wag/sprites08),
cuantizados a 256 colores con alfa (se ven igual y pesan ~4-5 veces menos), y los suelos originales de cada región."""
import os, shutil, json
from PIL import Image
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = "/home/claude/wag/sprites08"
DST = os.path.join(RAIZ, "assets/sprites")
n = 0
for d in sorted(os.listdir(SRC)):
    if not os.path.exists(os.path.join(SRC, d, "meta.json")):
        continue
    os.makedirs(os.path.join(DST, d), exist_ok=True)
    shutil.copy(os.path.join(SRC, d, "meta.json"), os.path.join(DST, d, "meta.json"))
    for f in os.listdir(os.path.join(SRC, d)):
        if f.endswith(".png"):
            im = Image.open(os.path.join(SRC, d, f)).convert("RGBA")
            im.quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).save(os.path.join(DST, d, f))
    n += 1
print("sprites:", n)
# suelos de las regiones (texturas originales del cliente, exportadas con tools/auditoria/tex_nombre.py a /home/claude/wag/texturas)
for nombre in ("ground-texture-grass-T", "ground-texture-sand-01-T", "ground-texture-snow-01-T"):
    corto = nombre.replace("ground-texture-", "").replace("-T", "")
    Image.open("/home/claude/wag/texturas/%s.png" % nombre).convert("RGB").save(os.path.join(RAIZ, "assets/suelo/%s.png" % corto))
print("suelos: grass, sand-01, snow-01")
