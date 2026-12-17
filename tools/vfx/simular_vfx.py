#!/usr/bin/env python3
"""0.10.2: simula los sistemas de partículas originales (exportar_vfx.py) y los pre-renderiza a hojas de fotogramas,
con la cámara del juego (40°) y 32 px por unidad. Así en el móvil un efecto es un sprite animado, no partículas.
Reproduce: duración, retraso, ráfagas y ritmo de emisión, forma (esfera, semiesfera, cono, caja, círculo, borde, anillo,
rectángulo), vida, velocidad, tamaño, rotación, color y color en la vida, tamaño en la vida, rotación en la vida,
velocidad y fuerza en la vida, gravedad, límite de velocidad, hojas de textura animadas (UV) y modos de render
(billboard, estirado, horizontal). Mezcla aditiva o alfa según el material (_DstBlend).
El "adelante" del efecto (+Z del original) se pone hacia +X de la imagen: en el juego se gira hacia donde va la bala.
Uso: simular_vfx.py <dir_export> <salida> [solo=a,b] """
import json, math, os, sys
import numpy as np, cv2
from PIL import Image

PPU = 32.0
FPS = 20
C40, S40 = math.cos(math.radians(40)), math.sin(math.radians(40))
LIENZO = 448                      # px (14 unidades)
MAX_SEG = 1.0                     # impactos y disparos: como mucho 1 s
BUCLE_SEG = 0.4                   # proyectiles: 8 fotogramas de bucle tras calentar
TEX_MAX = 128
VEL_BALA = 18.0                   # unidades/s del emisor de los proyectiles (para su estela)

D = sys.argv[1]; OUT = sys.argv[2]; os.makedirs(OUT, exist_ok=True)
SOLO = sys.argv[3].split(",") if len(sys.argv) > 3 else None
VFX = json.load(open(D + "/vfx.json"))

# ---------------------------------------------------------------- curvas y gradientes de Unity
def curva(c, t):
    ks = c.get("m_Curve", []) if isinstance(c, dict) else []
    if not ks: return 1.0
    if t <= ks[0]["time"]: return ks[0]["value"]
    if t >= ks[-1]["time"]: return ks[-1]["value"]
    for a, b in zip(ks, ks[1:]):
        if a["time"] <= t <= b["time"]:
            dt = b["time"] - a["time"]
            if dt <= 0: return b["value"]
            u = (t - a["time"]) / dt
            m0 = a["outSlope"] * dt; m1 = b["inSlope"] * dt
            if not all(map(math.isfinite, (m0, m1))): return a["value"]
            u2, u3 = u * u, u * u * u
            return (2 * u3 - 3 * u2 + 1) * a["value"] + (u3 - 2 * u2 + u) * m0 + (-2 * u3 + 3 * u2) * b["value"] + (u3 - u2) * m1
    return ks[-1]["value"]

def mm(c, t=0.0, r=0.5):
    if not isinstance(c, dict): return float(c)
    s = c.get("minMaxState", 0); sc = float(c.get("scalar", 1.0))
    if s == 0: return sc
    if s == 1: return curva(c["maxCurve"], t) * sc
    if s == 2: return (curva(c["minCurve"], t) + (curva(c["maxCurve"], t) - curva(c["minCurve"], t)) * r) * sc
    return float(c.get("minScalar", 0.0)) + (sc - float(c.get("minScalar", 0.0))) * r

def grad(g, t):
    nc, na = int(g.get("m_NumColorKeys", 2)), int(g.get("m_NumAlphaKeys", 2))
    col = [(g["ctime%d" % i] / 65535.0, g["key%d" % i]) for i in range(nc)]
    alf = [(g["atime%d" % i] / 65535.0, g["key%d" % i]["a"]) for i in range(na)]
    fijo = int(g.get("m_Mode", 0)) == 1
    def ev(lst, f):
        if t <= lst[0][0]: return f(lst[0][1])
        for (ta, va), (tb, vb) in zip(lst, lst[1:]):
            if ta <= t <= tb:
                if fijo: return f(vb)
                u = (t - ta) / max(1e-6, tb - ta)
                return f(va) * (1 - u) + f(vb) * u
        return f(lst[-1][1])
    rgb = np.array([ev(col, lambda k, c=c: k[c]) for c in "rgb"])
    return np.array([rgb[0], rgb[1], rgb[2], ev(alf, lambda a: a)])

