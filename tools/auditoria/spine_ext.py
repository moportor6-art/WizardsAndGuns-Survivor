import UnityPy,os,sys
AA="/home/claude/wag/cliente/recursos wizards and guns/wizardwithagun_Data/StreamingAssets/aa/StandaloneWindows64/"
OUT="/home/claude/wag/spine/"; os.makedirs(OUT,exist_ok=True)
UnityPy.config.FALLBACK_UNITY_VERSION="2020.3.48f1"
nt=0;ns=0
for f in sorted(os.listdir(AA)):
    if not f.endswith(".bundle"): continue
    env=UnityPy.load(AA+f)
    for o in env.objects:
        if o.type.name=="TextAsset":
            d=o.read(); n=d.m_Name
            if n.endswith(".skel") or n.endswith(".atlas"):
                data=d.m_Script.encode("utf-8","surrogateescape") if isinstance(d.m_Script,str) else bytes(d.m_Script)
                open(OUT+n+(".bytes" if n.endswith(".skel") else ".txt"),"wb").write(data); ns+=1
    print(f[:40], ns, flush=True)
