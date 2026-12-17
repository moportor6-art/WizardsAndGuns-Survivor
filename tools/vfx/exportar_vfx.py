#!/usr/bin/env python3
"""0.10.2: exporta los efectos de partículas originales (prefabs <Familia>-<n>-Muzzle/Hit/Projectile del cliente).
Por efecto: cada ParticleSystem activo de su jerarquía con su transformación, los módulos que usa el simulador
(inicial, emisión, forma, color, tamaño, rotación, UV, velocidad, fuerza, límite de velocidad) y su renderer
(modo, textura principal, mezcla). Las texturas se guardan una vez.
Uso: exportar_vfx.py <lista.txt> <salida>"""
import UnityPy, os, sys, json
C = "/home/claude/wag/cliente/recursos wizards and guns/wizardwithagun_Data/StreamingAssets/aa/StandaloneWindows64/"
UnityPy.config.FALLBACK_UNITY_VERSION = "2020.3.48f1"
lista = [l.strip() for l in open(sys.argv[1]) if l.strip()]
OUT = sys.argv[2]; os.makedirs(OUT + "/tex", exist_ok=True)
env = UnityPy.load(*[C + x for x in os.listdir(C) if x.endswith(".bundle") and "scenes" not in x])
GOS = {}
for o in env.objects:
    if o.type.name == "GameObject":
        try:
            n = o.peek_name()
            if n in lista and n not in GOS: GOS[n] = o
        except Exception: pass
MODS = ["InitialModule", "ShapeModule", "EmissionModule", "SizeModule", "RotationModule", "ColorModule", "UVModule", "VelocityModule",
        "ForceModule", "ClampVelocityModule"]
TEX = {}
def comps(g):
    r = []
    for c in g.m_Components:
        p = c.component if hasattr(c, "component") else c
        try: r.append(p.read())
        except Exception: pass
    return r

def q(t):
    return [t.m_LocalRotation.x, t.m_LocalRotation.y, t.m_LocalRotation.z, t.m_LocalRotation.w]

def material(m):
    try:
        mm = m.read()
        sh = mm.m_Shader.read().m_ParsedForm.m_Name if mm.m_Shader.path_id else ""
        tex = None
        for k, v in mm.m_SavedProperties.m_TexEnvs:
            if v.m_Texture.path_id and k in ("_MainTex", "_Texture1", "_Tex", "_BaseMap") and tex is None:
                t = v.m_Texture.read(); tex = t.m_Name
                if tex not in TEX:
                    TEX[tex] = True
                    if not os.path.exists(f"{OUT}/tex/{tex}.png"):
                        try: t.image.save(f"{OUT}/tex/{tex}.png")
                        except Exception as e: print("  tex?", tex, e); tex = None
        cols = {k: [v.r, v.g, v.b, v.a] for k, v in mm.m_SavedProperties.m_Colors}
        flts = {k: v for k, v in mm.m_SavedProperties.m_Floats}
        return {"nombre": mm.m_Name, "shader": sh, "tex": tex, "colores": cols, "floats": flts}
    except Exception as e:
        return None

def recorrer(g, padre, sistemas, prof=0):
    if not g.m_IsActive: return
    cs = comps(g); tr = None; ps = None; psr = None
    for c in cs:
        t = c.object_reader.type.name
        if t == "Transform": tr = c
        elif t == "ParticleSystem": ps = c
        elif t == "ParticleSystemRenderer": psr = c
    nodo = {"pos": [tr.m_LocalPosition.x, tr.m_LocalPosition.y, tr.m_LocalPosition.z] if (tr and prof > 0) else [0, 0, 0],
            "rot": q(tr) if (tr and prof > 0) else [0, 0, 0, 1],
            "esc": [tr.m_LocalScale.x, tr.m_LocalScale.y, tr.m_LocalScale.z] if tr else [1, 1, 1], "padre": padre}
    yo = len(sistemas)
    sistemas.append(None)
    if ps is not None and psr is not None and psr.m_Enabled:
        d = ps.object_reader.read_typetree()
        r = psr.object_reader.read_typetree()
        mats = [material(m) for m in psr.m_Materials if m.path_id]
        sistemas[yo] = dict(nombre=g.m_Name, nodo=nodo, duracion=d["lengthInSec"], bucle=bool(d["looping"]), retraso=d["startDelay"],
                            velocidad_sim=d.get("simulationSpeed", 1.0), escala_modo=d.get("scalingMode", 0), espacio=d.get("moveWithTransform", 0),
                            mods={k: d[k] for k in MODS}, render={"modo": r.get("m_RenderMode", 0), "largo": r.get("m_LengthScale", 2.0),
                            "vel_escala": r.get("m_VelocityScale", 0.0), "orden": r.get("m_SortingFudge", 0.0), "pivote": r.get("m_Pivot"),
                            "material": mats[0] if mats else None})
    else:
        sistemas[yo] = {"nombre": g.m_Name, "nodo": nodo, "vacio": True}
    if tr:
        for ch in tr.m_Children:
            try: recorrer(ch.read().m_GameObject.read(), yo, sistemas, prof + 1)
            except Exception as e: print("  hijo?", e)

res = {}
for n in lista:
    o = GOS.get(n)
    if o is None: print("NO ESTÁ", n); continue
    s = []
    recorrer(o.read(), -1, s)
    reales = [x for x in s if not x.get("vacio")]
    res[n] = s
    print(n, "sistemas", len(reales), flush=True)
json.dump(res, open(OUT + "/vfx.json", "w"), default=str)
print("efectos", len(res), "texturas", len(TEX))