def col_c(c):
    return np.array([c["r"], c["g"], c["b"], c["a"]])

def mmgrad(g, t=0.0, r=0.5):
    s = g.get("minMaxState", 0)
    if s == 0: return col_c(g["maxColor"])
    if s == 1: return grad(g["maxGradient"], t)
    if s == 2: return col_c(g["minColor"]) * (1 - r) + col_c(g["maxColor"]) * r
    if s == 3: return grad(g["minGradient"], t) * (1 - r) + grad(g["maxGradient"], t) * r
    return grad(g["maxGradient"], r)

# ---------------------------------------------------------------- transformaciones
def qmat(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])

def euler(e):   # grados, orden de Unity (Z, X, Y)
    rx, ry, rz = [math.radians(e[k]) for k in "xyz"]
    Rx = np.array([[1, 0, 0], [0, math.cos(rx), -math.sin(rx)], [0, math.sin(rx), math.cos(rx)]])
    Ry = np.array([[math.cos(ry), 0, math.sin(ry)], [0, 1, 0], [-math.sin(ry), 0, math.cos(ry)]])
    Rz = np.array([[math.cos(rz), -math.sin(rz), 0], [math.sin(rz), math.cos(rz), 0], [0, 0, 1]])
    return Ry @ Rx @ Rz

# el adelante del efecto (+Z) se gira hacia +X del mundo (giro de 90° en Y)
GIRO = euler({"x": 0, "y": 90, "z": 0})

def mundo(sistemas, i):
    s = sistemas[i]; n = s["nodo"]
    R = qmat(n["rot"]); E = np.array(n["esc"], float); P = np.array(n["pos"], float)
    if n["padre"] < 0:
        return np.eye(3), np.zeros(3), np.array(n["esc"], float)
    Rp, Pp, Ep = mundo(sistemas, n["padre"])
    return Rp @ R, Pp + Rp @ (P * Ep), Ep * E

def proy(p):   # mundo -> píxeles (x derecha, y abajo)
    return np.array([p[0] * PPU, -(p[1] * C40 + p[2] * S40) * PPU])

# ---------------------------------------------------------------- texturas
_tex = {}
def textura(nombre, tx, ty):
    k = (nombre, tx, ty)
    if k in _tex: return _tex[k]
    ruta = f"{D}/tex/{nombre}.png" if nombre else None
    if ruta and os.path.exists(ruta):
        im = np.asarray(Image.open(ruta).convert("RGBA"), np.float32) / 255.0
    else:
        yy, xx = np.mgrid[-1:1:64j, -1:1:64j]; a = np.clip(1 - np.sqrt(xx * xx + yy * yy), 0, 1)
        im = np.dstack([np.ones_like(a)] * 3 + [a]).astype(np.float32)
    H, W = im.shape[:2]; tw, th = W // tx, H // ty
    tiles = []
    for j in range(ty):
        for i in range(tx):
            t = im[j * th:(j + 1) * th, i * tw:(i + 1) * tw]
            f = min(1.0, TEX_MAX / max(t.shape[:2]))
            if f < 1: t = cv2.resize(t, (max(2, int(t.shape[1] * f)), max(2, int(t.shape[0] * f))), interpolation=cv2.INTER_AREA)
            tiles.append(t)
    _tex[k] = tiles
    return tiles

