"""Mini modelador por SDF: cada modelo es una lista de partes suaves -> malla con color, AO, brillo y emision."""
import numpy as np, json, os, struct
from skimage.measure import marching_cubes
import fast_simplification

F = np.float32
def hexc(h):
    h = h.lstrip('#'); return np.array([int(h[i:i+2], 16) / 255 for i in (0, 2, 4)], F)
def V(p): return np.asarray(p, F)

class Prim:
    def __init__(s, f, lo, hi): s.f, s.lo, s.hi = f, V(lo), V(hi)
    def __call__(s, P): return s.f(P)

def _len(a): return np.sqrt((a * a).sum(-1))
def sphere(c, r):
    c = V(c); return Prim(lambda P: _len(P - c) - r, c - r, c + r)
def ellipsoid(c, r):
    c, r = V(c), V(r)
    def f(P):
        q = P - c; k0 = _len(q / r); k1 = _len(q / (r * r)) + 1e-6
        return k0 * (k0 - 1) / k1
    return Prim(f, c - r, c + r)
def capsule(a, b, r1, r2=None):
    a, b = V(a), V(b); r2 = r1 if r2 is None else r2; m = max(r1, r2)
    ab = b - a; L = float((ab * ab).sum()) + 1e-9
    def f(P):
        t = np.clip(((P - a) @ ab) / L, 0, 1)
        return _len(P - a - t[..., None] * ab) - (r1 + (r2 - r1) * t)
    return Prim(f, np.minimum(a, b) - m, np.maximum(a, b) + m)
def box(c, h, r=0.02):
    c, h = V(c), V(h)
    def f(P):
        q = np.abs(P - c) - (h - r)
        return _len(np.maximum(q, 0)) + np.minimum(q.max(-1), 0) - r
    return Prim(f, c - h, c + h)
def cyl(c, R, h, r=0.02, R2=None):
    """cilindro (o cono truncado) en eje Y, h = media altura, R abajo, R2 arriba"""
    c = V(c); R2 = R if R2 is None else R2; m = max(R, R2)
    def f(P):
        q = P - c; t = np.clip((q[..., 1] + h) / (2 * h), 0, 1); rad = R + (R2 - R) * t
        k = 1.0 / np.sqrt(1 + ((R2 - R) / (2 * h)) ** 2)
        dx = (np.sqrt(q[..., 0] ** 2 + q[..., 2] ** 2) - rad) * k + r; dy = np.abs(q[..., 1]) - h + r
        return np.sqrt(np.maximum(dx, 0) ** 2 + np.maximum(dy, 0) ** 2) + np.minimum(np.maximum(dx, dy), 0) - r
    return Prim(f, c - V((m, h, m)), c + V((m, h, m)))
def torus(c, R, r, axis=1):
    c = V(c); o = [i for i in range(3) if i != axis]
    def f(P):
        q = P - c; a = np.sqrt(q[..., o[0]] ** 2 + q[..., o[1]] ** 2) - R
        return np.sqrt(a * a + q[..., axis] ** 2) - r
    e = np.full(3, R + r, F); e[axis] = r
    return Prim(f, c - e, c + e)
def eul(x=0, y=0, z=0):
    x, y, z = np.radians([x, y, z]); cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    Rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]); Ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]); Rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return (Ry @ Rx @ Rz).astype(F)
def rot(p, o=(0, 0, 0), x=0, y=0, z=0):
    R = eul(x, y, z); o = V(o)
    cs = np.array([[a, b, c] for a in (p.lo[0], p.hi[0]) for b in (p.lo[1], p.hi[1]) for c in (p.lo[2], p.hi[2])], F)
    w = (cs - o) @ R.T + o
    return Prim(lambda P: p((P - o) @ R + o), w.min(0), w.max(0))
def move(p, d):
    d = V(d); return Prim(lambda P: p(P - d), p.lo + d, p.hi + d)
