# 0.9: por tile de suelo, su arquetipo, el multiplicador de velocidad (ECSSlowEntitiesOnTileBehaviour) y su color de minimapa (ECSTileMapPresentationComponent)
import UnityPy, os, json
from UnityPy.helpers.TypeTreeGenerator import TypeTreeGenerator
B = "/home/claude/wag/cliente/recursos wizards and guns/wizardwithagun_Data"
C = B + "/StreamingAssets/aa/StandaloneWindows64/"
UnityPy.config.FALLBACK_UNITY_VERSION = "2020.3.48f1"
g = TypeTreeGenerator("2020.3.48f1"); g.load_local_dll_folder(B + "/Managed")
S = json.load(open("/home/claude/wag/volcado/scripts.json"))
t = json.load(open("/home/claude/wag/volcado/tiles.json")); m = json.load(open("/home/claude/wag/volcado/prefab_pids.json"))
arq = {}
for k, v in t.items():
    if v["_tipo"] == "MonoBehaviour" and v["archetypePrefab"]["m_FileID"] == 2:
        arq[m.get(str(v["archetypePrefab"]["m_PathID"]), ["", ""])[1]] = v["m_Name"]
f = [x for x in os.listdir(C) if x.startswith("prefabs")][0]
env = UnityPy.load(C + f); env.typetree_generator = g
out = {n: {"arquetipo": a, "lento": 1.0, "color": None} for a, n in arq.items()}
for o in env.objects:
    if o.type.name != "MonoBehaviour": continue
    try:
        mb = o.read(check_read=False); cl = S.get(str(mb.m_Script.path_id))
        if cl not in ("ECSSlowEntitiesOnTileBehaviour", "ECSTileMapPresentationComponent"): continue
        gn = mb.m_GameObject.read().m_Name
    except Exception: continue
    if gn not in arq: continue
    d = o.read_typetree(); n = arq[gn]
    if cl == "ECSSlowEntitiesOnTileBehaviour": out[n]["lento"] = round(d["component"]["speedMultiplier"], 3)
    else: c = d["tileColor"]; out[n]["color"] = [round(c["r"], 3), round(c["g"], 3), round(c["b"], 3)]
json.dump(out, open("/home/claude/wag/volcado/tiles09.json", "w"), indent=1)
for n in sorted(out): print(n, out[n]["lento"], out[n]["color"])