def pintar(lienzo, tile, centro, ancho, alto, ang, color, aditivo):
    if ancho < 0.6 or alto < 0.6 or color[3] <= 0.003: return
    th, tw = tile.shape[:2]
    c, s = math.cos(ang), math.sin(ang)
    sx, sy = ancho / tw, alto / th
    M = np.array([[c * sx, -s * sy, 0], [s * sx, c * sy, 0]], np.float32)
    esq = np.array([[-tw / 2, -th / 2], [tw / 2, -th / 2], [tw / 2, th / 2], [-tw / 2, th / 2]], np.float32)
    pts = esq @ M[:, :2].T
    x0 = int(math.floor(centro[0] + pts[:, 0].min())) - 1; x1 = int(math.ceil(centro[0] + pts[:, 0].max())) + 1
    y0 = int(math.floor(centro[1] + pts[:, 1].min())) - 1; y1 = int(math.ceil(centro[1] + pts[:, 1].max())) + 1
    H, W = lienzo.shape[:2]
    if x1 <= 0 or y1 <= 0 or x0 >= W or y0 >= H: return
    x0c, y0c, x1c, y1c = max(0, x0), max(0, y0), min(W, x1), min(H, y1)
    M[0, 2] = centro[0] - x0c - (M[0, 0] * tw / 2 + M[0, 1] * th / 2)
    M[1, 2] = centro[1] - y0c - (M[1, 0] * tw / 2 + M[1, 1] * th / 2)
    parche = cv2.warpAffine(tile, M, (x1c - x0c, y1c - y0c), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT, borderValue=(0, 0, 0, 0))
    a = parche[..., 3:4] * color[3]
    rgb = parche[..., :3] * color[:3]
    zona = lienzo[y0c:y1c, x0c:x1c]
    if aditivo:
        luz = rgb * a                                     # en los materiales aditivos el negro no suma
        ae = np.clip(luz.max(axis=2, keepdims=True), 0, 1)
        zona[..., :3] += luz
        zona[..., 3:4] = zona[..., 3:4] + ae * (1 - zona[..., 3:4])
    else:
        zona[..., :3] = rgb * a + zona[..., :3] * (1 - a)
        zona[..., 3:4] = a + zona[..., 3:4] * (1 - a)

# ---------------------------------------------------------------- emisión
def forma_emitir(sh, rng):
    t = sh.get("type", 0)
    rad = float(sh.get("radius", {}).get("value", 1.0)) if isinstance(sh.get("radius"), dict) else float(sh.get("radius", 1.0))
    grosor = float(sh.get("radiusThickness", 1.0))
    arco = math.radians(float(sh.get("arc", {}).get("value", 360.0)) if isinstance(sh.get("arc"), dict) else 360.0)
    ang = math.radians(float(sh.get("angle", 25.0)))
    r = rad * (1 - grosor * rng.random()) if grosor > 0 else rad
    if t in (0, 1, 2, 3):
        d = rng.normal(size=3); d /= np.linalg.norm(d) + 1e-9
        if t in (2, 3): d[2] = abs(d[2])
        rr = rad if t in (1, 3) else rad * (1 - grosor * (1 - rng.random() ** (1 / 3)))
        return d * rr, d
    if t in (4, 7, 8, 9):
        a = rng.random() * arco
        rr = r if t != 7 else rad
        base = np.array([math.cos(a) * rr, math.sin(a) * rr, 0.0])
        fr = (rr / rad) if rad > 0 else rng.random()
        inc = ang * fr
        d = np.array([math.cos(a) * math.sin(inc), math.sin(a) * math.sin(inc), math.cos(inc)])
        return base, d
    if t in (5, 15, 16):
        e = np.array([sh.get("m_Scale", {}).get(k, 1.0) for k in "xyz"], float)
        return (rng.random(3) - 0.5) * e, np.array([0, 0, 1.0])
    if t in (10, 11, 17):
        a = rng.random() * arco
        d = np.array([math.cos(a), math.sin(a), 0.0])
        rr = rad if t == 11 else r
        return d * rr, d
    if t == 12:
        return np.array([(rng.random() - 0.5) * 2 * rad, 0, 0]), np.array([0, 1.0, 0])
    if t == 18:
        return np.array([rng.random() - 0.5, rng.random() - 0.5, 0]), np.array([0, 0, 1.0])
    d = rng.normal(size=3); d /= np.linalg.norm(d) + 1e-9
    return np.zeros(3), d

