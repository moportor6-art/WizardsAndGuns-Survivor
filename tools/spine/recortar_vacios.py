# 0.10.2: quita los fotogramas vacíos del final de las animaciones (salvo "morir", que puede desvanecerse).
# Algunas animaciones de Spine duran menos que la hoja renderizada y dejaban al enemigo invisible a ratos
# (devorador al andar, ácaro quieto, Phibb huyendo, Testigo en su ataque especial). Uso: recortar_vacios.py assets/sprites
import json, os, sys
import numpy as np
from PIL import Image
raiz = sys.argv[1]
for d in sorted(os.listdir(raiz)):
    mp = os.path.join(raiz, d, "meta.json")
    if not os.path.exists(mp):
        continue
    m = json.load(open(mp)); cambio = False
    for k, a in m["anims"].items():
        if k == "morir":
            continue
        al = np.array(Image.open(os.path.join(raiz, d, k + ".png")).convert("RGBA"))[..., 3]
        n = a["frames"]
        while n > 1:
            i = n - 1; x = (i % a["cols"]) * a["w"]; y = (i // a["cols"]) * a["h"]
            if int((al[y:y + a["h"], x:x + a["w"]] > 30).sum()) > 40:
                break
            n -= 1
        if n != a["frames"]:
            print(d, k, a["frames"], "->", n); a["frames"] = n; cambio = True
    if cambio:
        json.dump(m, open(mp, "w"), indent=1)
