# Exporta los Sprites cuyo PathID usan los iconos de balas, armas y pólvoras
import UnityPy, os, json
AA="/home/claude/wag/cliente/recursos wizards and guns/wizardwithagun_Data/StreamingAssets/aa/StandaloneWindows64/"
UnityPy.config.FALLBACK_UNITY_VERSION="2020.3.48f1"
S=json.load(open("/home/claude/wag/volcado/scripts.json"))
quiero={}
for b in ("recipes","items"):
    d=json.load(open(f"/home/claude/wag/volcado/{b}.json"))
    for k,v in d.items():
        if v["_tipo"]!="MonoBehaviour" or S.get(str(v["m_Script"]["m_PathID"]))!="Inventory.Unity.StaticItem": continue
        g=d[str(v["m_GameObject"]["m_PathID"])]["m_Name"]
        if any(g.startswith(p) for p in ("item-bullet","item-gun","item-powder","item-potion","item-enchantment")):
            quiero.setdefault(str(v["icon"]["m_PathID"]), []).append(g)
OUT="/home/claude/wag/iconos_items"; os.makedirs(OUT,exist_ok=True); n=0
for f in sorted(os.listdir(AA)):
    if not f.endswith(".bundle"): continue
    env=UnityPy.load(AA+f)
    for o in env.objects:
        if o.type.name=="Sprite" and str(o.path_id) in quiero:
            try:
                im=o.read().image
                for nombre in quiero[str(o.path_id)]:
                    im.save(f"{OUT}/{nombre}.png"); n+=1
            except Exception: pass
print(n,"de",len(quiero))
