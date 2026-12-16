# Exporta Sprites por patrón de nombre de todos los bundles: sprites_ext.py <salida> <regex>
import UnityPy, os, re, sys
AA="/home/claude/wag/cliente/recursos wizards and guns/wizardwithagun_Data/StreamingAssets/aa/StandaloneWindows64/"
UnityPy.config.FALLBACK_UNITY_VERSION="2020.3.48f1"
out=sys.argv[1]; rx=re.compile(sys.argv[2]); os.makedirs(out,exist_ok=True); n=0
for f in sorted(os.listdir(AA)):
    if not f.endswith(".bundle"): continue
    env=UnityPy.load(AA+f)
    for o in env.objects:
        if o.type.name=="Sprite":
            nm=o.peek_name()
            if nm and rx.search(nm) and not os.path.exists(f"{out}/{nm}.png"):
                try: o.read().image.save(f"{out}/{nm}.png"); n+=1
                except Exception as e: pass
print(n)
