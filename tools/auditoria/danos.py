# Vida, velocidad y daño de las entidades (prefabs) por nombre de GameObject
import UnityPy, os, json, time
from UnityPy.helpers.TypeTreeGenerator import TypeTreeGenerator
C="/home/claude/wag/cliente/recursos wizards and guns/wizardwithagun_Data"
AA=C+"/StreamingAssets/aa/StandaloneWindows64/"
UnityPy.config.FALLBACK_UNITY_VERSION="2020.3.48f1"
g=TypeTreeGenerator("2020.3.48f1"); g.load_local_dll_folder(C+"/Managed")
S=json.load(open("/home/claude/wag/volcado/scripts.json"))
QUIERO={"DamageImpactor"}
out={}; t=time.time()
for pref in ("prefabs_","actions-and-ai_","default_assets"):
    f=[x for x in os.listdir(AA) if x.startswith(pref)][0]
    env=UnityPy.load(AA+f); env.typetree_generator=g
    for o in env.objects:
        if o.type.name!="MonoBehaviour": continue
        try:
            mb=o.read(check_read=False)
            cls=S.get(str(mb.m_Script.path_id))
        except Exception: continue
        if cls not in QUIERO: continue
        try:
            d=o.read_typetree(); gname=mb.m_GameObject.read().m_Name
        except Exception: continue
        out.setdefault(gname,[]).append({k:v for k,v in d.items() if not k.startswith("m_")})
    print(f[:30], len(out), round(time.time()-t), flush=True)
json.dump(out,open("/home/claude/wag/volcado/danos.json","w"),default=str)
