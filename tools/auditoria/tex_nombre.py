# Exporta Sprites/Texture2D del cliente por nombre: tex_nombre.py <salida> <nombre1> <nombre2> ... (0.8: suelos de las regiones y retratos)
import UnityPy, os, sys
C="/home/claude/wag/cliente/recursos wizards and guns/wizardwithagun_Data"
AA=C+"/StreamingAssets/aa/StandaloneWindows64/"
UnityPy.config.FALLBACK_UNITY_VERSION="2020.3.48f1"
quiero=set(sys.argv[2:]); out=sys.argv[1]; os.makedirs(out,exist_ok=True)
for f in sorted(os.listdir(AA)):
    if not f.endswith(".bundle"): continue
    env=UnityPy.load(AA+f)
    for o in env.objects:
        if o.type.name in ("Sprite","Texture2D"):
            try: n=o.peek_name()
            except Exception: continue
            if n in quiero:
                try: im=o.read().image; im.save(f"{out}/{n}-{o.type.name[0]}.png"); print(f[:20],n,o.type.name,im.size)
                except Exception as e: pass
