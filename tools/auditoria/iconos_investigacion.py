# 0.5: exporta los iconos de las recetas de investigación (Sprite por PathID) -> assets/iconos/investigacion/<receta>.png
import UnityPy, os, json
from PIL import Image
AA="/home/claude/wag/cliente/recursos wizards and guns/wizardwithagun_Data/StreamingAssets/aa/StandaloneWindows64/"
RAIZ=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
UnityPy.config.FALLBACK_UNITY_VERSION="2020.3.48f1"
inv=json.load(open(os.path.join(RAIZ,"data/investigacion.json")))
quiero={}
for rid,r in inv["recetas"].items(): quiero.setdefault(r["icono"],[]).append(rid)
OUT=os.path.join(RAIZ,"assets/iconos/investigacion"); os.makedirs(OUT,exist_ok=True); n=0
for f in sorted(os.listdir(AA)):
    if not f.endswith(".bundle"): continue
    env=UnityPy.load(AA+f)
    for o in env.objects:
        if o.type.name=="Sprite" and str(o.path_id) in quiero:
            try: im=o.read().image.convert("RGBA")
            except Exception: continue
            im.thumbnail((80,80))
            for rid in quiero.pop(str(o.path_id)):
                im.save(f"{OUT}/{rid}.png"); n+=1
print(n,"iconos; sin icono:",sum(quiero.values(),[]))