def scale(p, s, o=(0, 0, 0)):
    o = V(o); return Prim(lambda P: p((P - o) / s + o) * s, (p.lo - o) * s + o, (p.hi - o) * s + o)
def mirx(p):
    """simetria en X (modelar el lado +X)"""
    def f(P):
        Q = P.copy(); Q[..., 0] = np.abs(Q[..., 0]); return p(Q)
    m = max(abs(p.lo[0]), abs(p.hi[0])); return Prim(f, (-m, p.lo[1], p.lo[2]), (m, p.hi[1], p.hi[2]))
def union(*ps, k=0.0):
    def f(P):
        d = ps[0](P)
        for q in ps[1:]: d = smin(d, q(P), k)
        return d
    return Prim(f, np.min([p.lo for p in ps], 0), np.max([p.hi for p in ps], 0))
def cut(a, b, k=0.0): return Prim(lambda P: -smin(-a(P), b(P), k), a.lo, a.hi)
def inter(a, b, k=0.0): return Prim(lambda P: -smin(-a(P), -b(P), k), np.maximum(a.lo, b.lo), np.minimum(a.hi, b.hi))
def path(pts, r, k=0.0):
    """tubo por puntos; r numero o lista"""
    rs = r if hasattr(r, '__len__') else [r] * len(pts)
    return union(*[capsule(pts[i], pts[i + 1], rs[i], rs[i + 1]) for i in range(len(pts) - 1)], k=k)
def star(c, R, r2, h, n=5, rnd=0.02):
    """estrella plana mirando a +Z"""
    c = V(c)
    def f(P):
        q = P - c; a = np.arctan2(q[..., 0], q[..., 1]); rr = np.sqrt(q[..., 0] ** 2 + q[..., 1] ** 2)
        s = np.pi / n; a = np.abs((a + s) % (2 * s) - s); x = rr * np.cos(a); y = rr * np.sin(a)
        p1 = np.array([R, 0]); p2 = np.array([r2 * np.cos(s), r2 * np.sin(s)]); e = p2 - p1; nn = np.array([-e[1], e[0]]) / np.hypot(*e)
        if nn[0] < 0: nn = -nn
        d = (x - p1[0]) * nn[0] + (y - p1[1]) * nn[1]
        dz = np.abs(q[..., 2]) - h
        return np.maximum(d * 0.8, dz) - 0 + np.sqrt(np.maximum(d, 0) ** 2 * 0.0) - rnd
    return Prim(f, c - V((R + rnd, R + rnd, h + rnd)), c + V((R + rnd, R + rnd, h + rnd)))
def smin(a, b, k):
    if k <= 0: return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * k * 0.25
def noise(P, s=1.0, seed=0):
    """ruido suave barato por suma de senos"""
    r = np.random.RandomState(seed); o = np.zeros(P.shape[:-1], F)
    for i in range(6):
        d = r.normal(size=3); d /= np.linalg.norm(d); f = s * (1 + i * 0.55)
        o += np.sin((P @ d.astype(F)) * f + r.rand() * 6.28) / (1 + i * 0.5)
    return o / 3.0
def bumpy(p, amp, s, seed=0): return Prim(lambda P: p(P) + amp * noise(P, s, seed), p.lo - amp, p.hi + amp)

class Part:
    def __init__(s, color, gloss=0.5, emit=0.0, res=None, tris=None):
        s.color = hexc(color) if isinstance(color, str) else color; s.gloss, s.emit, s.res, s.tris, s.ops = gloss, emit, res, tris, []
    def add(s, p, k=0.0): s.ops.append(('a', p, k)); return s
    def sub(s, p, k=0.0): s.ops.append(('s', p, k)); return s
    def __call__(s, P):
        d = None
        for t, p, k in s.ops:
            q = p(P)
            d = q if d is None else (smin(d, q, k) if t == 'a' else -smin(-d, q, k))
        return d
    def bounds(s):
        a = [p for t, p, _ in s.ops if t == 'a']; return np.min([p.lo for p in a], 0), np.max([p.hi for p in a], 0)

