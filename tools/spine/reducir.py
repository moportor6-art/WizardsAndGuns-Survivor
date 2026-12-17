# Reduce a la mitad las hojas renderizadas a 2x sin antialias (supermuestreo) y ajusta meta.json
import json, os, sys
from PIL import Image
raiz = sys.argv[1]
for d in sorted(os.listdir(raiz)):
    m = json.load(open(os.path.join(raiz, d, "meta.json")))
    for k, a in m["anims"].items():
        f = os.path.join(raiz, d, k + ".png"); im = Image.open(f)
        im = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
        # columnas: que la hoja no pase de 4096 de ancho
        w, h = a["w"] // 2, a["h"] // 2
        cols = max(1, min(a["frames"], 8, 4096 // w))
        if cols != a["cols"]:
            nuevo = Image.new("RGBA", (w * cols, h * ((a["frames"] + cols - 1) // cols)))
            for i in range(a["frames"]):
                c = im.crop(((i % a["cols"]) * w, (i // a["cols"]) * h, (i % a["cols"] + 1) * w, (i // a["cols"] + 1) * h))
                nuevo.paste(c, ((i % cols) * w, (i // cols) * h))
            im = nuevo
        im.save(f)
        a.update(w=w, h=h, cols=cols, pivot=[a["pivot"][0] / 2, a["pivot"][1] / 2])
    json.dump(m, open(os.path.join(raiz, d, "meta.json"), "w"), indent=1)
    print(d, {k: (a["frames"], a["w"], a["h"]) for k, a in m["anims"].items()})
import subprocess, sys; subprocess.run([sys.executable, os.path.join(os.path.dirname(__file__), "recortar_vacios.py"), raiz])
