import UnityPy, os, sys, json, collections, re
D=sys.argv[1]
aa=os.path.join(D,"StreamingAssets/aa/StandaloneWindows64")
out={}
for f in sorted(os.listdir(aa)):
    k=f.split("_assets")[0].split("_scenes")[0]
    if k not in ("items","recipes","status-effects","skins","quests","dialogue","chaos","modifiers","map","worldgen","prefabs","actions-and-ai","recipe-lists","tile-data","default"):
        continue
    env=UnityPy.load(os.path.join(aa,f))
    mb=collections.Counter(); go=[]
    scripts=collections.Counter()
    for o in env.objects:
        t=o.type.name
        if t=="MonoBehaviour":
            try:
                n=o.peek_name()
                if n: mb[n]+=1
            except Exception: pass
        elif t=="GameObject" and k in ("prefabs","items"):
            try:
                n=o.peek_name()
                if n: go.append(n)
            except Exception: pass
    out[k]={"mb":list(mb.keys()),"go":go}
    print("==",k,len(mb))
json.dump(out,open("/home/claude/wag/nombres.json","w"),ensure_ascii=False)
