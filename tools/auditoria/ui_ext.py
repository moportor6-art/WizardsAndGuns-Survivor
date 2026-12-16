# 0.7: exporta los sprites de interfaz del original (con su borde 9-slice) a /home/claude/wag/ui/
import UnityPy, os, json, re
C="/home/claude/wag/cliente/recursos wizards and guns/wizardwithagun_Data"
AA=C+"/StreamingAssets/aa/StandaloneWindows64/"
OUT="/home/claude/wag/ui/"; os.makedirs(OUT,exist_ok=True)
UnityPy.config.FALLBACK_UNITY_VERSION="2020.3.48f1"
pat=re.compile(r'^(hud-|boss-health-bar|reloadbar|reload-ui|ammofill|potion-|equipped-|equipment-|panel$|tooltip-background|confirm-button|cancel-button|button_close|separator-filigree|square-button|category-|cell-normal|selected-cell|selection|skill-box|skill-tree-bg|connector|arcana|loadingbench-|empty-powder-slot|pip-|vignette-lowhealth|map-icon-(young-joshua|chest|potions|player1|boss-portal|star)|storagechest-|inventory|scroll|checkmark$|lock$|exclamation|heart$|extra-|item-potion-|chest|current-gun-indicator|gun-bar|research$|faster-|resist-|immunity-|health-regen|speed-up|dodge-|life-cross|key-container|progress-tracker|task-box|result-slot|container-|faceplate|ui-circle-hollow|ui-settings|in-world-count-bg|fillbar-|indicator-)')
fs=[AA+f for f in sorted(os.listdir(AA)) if f.endswith(".bundle")]+[C+"/resources.assets",C+"/sharedassets0.assets"]
meta={}
for f in fs:
    env=UnityPy.load(f)
    for o in env.objects:
        if o.type.name!="Sprite": continue
        try: n=o.peek_name()
        except Exception: continue
        if not n or not pat.search(n): continue
        try:
            s=o.read(); im=s.image
        except Exception: continue
        if im.width*im.height < meta.get(n,{}).get("area",0): continue
        b=s.m_Border
        im.save(OUT+n+".png")
        meta[n]={"w":im.width,"h":im.height,"area":im.width*im.height,"borde":[round(b.x),round(b.y),round(b.z),round(b.w)],"ppu":s.m_PixelsToUnits}
json.dump(meta,open(OUT+"_meta.json","w"),indent=0)
print(len(meta))