class Model:
    def __init__(s, name, res=0.02, tris=3000, ao=0.25, ao_str=1.0, floor=None):
        s.name, s.res, s.tris, s.ao, s.ao_str, s.floor, s.parts = name, res, tris, ao, ao_str, floor, []
    def part(s, color, *prims, k=0.0, **kw):
        p = Part(color, **kw)
        for q in prims: p.add(q, k)
        s.parts.append(p); return p
    def field(s, P):
        d = s.parts[0](P)
        for p in s.parts[1:]: d = np.minimum(d, p(P))
        return d
    def build(s, skin=None):
        out = dict(v=[], n=[], c=[], uv=[], i=[]); base = 0
        near = [(p, *p.bounds()) for p in s.parts]
        for p in s.parts:
            r = p.res or s.res; lo, hi = p.bounds(); lo = lo - r * 3; hi = hi + r * 3
            ax = [np.arange(lo[i], hi[i] + r, r, F) for i in range(3)]
            n = [len(a) for a in ax]; D = np.empty(n, F)
            for x0 in range(0, n[0], 24):
                G = np.stack(np.meshgrid(ax[0][x0:x0 + 24], ax[1], ax[2], indexing='ij'), -1); D[x0:x0 + 24] = p(G)
            if D.min() > 0 or D.max() < 0: print('vacio', s.name); continue
            v, f, _, _ = marching_cubes(D, 0.0, spacing=(r,) * 3); v = (v + lo).astype(F)
            tgt = p.tris or max(60, int(s.tris * 1.0))
            if len(f) > tgt: v, f = fast_simplification.simplify(v, f.astype(np.int32), target_count=tgt, agg=4)
            v = v.astype(F); e = r * 0.5; g = np.zeros_like(v)
            for a in range(3):
                o = np.zeros(3, F); o[a] = e; g[:, a] = p(v + o) - p(v - o)
            nrm = g / (_len(g)[:, None] + 1e-9)
            fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
            if (fn * nrm[f[:, 0]]).sum() < 0: f = f[:, ::-1]
            occ = np.zeros(len(v), F)
            for j in range(1, 6):
                h = s.ao * j / 5; Q = v + nrm * h; d = None
                for q, ql, qh in near:
                    if (ql > v.max(0) + s.ao).any() or (qh < v.min(0) - s.ao).any(): continue
                    dd = q(Q); d = dd if d is None else np.minimum(d, dd)
                if s.floor is not None: d = np.minimum(d, Q[:, 1] - s.floor)
                occ += np.maximum(h - d, 0) / h / j
            ao = np.clip(1 - s.ao_str * occ / 2.0, 0.15, 1)
            col = p.color(v) if callable(p.color) else np.broadcast_to(p.color, v.shape)
            c = np.concatenate([np.clip(col, 0, 1), ao[:, None]], 1)
            out['v'].append(v); out['n'].append(nrm); out['c'].append(c); out['i'].append(f[:, ::-1] + base)  # Godot: horario
            out['uv'].append(np.broadcast_to(V((p.gloss, p.emit)), (len(v), 2))); base += len(v)
        return {k: np.concatenate(a) for k, a in out.items()}

def save(name, d, outdir, bones=None):
    w = {'verts': len(d['v']), 'idx': int(d['i'].size), 'skin': bones is not None}
    with open(os.path.join(outdir, name + '.bin'), 'wb') as fh:
        h = json.dumps(w).encode(); fh.write(struct.pack('<I', len(h))); fh.write(h)
        fh.write(d['v'].astype('<f4').tobytes()); fh.write(d['n'].astype('<f4').tobytes()); fh.write(d['c'].astype('<f4').tobytes()); fh.write(d['uv'].astype('<f4').tobytes()); fh.write(d['i'].astype('<i4').tobytes())
        if bones is not None: fh.write(bones[0].astype('<i4').tobytes()); fh.write(bones[1].astype('<f4').tobytes())
    return w
def smoothstep(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (b - a) * t[..., None]
