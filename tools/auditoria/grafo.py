import json,sys
s=json.load(open('/home/claude/wag/volcado/scripts.json'))
d=json.load(open(sys.argv[1]))
def cls(v): return s.get(str(v.get('m_Script',{}).get('m_PathID')),v['_tipo'])
def go(pid):
    g=d[str(pid)]; r={}
    for c in g.get('m_Component',[]):
        v=d.get(str(c['component']['m_PathID']))
        if v: r[cls(v)]=v
    return g['m_Name'],r
def por_nombre(n):
    return [k for k,v in d.items() if v['_tipo']=='GameObject' and v['m_Name']==n]
if __name__=="__main__":
    for k in por_nombre(sys.argv[2]):
        n,r=go(k); print("==",n)
        for c,v in r.items():
            v={a:b for a,b in v.items() if a not in('m_GameObject','m_Script','m_Enabled','_clase','_tipo','m_Name')}
            print(" ",c,json.dumps(v,default=str)[:700])
