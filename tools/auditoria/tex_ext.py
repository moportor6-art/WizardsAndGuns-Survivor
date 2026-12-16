import UnityPy,os
AA="/home/claude/wag/cliente/recursos wizards and guns/wizardwithagun_Data/StreamingAssets/aa/StandaloneWindows64/"
OUT="/home/claude/wag/spine/"
UnityPy.config.FALLBACK_UNITY_VERSION="2020.3.48f1"
quiero={l.strip()[:-4] for l in open("/tmp/paginas.txt")}
hecho=set(); tam={}; vistos={}
for f in sorted(os.listdir(AA)):
    if not f.endswith(".bundle"): continue
    env=UnityPy.load(AA+f)
    for o in env.objects:
        if o.type.name=="Texture2D":
            n=o.peek_name()
            if n in quiero:
                t=o.read(); 
                if t.m_Width*t.m_Height > tam.get(n,0):
                    tam[n]=t.m_Width*t.m_Height; t.image.save(OUT+n+".png"); hecho.add(n); vistos.setdefault(n,[]).append((t.m_Width,t.m_Height,f[:12]))
print({k:v for k,v in vistos.items() if len(v)>1}); print(len(hecho),"de",len(quiero), sorted(quiero-hecho)[:20])