class Sistema:
    def __init__(s, sistemas, i, rng):
        s.d = sistemas[i]; m = s.d["mods"]; s.m = m; s.rng = rng
        R, P, E = mundo(sistemas, i)
        s.R = GIRO @ R; s.P = GIRO @ P; s.E = E
        s.dur = max(0.05, float(s.d["duracion"])); s.bucle = s.d["bucle"]
        s.retraso = mm(s.d["retraso"], 0, rng.random())
        s.ini = m["InitialModule"]; s.em = m["EmissionModule"]; s.sh = m["ShapeModule"]
        s.maxp = int(s.ini.get("maxNumParticles", 200))
        s.p = []; s.acum = 0.0; s.hechas = set(); s.t = 0.0
        s.mov = np.zeros(3); s.vel_emisor = np.zeros(3)         # proyectil: el emisor avanza (+X)
        s.mundo = int(s.d.get("espacio", 0)) == 1                 # partículas en el espacio del mundo (dejan estela)
        sh = s.sh
        s.Rsh = euler(sh.get("m_Rotation", {"x": 0, "y": 0, "z": 0})) if sh.get("enabled", True) else np.eye(3)
        s.Psh = np.array([sh.get("m_Position", {}).get(k, 0.0) for k in "xyz"], float) if sh.get("enabled", True) else np.zeros(3)
        rm = s.d["render"]; mat = rm.get("material") or {}
        fl = mat.get("floats", {}) if mat else {}
        shn = (mat.get("shader") or "") if mat else ""
        s.aditivo = ("Add" in shn) or (shn == "VFX/GlowOffset") or (float(fl.get("_DstBlend", 10)) == 1.0)
        tint = None
        for k in ("_Color", "_TintColor", "_BaseColor"):
            if mat and k in mat.get("colores", {}): tint = np.array(mat["colores"][k]); break
        s.tint = tint if tint is not None else np.ones(4)
        uv = m["UVModule"]
        s.tx, s.ty = (int(uv["tilesX"]), int(uv["tilesY"])) if uv.get("enabled") else (1, 1)
        s.tiles = textura(mat.get("tex") if mat else None, s.tx, s.ty)
        s.modo = int(rm.get("modo", 0))
        if s.modo == 4:   # malla (casi siempre una esfera de onda): su silueta es un círculo con el borde suave
            def disco(t):
                h, w = t.shape[:2]; yy, xx = np.mgrid[-1:1:h * 1j, -1:1:w * 1j]
                m = np.clip((1 - np.sqrt(xx * xx + yy * yy)) * 4, 0, 1).astype(np.float32)
                t = t.copy(); t[..., 3] *= m; return t
            s.tiles = [disco(t) for t in s.tiles]
        s.esc_p = float(np.mean(np.abs(s.E))) if s.d.get("escala_modo", 0) != 2 else 1.0

    def emitir(s, n):
        ini = s.ini; rng = s.rng
        for _ in range(n):
            if len(s.p) >= s.maxp: return
            tn = (s.t % s.dur) / s.dur
            pos, dirl = forma_emitir(s.sh, rng) if s.sh.get("enabled", True) else (np.zeros(3), np.array([0, 0, 1.0]))
            pos = s.Rsh @ pos * s.esc_p + s.Psh; dirl = s.Rsh @ dirl
            vel = dirl * mm(ini["startSpeed"], tn, rng.random())
            r1 = rng.random()
            vida = max(0.02, mm(ini["startLifetime"], tn, rng.random()))
            tam = mm(ini["startSize"], tn, rng.random()) * s.esc_p
            col = mmgrad(ini["startColor"], tn, rng.random()) * s.tint
            rot = mm(ini.get("startRotation", 0.0), tn, rng.random())
            s.p.append(dict(pos=s.R @ pos + s.P + s.mov, vel=s.R @ vel * s.esc_p, vida=vida, edad=0.0, tam=tam, col=col, rot=rot,
                            r=[rng.random() for _ in range(6)], fr0=rng.random()))

    def paso(s, dt):
        s.t += dt
        avance = s.vel_emisor * dt
        s.mov = s.mov + avance
        if not s.mundo:
            for p in s.p: p["pos"] = p["pos"] + avance      # espacio local: las partículas viajan con el emisor
        tl = s.t - s.retraso
        if tl >= 0 and (s.bucle or tl <= s.dur):
            tn = (tl % s.dur) / s.dur
            em = s.em
            if em.get("enabled", True):
                s.acum += mm(em["rateOverTime"], tn, 0.5) * dt + mm(em.get("rateOverDistance", 0.0), tn, 0.5) * float(np.linalg.norm(avance))
                n = int(s.acum); s.acum -= n
                if n: s.emitir(n)
                for bi, b in enumerate(em.get("m_Bursts", [])):
                    ciclos = int(b.get("cycleCount", 1)) or 1
                    for c in range(ciclos if ciclos > 0 else 100):
                        tb = float(b["time"]) + c * float(b.get("repeatInterval", 0.01))
                        clave = (bi, c, int(tl // s.dur) if s.bucle else 0)
                        if tl % s.dur >= tb if s.bucle else tl >= tb:
                            if clave not in s.hechas:
                                s.hechas.add(clave)
                                if s.rng.random() <= float(b.get("probability", 1.0)):
                                    s.emitir(int(round(mm(b["countCurve"], tn, s.rng.random()))))
        grav = mm(s.ini.get("gravityModifier", 0.0), 0, 0.5) * 9.81
        vm, fm, cm = s.m["VelocityModule"], s.m["ForceModule"], s.m["ClampVelocityModule"]
        vivos = []
        for p in s.p:
            p["edad"] += dt
            if p["edad"] >= p["vida"]: continue
            u = p["edad"] / p["vida"]
            p["vel"][1] -= grav * dt
            if fm.get("enabled"):
                p["vel"] += s.R @ np.array([mm(fm[k], u, p["r"][i]) for i, k in enumerate("xyz")]) * dt
            extra = np.zeros(3)
            if vm.get("enabled"):
                extra = s.R @ np.array([mm(vm[k], u, p["r"][3 + i]) for i, k in enumerate("xyz")]) * mm(vm.get("speedModifier", 1.0), u, 0.5)
            if cm.get("enabled"):
                lim = mm(cm["magnitude"], u, 0.5)
                v = np.linalg.norm(p["vel"])
                if v > lim:
                    damp = float(cm.get("dampen", 1.0))
                    p["vel"] *= (1 - damp * (1 - lim / v) * min(1.0, dt * 30))
                drag = mm(cm.get("drag", 0.0), u, 0.5)
                if drag > 0: p["vel"] *= max(0.0, 1 - drag * dt)
            p["pos"] = p["pos"] + (p["vel"] + extra) * dt
            p["vreal"] = p["vel"] + extra
            if s.m["RotationModule"].get("enabled"):
                p["rot"] += mm(s.m["RotationModule"]["curve"], u, p["r"][2]) * dt
            vivos.append(p)
        s.p = vivos

    def dibujar(s, lienzo, centro):
        cm_ = s.m["ColorModule"]; sm = s.m["SizeModule"]; uv = s.m["UVModule"]
        nt = len(s.tiles)
        for p in s.p:
            u = p["edad"] / p["vida"]
            col = p["col"].copy()
            if cm_.get("enabled"): col = col * mmgrad(cm_["gradient"], u, p["r"][1])
            tam = p["tam"] * (mm(sm["curve"], u, p["r"][0]) if sm.get("enabled") else 1.0)
            fi = 0
            if uv.get("enabled") and nt > 1:
                f = mm(uv["frameOverTime"], (u * float(uv.get("cycles", 1.0))) % 1.0, p["fr0"]) + mm(uv.get("startFrame", 0.0), 0, p["fr0"])
                fi = int(f * nt) % nt if f < 1.0001 else int(f) % nt
            tile = s.tiles[fi]
            c2 = proy(p["pos"] - s.mov) + centro
            px = tam * PPU
            if s.modo == 1:
                v = proy(p.get("vreal", p["vel"]))
                vl = float(np.linalg.norm(v))
                ang = math.atan2(v[1], v[0]) if vl > 1e-3 else 0.0
                largo = px * float(s.d["render"].get("largo", 2.0)) + vl * float(s.d["render"].get("vel_escala", 0.0)) / PPU * PPU
                # en el original la textura estirada va a lo largo de la velocidad
                pintar(lienzo, tile, c2, max(1.0, largo), px, ang - 0.0, col, s.aditivo)
            elif s.modo == 2:
                pintar(lienzo, tile, c2, px, px * S40, 0.0, col, s.aditivo)
            elif s.modo == 5:
                continue
            else:
                pintar(lienzo, tile, c2, px, px, -p["rot"], col, s.aditivo)

def render(nombre, lista):
    rng = np.random.default_rng(abs(hash(nombre)) % (2 ** 32))
    sis = [Sistema(lista, i, rng) for i, x in enumerate(lista) if not x.get("vacio")]
    if not sis: return None
    sis.sort(key=lambda s: -float(s.d["render"].get("orden", 0.0)))
    proyectil = nombre.endswith("-Projectile")
    dt = 1.0 / FPS
    if proyectil:
        for s in sis: s.vel_emisor = np.array([VEL_BALA, 0.0, 0.0])
    if proyectil:
        for _ in range(int(1.0 * FPS)):
            for s in sis: s.paso(dt)
        n = int(BUCLE_SEG * FPS)
    else:
        largo = max((s.retraso + (s.dur if not s.bucle else 0.5) + mm(s.ini["startLifetime"], 0, 1.0)) for s in sis)
        n = int(min(MAX_SEG, largo) * FPS) + 1
    centro = np.array([LIENZO / 2, LIENZO / 2])
    fotos = []
    for f in range(n):
        for s in sis: s.paso(dt)
        L = np.zeros((LIENZO, LIENZO, 4), np.float32)
        for s in sis: s.dibujar(L, centro)
        fotos.append(L)
    # recorte común y fin cuando ya no queda nada
    alfa = np.stack([np.clip(L[..., 3], 0, 1) for L in fotos])
    vivo = [i for i in range(len(fotos)) if alfa[i].max() > 0.02]
    if not vivo: return None
    fotos = fotos[:vivo[-1] + 1]; alfa = alfa[:vivo[-1] + 1]
    m = alfa.max(0) > 0.02
    ys, xs = np.where(m)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    w, h = x1 - x0, y1 - y0
    cols = int(math.ceil(math.sqrt(len(fotos))))
    filas = int(math.ceil(len(fotos) / cols))
    hoja = np.zeros((filas * h, cols * w, 4), np.float32)
    for i, L in enumerate(fotos):
        a = np.clip(L[y0:y1, x0:x1, 3:4], 0, 1)
        rgb = np.where(a > 1e-4, L[y0:y1, x0:x1, :3] / np.maximum(a, 1e-4), 0)
        hoja[(i // cols) * h:(i // cols + 1) * h, (i % cols) * w:(i % cols + 1) * w] = np.dstack([np.clip(rgb, 0, 1), a])
    img = Image.fromarray((hoja * 255).astype(np.uint8), "RGBA")
    a = img.getchannel("A")
    q = img.convert("RGB").quantize(255, method=Image.Quantize.FASTOCTREE).convert("RGBA"); q.putalpha(a)
    q.save(f"{OUT}/{nombre}.png", optimize=False)
    aditivo = sum(1 for s in sis if s.aditivo) > len(sis) / 2
    return {"frames": len(fotos), "fps": FPS, "cols": cols, "w": int(w), "h": int(h), "ancla": [float(centro[0] - x0), float(centro[1] - y0)],
            "bucle": proyectil, "aditivo": aditivo}

meta = {}
for n, l in VFX.items():
    if SOLO and n not in SOLO: continue
    try:
        r = render(n, l)
    except Exception as e:
        import traceback; traceback.print_exc(); r = None
    if r: meta[n] = r
    print(n, r and (r["frames"], r["w"], r["h"]), flush=True)
json.dump(meta, open(f"{OUT}/efectos.json", "w"), indent=1)
print("efectos", len(meta))
