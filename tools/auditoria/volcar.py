# volcar.py <prefijo_bundle> <salida.json> : todas las MonoBehaviour (y GameObject) con typetree, por PathID
import UnityPy, os, sys, json
from UnityPy.helpers.TypeTreeGenerator import TypeTreeGenerator
C="/home/claude/wag/cliente/recursos wizards and guns/wizardwithagun_Data"
AA=C+"/StreamingAssets/aa/StandaloneWindows64/"
UnityPy.config.FALLBACK_UNITY_VERSION="2020.3.48f1"
g=TypeTreeGenerator("2020.3.48f1"); g.load_local_dll_folder(C+"/Managed")
f=[x for x in os.listdir(AA) if x.startswith(sys.argv[1])][0]
env=UnityPy.load(AA+f); env.typetree_generator=g
out={}; err=0
for o in env.objects:
    t=o.type.name
    if t not in ("MonoBehaviour","GameObject","Transform","SpriteRenderer","Sprite"): continue
    try:
        d=o.read_typetree()
    except Exception:
        err+=1; continue
    if t=="MonoBehaviour":
        try: d["_clase"]=o.read().m_Script.read().m_ClassName
        except Exception: d["_clase"]="?"
    d["_tipo"]=t
    out[str(o.path_id)]=d
json.dump(out,open(sys.argv[2],"w"),default=str)
print(f, len(out), "errores", err)
