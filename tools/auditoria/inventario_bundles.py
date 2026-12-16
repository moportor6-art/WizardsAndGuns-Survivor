import UnityPy, os, sys, json, collections
D=sys.argv[1]
aa=os.path.join(D,"StreamingAssets/aa/StandaloneWindows64")
res={}
for f in sorted(os.listdir(aa)):
    env=UnityPy.load(os.path.join(aa,f))
    c=collections.Counter(o.type.name for o in env.objects)
    names=collections.Counter()
    mb=[]
    for o in env.objects:
        if o.type.name=="MonoBehaviour":
            try:
                n=o.peek_name()
                if n: mb.append(n)
            except Exception: pass
    key=f.split("_")[0] if not f.startswith("19bf") else f
    res[f[:60]]={"tipos":dict(c.most_common(8)),"mb_ej":mb[:25],"mb_n":len(mb)}
    print(f[:50], dict(c.most_common(6)), len(mb))
json.dump(res,open("/home/claude/wag/inventario_bundles.json","w"),ensure_ascii=False,indent=1)
