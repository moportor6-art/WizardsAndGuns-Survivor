import UnityPy, os, json
from UnityPy.helpers.TypeTreeGenerator import TypeTreeGenerator
C="/home/claude/wag/cliente/recursos wizards and guns/wizardwithagun_Data"
AA=C+"/StreamingAssets/aa/StandaloneWindows64/"
UnityPy.config.FALLBACK_UNITY_VERSION="2020.3.48f1"
g=TypeTreeGenerator("2020.3.48f1"); g.load_local_dll_folder(C+"/Managed")
S=json.load(open("/home/claude/wag/volcado/scripts.json"))
fs=[AA+f for f in os.listdir(AA) if f.endswith(".bundle")]+[C+"/resources.assets"]+[C+"/"+f for f in os.listdir(C) if f.startswith("sharedassets")]
out={}
for f in fs:
    env=UnityPy.load(f); env.typetree_generator=g
    for o in env.objects:
        if o.type.name!="MonoBehaviour": continue
        try: mb=o.read(check_read=False); c=S.get(str(mb.m_Script.path_id))
        except Exception: continue
        if c in ("NumberTable","NumberTableGameData"):
            try: d=o.read_typetree(); out[os.path.basename(f)[:25]+":"+d.get("m_Name","")+":"+c]=d
            except Exception as e: print("err",c,e)
json.dump(out,open("/home/claude/wag/volcado/tablas.json","w"),default=str); print(list(out))
