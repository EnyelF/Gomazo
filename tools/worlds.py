from sdf import *
def wedge(r0, r1, h, ang, y=0, rnd=.08):
    """sector de anillo centrado en +X, abertura ang (grados)"""
    a = np.radians(ang) / 2; n1 = V((-np.sin(a), 0, np.cos(a)))
    def f(P):
        r = np.sqrt(P[..., 0] ** 2 + P[..., 2] ** 2); q = P.copy(); q[..., 2] = np.abs(q[..., 2]); s = q @ n1
        d = np.maximum(np.maximum(r - r1, r0 - r), np.maximum(s, np.abs(P[..., 1] - y) - h)) + rnd; return d - rnd * 1.0 + 0 * r
    return Prim(f, (0, y - h, -r1 * np.sin(a) - .1), (r1, y + h, r1 * np.sin(a) + .1))
def hexa(R, h, rnd=.05):
    def f(P):
        x, z = np.abs(P[..., 0]), np.abs(P[..., 2]); d = np.maximum(x * .8660254 + z * .5, z) - R + rnd; dy = np.abs(P[..., 1]) - h + rnd
        return np.sqrt(np.maximum(d, 0) ** 2 + np.maximum(dy, 0) ** 2) + np.minimum(np.maximum(d, dy), 0) - rnd
    return Prim(f, (-R * 1.2, -h, -R * 1.2), (R * 1.2, h, R * 1.2))
def rockcol(base, top, y0, y1, seed=1):
    a, b = hexc(base), hexc(top)
    def f(v): n = noise(v, 3.0, seed) * .25; return np.clip(mix(np.tile(a, (len(v), 1)), b, smoothstep(y0, y1, v[:, 1] + n * .3)) * (1 + n[:, None] * .25), 0, 1)
    return f
def models():
    A = []
    def M(n, **k): k.setdefault('res', .06); k.setdefault('tris', 3000); k.setdefault('ao', .5); m = Model(n, **k); A.append(m); return m
    # ---- volcan
    roca = rockcol('#3A2430', '#7E5A56', -.35, -.02)
    m = M('vol_centro', res=.07, tris=6000); m.part(roca, bumpy(cyl((0, -.62, 0), 2.6, .62, .15, 3.55), .06, 2.6, 2), gloss=.15)
    m = M('vol_cuna', res=.06, tris=2600); m.part(roca, bumpy(wedge(3.62, 6.9, .42, 43, -.42), .05, 2.8, 7), gloss=.15); m.part('#FF7A1A', *[ellipsoid((x, -.84, z), (.5, .10, .35)) for x, z in ((4.3, .4), (5.5, -.8), (6.0, .9))], emit=1.6)
    def volc(v): 
        r = np.sqrt(v[:, 0] ** 2 + v[:, 2] ** 2); c = rockcol('#5B3440', '#8E5B55', 0, 11, 3)(v); a = np.arctan2(v[:, 0], v[:, 2]); s = np.abs(np.sin(a * 2.5 + np.sin(v[:, 1] * .9) * .35)); return mix(c, hexc('#FF6A12'), (1 - smoothstep(.06, .13, s)) * smoothstep(1.5, 5, v[:, 1]))
    m = M('vol_monte', res=.32, tris=5000, ao=2.0); m.part(volc, cut(bumpy(cyl((0, 5.0, 0), 11, 5.6, .5, 2.6), .35, .7, 9), ellipsoid((0, 11.0, 0), (2.0, 2.4, 2.0)), .4), gloss=.1); m.part('#FFC02E', ellipsoid((0, 9.6, 0), (2.1, .5, 2.1)), emit=2.2)
    m.part('#241620', mirx(rot(ellipsoid((1.55, 7.0, 4.7), (.62, .78, .3)), (1.55, 7, 4.7), x=-35)), gloss=.8); m.part('#FFD42E', mirx(rot(ellipsoid((1.5, 6.95, 4.95), (.26, .34, .2)), (1.5, 7, 4.7), x=-35)), emit=1.8); m.part('#3A2430', mirx(rot(capsule((.75, 7.7, 4.75), (2.35, 8.35, 4.0), .28), (1.5, 8, 4.7), z=0)), gloss=.1); m.part('#FF6A12', rot(torus((0, 4.6, 6.1), 1.0, .3, 2), (0, 4.6, 6.1), x=-35), emit=1.4)
    m = M('vol_pico', res=.12, tris=1500, ao=1); m.part(roca, bumpy(cyl((0, 1.6, 0), 1.5, 2.2, .2, .35), .16, 1.6, 4), bumpy(cyl((1.3, .8, .4), 1.0, 1.4, .2, .25), .12, 1.9, 5), k=.4, gloss=.1)
    # ---- balsa
    for k in range(2):
        m = M('balsa_%d' % k, res=.045, tris=3400, ao=.35); r = np.random.RandomState(k + 3); cols = ['#C98F55', '#B67A42', '#D6A066', '#BD8449']
        for i in range(4): z = -.9 + i * .6; j = r.rand() * .1; m.part(cols[(i + k) % 4], capsule((-1.12 + j, -.27, z), (1.12 - j * .5, -.27, z), .285), gloss=.2, tris=800)
        m.part('#F0E2BC', *[torus((x, -.27, z), .295, .035, 0) for x in (-.72, .72) for z in (-.9, -.3, .3, .9)], gloss=.15, tris=2200)
    top = hexc('#2C5FA8'); bel = hexc('#EAF3FF')
    def whale(v): t = smoothstep(.0, .25, v[:, 2] - .15 + .12 * np.sin(v[:, 1] * 1.4)); return mix(np.tile(top, (len(v), 1)), bel, t)
    hull = lambda: union(ellipsoid((0, 1.6, 0), (2.45, 4.4, 2.25)), capsule((0, -2.0, 0), (0, -6.2, -1.0), 1.55, .42), k=1.4)
    mouth = ellipsoid((0, 2.9, .2), (1.86, 2.62, 1.62)); split = lambda s: box((0, 2.6, .35 + s * 3.0), (4, 3.6, 3.0), .02)
    m = M('ballena', res=.085, tris=16000, ao=1.2); m.part(whale, *[hull()], gloss=.6); p = A[-1].parts[-1]
    p.sub(mouth, .1); p.sub(box((0, 4.6, 3.35), (4, 4.8, 3.0), .02), .1)
    p.add(rot(ellipsoid((1.0, -6.7, -1.1), (1.25, .30, .55)), (0, -6.5, -1), z=-22), .4); p.add(rot(ellipsoid((-1.0, -6.7, -1.1), (1.25, .30, .55)), (0, -6.5, -1), z=22), .4); p.add(mirx(rot(ellipsoid((2.7, -1.2, .3), (1.25, .55, .22)), (2, -1, .3), z=-38)), .3)
    m.part('#C2435F', cut(ellipsoid((0, 2.9, .2), (1.98, 2.74, 1.74)), union(ellipsoid((0, 2.9, .22), (1.78, 2.52, 1.54)), box((0, 4.6, 3.35), (4, 5.4, 3.0), .02))), gloss=.8); m.part('#FFFFFF', mirx(sphere((2.22, 1.9, -.40), .42)), gloss=.9); m.part('#120A18', mirx(sphere((2.46, 1.98, -.30), .27)), gloss=.95)
    m = M('ballena_q', res=.085, tris=8000, ao=1.0)  # mandibula, bisagra en (0,0.2,0.6)
    j = m.part(lambda v: mix(np.tile(bel, (len(v), 1)), hexc('#B9CFE8'), (1 - smoothstep(.10, .22, np.abs(np.sin(v[:, 0] * 4.6)))) * smoothstep(1.0, 1.35, v[:, 2])), inter(hull(), box((0, 2.9, 3.40), (4, 3.3, 3.0), .02), .1), gloss=.6); j.sub(mouth, .1); dy = [.7, 1.5, 2.3, 3.1, 3.9, 4.6]
    m.part('#FFFBEA', *[mirx(capsule((2.45 * (1 - ((y - 1.6) / 4.4) ** 2 - .035) ** .5 - .34, y, .55), (2.45 * (1 - ((y - 1.6) / 4.4) ** 2 - .035) ** .5 - .46, y, .06), .17, .04)) for y in dy], gloss=.8)
    m.part('#E8607A', inter(ellipsoid((0, 1.9, .55), (1.45, 2.1, .75)), box((0, 1.9, .95), (3, 2.4, .5), .05), .1), gloss=.9)
    m = M('mastil', res=.05, tris=1800, ao=.4); m.part('#A8672F', capsule((0, -.1, 0), (0, 3.9, 0), .11, .08)); m.part('#FFF3D6', cut(ellipsoid((.95, 2.7, -.25), (1.0, 1.05, .42)), ellipsoid((.95, 2.7, -.42), (1.05, 1.1, .42)), .02), gloss=.1); m.part('#E8301F', ellipsoid((.95, 2.75, .14), (.34, .34, .06))); m.part('#A8672F', capsule((-.05, 3.65, 0), (1.95, 3.65, 0), .06))
    # ---- tocadiscos
    m = M('brazo', res=.05, tris=3000, ao=.4)  # pivote en origen, aguja hacia +Z a 8.6
    m.part('#D7DEEA', path([(0, 2.0, 0), (0, 2.0, 5.2), (.55, 1.95, 7.2)], [.17, .15, .13], k=.05), cyl((0, 1.1, 0), .55, 1.1, .08), sphere((0, 2.0, 0), .42), k=.12, gloss=.95); m.part('#3B2A55', cyl((0, 1.95, -.95), .5, .32, .08)); m.part('#E8301F', rot(box((.75, 1.15, 7.75), (.52, .62, .95), .14), (.75, 1.2, 7.7), y=14), gloss=.8); m.part('#FFF3D6', rot(box((.75, 1.55, 7.2), (.54, .10, .30), .05), (.75, 1.2, 7.7), y=14)); m.part('#C9D3E6', rot(cyl((.85, .3, 8.2), .04, .3, .02, .16), (.85, .5, 8.2), x=-12), gloss=.95)
    m = M('deck', res=.18, tris=6000, ao=1.2); m.part('#3A2A66', box((1.4, -2.7, 0), (11.6, 1.5, 9.2), .5), gloss=.5); m.part('#C9D3E6', cyl((0, -1.05, 0), 7.5, .28, .1), gloss=.95); m.part('#FF9A1F', cyl((-7.9, -.98, 7.0), .85, .28, .1), gloss=.8); m.part('#16D9A0', cyl((10.6, -1.0, 7.2), .65, .3, .1), emit=.4); m.part('#1C1436', box((10.6, -1.12, 2.3), (.45, .12, 2.9), .08)); m.part('#FFF3D6', box((10.6, -.95, 2.9), (.75, .22, .35), .1))
    m = M('parlante', res=.14, tris=3000, ao=.9); m.part('#2A1D4D', box((0, 2.6, 0), (1.7, 2.7, 1.2), .2)); m.part('#FF4D8D', torus((0, 1.7, 1.2), 1.1, .12, 2), torus((0, 4.1, 1.2), .6, .10, 2), gloss=.8, emit=.4); m.part('#120A24', ellipsoid((0, 1.7, 1.15), (1.05, 1.05, .2)), ellipsoid((0, 4.1, 1.15), (.55, .55, .15)), gloss=.6); m.part('#5A4A8A', sphere((0, 1.7, 1.25), .4), sphere((0, 4.1, 1.22), .2), gloss=.8)
    # ---- sushi
    m = M('sushi_base', res=.10, tris=5000, ao=.8); m.part('#D9A15A', box((0, -.42, 0), (7.4, .42, .92), .08), gloss=.4); m.part('#8A3B2A', box((0, -1.15, 0), (7.2, .55, 4.35), .15), gloss=.5); m.part('#5E2418', *[box((0, -.62, s * 4.52), (7.4, .42, .14), .06) for s in (-1, 1)], gloss=.5); m.part('#C9D3E6', *[rot(cyl((x, -.62, s * 2.68), .40, 1.72, .05), (x, -.62, s * 2.68), x=90) for x in (-7.15, 7.15) for s in (-1, 1)], gloss=.9)
    plate = lambda c: (cut(cyl((0, .07, 0), .42, .07, .03, .66), ellipsoid((0, .22, 0), (.6, .14, .6)), .02), c)
    def P(n, c): m = M(n, res=.03, tris=1200, ao=.2); p, c = plate(c); m.part(c, p, gloss=.9); return m
    rice = lambda c, r: bumpy(ellipsoid(c, r), .018, 26, 3)
    m = P('su_nigiri', '#4FB3FF'); m.part('#FFFDF4', rice((0, .27, 0), (.42, .16, .24)), gloss=.3); m.part(lambda v: mix(np.tile(hexc('#FF7F50'), (len(v), 1)), hexc('#FFD0B0'), 1 - smoothstep(.1, .3, np.abs(np.sin(v[:, 0] * 11 + v[:, 2] * 5)))), rot(ellipsoid((0, .42, 0), (.52, .10, .28)), (0, .4, 0), z=2), gloss=.8)
    m = P('su_maki', '#E3263A'); m.part('#1F3B2C', cyl((0, .36, 0), .34, .22, .03), gloss=.4); m.part('#FFFDF4', bumpy(cyl((0, .38, 0), .29, .225, .03), .012, 30, 2), gloss=.3); m.part('#FF7F50', cyl((.02, .42, .02), .12, .20, .03)); m.part('#8FD44A', cyl((-.10, .42, -.05), .07, .20, .03))
    m = P('su_onigiri', '#FFD42E'); m.part('#FFFDF4', bumpy(union(capsule((-.22, .30, 0), (.22, .30, 0), .17), sphere((0, .62, 0), .15), k=.45), .015, 28, 4), k=0, gloss=.3); m.part('#1F3B2C', box((0, .24, 0), (.14, .14, .20), .02), gloss=.4); m.part('#1B1218', mirx(sphere((.09, .48, .155), .026))); m.part('#FF8FA8', mirx(ellipsoid((.17, .42, .15), (.035, .02, .02))))
    m = M('palillo', res=.05, tris=1200, ao=.3); m.part('#B8322A', capsule((0, 0, 0), (0, 9, 0), .11, .24), gloss=.85); m.part('#FFD42E', cyl((0, 6.0, 0), .235, .10, .03), cyl((0, 6.5, 0), .24, .10, .03), gloss=.9)
    m = M('cuchilla', res=.06, tris=2000, ao=.4); m.part('#DDE6F2', cut(box((0, 1.25, 0), (.10, 1.25, 2.1), .04), cyl((0, 0, 0), .01, .01, .001)), gloss=.98); m.part('#7A4A22', capsule((0, 2.1, -2.2), (0, 2.1, -4.0), .22), gloss=.5); m.part('#C9D3E6', *[rot(cyl((0, 2.1, z), .07, .25, .01), (0, 2.1, z), z=90) for z in (-2.6, -3.3)], gloss=.9)
    m = M('gato', res=.09, tris=4000, ao=.7); m.part('#FFFDF4', ellipsoid((0, 1.5, 0), (1.35, 1.6, 1.1)), ellipsoid((0, 3.5, .05), (1.25, 1.05, 1.0)), mirx(rot(cyl((.75, 4.55, 0), .42, .42, .08, .05), (.75, 4.3, 0), z=-18)), path([(-1.1, 2.2, .3), (-1.75, 3.1, .5), (-1.6, 4.2, .6)], [.38, .34, .40]), mirx(ellipsoid((.7, .3, .7), (.5, .3, .6))), k=.2, gloss=.7); m.part('#E8301F', torus((0, 2.55, 0), 1.0, .13), mirx(ellipsoid((.78, 4.62, .16), (.16, .24, .08)))); m.part('#FFD42E', sphere((0, 2.45, 1.05), .24), ellipsoid((.35, 1.35, 1.05), (.5, .7, .14)), gloss=.95); m.part('#1B1218', mirx(ellipsoid((.5, 3.6, .92), (.12, .17, .08))), ellipsoid((0, 3.35, 1.05), (.1, .07, .06)))
    # ---- hielo
    m = M('hex', res=.05, tris=900, ao=.35); m.part(lambda v: mix(np.tile(hexc('#4FA6DC'), (len(v), 1)), hexc('#C4E4F4'), smoothstep(-.30, -.06, v[:, 1] + noise(v, 5, 2) * .05)), bumpy(hexa(.80, .33, .07), .02, 4, 6), gloss=.85)
    m = M('pinguino', res=.035, tris=1800, ao=.25); m.part('#23283C', ellipsoid((0, .30, 0), (.40, .32, .62)), sphere((0, .42, .62), .27), mirx(rot(ellipsoid((.46, .28, 0), (.20, .05, .13)), (.4, .3, 0), y=30)), k=.12, gloss=.7); m.part('#FFFFFF', ellipsoid((0, .20, .06), (.34, .24, .56)), mirx(ellipsoid((.10, .43, .80), (.10, .11, .08))), k=.05, gloss=.6); m.part('#FF9A1F', rot(cyl((0, .36, .95), .075, .10, .01, .015), (0, .36, .92), x=90), mirx(ellipsoid((.18, .16, -.66), (.13, .05, .16)))); m.part('#0C0A14', mirx(sphere((.105, .47, .865), .04)), gloss=.95)
    m = M('iceberg', res=.30, tris=2600, ao=1.8); m.part(rockcol('#7CC4EC', '#FFFFFF', -1, 4, 3), bumpy(cyl((0, 1.5, 0), 4.2, 3.2, .4, .6), .4, .8, 3), bumpy(cyl((3.0, .4, 1.2), 2.6, 2.0, .3, .4), .3, 1.0, 5), k=.6, gloss=.7)
    # ---- granja
    def isla(v): c = np.tile(hexc('#7A5236'), (len(v), 1)); n = noise(v, 1.6, 3); c = mix(c, hexc('#5C3B28'), smoothstep(-.1, .3, noise(v * V((1, 3, 1)), 2.0, 8))); g = mix(np.tile(hexc('#6CC24A'), (len(v), 1)), hexc('#58AE3E'), smoothstep(0, .25, n)); t = smoothstep(-.38, -.30, v[:, 1] + n * .10); return c * (1 - t[:, None]) + g * t[:, None]
    rbox = lambda y, h, x, z, r: Prim(lambda P: np.maximum(_l2(np.maximum(np.abs(P[..., [0, 2]]) - V((x - r, z - r)), 0)) - r, np.abs(P[..., 1] - y) - h), (-x, y - h, -z), (x, y + h, z))
    _l2 = lambda a: np.sqrt((a * a).sum(-1))
    m = M('isla', res=.12, tris=9000, ao=1.0); m.part(isla, rbox(-.45, .45, 7.2, 4.7, 1.4), bumpy(ellipsoid((0, -2.0, 0), (6.2, 1.5, 3.9)), .35, 1.0, 4), k=.5, gloss=.1)
    m = M('granero', res=.09, tris=4500, ao=.8); roof = lambda s, o=0: Prim(lambda P: np.maximum(np.maximum(np.abs(P[..., 0]) * .72 + (P[..., 1] - 3.0) * .70 - 1.35 - o, np.abs(P[..., 2]) - s), 1.9 - P[..., 1]), (-3.6, 1.9, -s), (3.6, 5.2, s))
    m.part('#C7362B', box((0, 1.1, 0), (2.0, 1.2, 1.4), .05), roof(1.38, -.18), gloss=.2); m.part('#5B4A5E', cut(roof(1.65, .06), roof(2.2, -.17)), gloss=.3); m.part('#FFF3D6', cut(box((0, .85, 1.42), (.85, .95, .07), .02), box((0, .85, 1.42), (.72, .82, .3), .0)), rot(box((0, .85, 1.43), (.07, 1.1, .05), .01), (0, .85, 1.43), z=41), rot(box((0, .85, 1.43), (.07, 1.1, .05), .01), (0, .85, 1.43), z=-41), torus((0, 2.75, 1.42), .33, .07, 2))
    m = M('fardo', res=.04, tris=900, ao=.3); m.part(lambda v: np.clip(np.tile(hexc('#E8C04E'), (len(v), 1)) * (1 + .16 * noise(v, 22, 4)[:, None]), 0, 1), bumpy(rot(cyl((0, 0, 0), .55, .42, .06), z=90), .02, 14, 2), gloss=.1); m.part('#B5832E', torus((.2, 0, 0), .56, .025, 0), torus((-.2, 0, 0), .56, .025, 0))
    m = M('vaca', res=.035, tris=2600, ao=.3); spots = lambda v: mix(np.tile(hexc('#FFFFFF'), (len(v), 1)), hexc('#2B2430'), smoothstep(.12, .18, noise(v, 6.5, 11)))
    m.part(spots, ellipsoid((0, .05, 0), (.34, .33, .55)), ellipsoid((0, .34, .55), (.21, .22, .24)), *[capsule((x, -.1, z), (x, -.46, z), .10, .09) for x in (-.18, .18) for z in (-.34, .34)], path([(0, .2, -.52), (0, .1, -.68), (.04, -.12, -.72)], [.04, .03, .05]), mirx(rot(ellipsoid((.27, .44, .5), (.12, .05, .07)), (.2, .44, .5), z=-15)), k=.08, gloss=.6); m.part('#FFB3C2', ellipsoid((0, .25, .72), (.17, .12, .12)), ellipsoid((0, -.24, -.12), (.14, .10, .16)), gloss=.6); m.part('#E9DDC2', mirx(path([(.10, .53, .5), (.19, .63, .5), (.17, .72, .52)], [.045, .035, .012]))); m.part('#140C18', mirx(sphere((.12, .42, .73), .038)), mirx(sphere((.06, .27, .835), .022)), gloss=.9)
    m = M('ovni', res=.08, tris=4500, ao=.7); m.part('#C9D3E6', ellipsoid((0, 0, 0), (2.5, .42, 2.5)), cyl((0, -.35, 0), .95, .2, .08, 1.3), k=.2, gloss=.95); m.part('#8CFF7A', cut(ellipsoid((0, .25, 0), (1.15, 1.0, 1.15)), box((0, -.6, 0), (3, .75, 3), .01)), gloss=1.0, emit=.35); m.part('#FFD42E', *[sphere((np.cos(a) * 2.0, .14, np.sin(a) * 2.0), .24) for a in np.arange(0, 6.28, .785)], emit=1.5); m.part('#6CFF5A', cyl((0, -.56, 0), .8, .05, .02), emit=2.0)
    m = M('valla', res=.035, tris=1100, ao=.25); m.part('#FFF6E6', *[box((x, .32, 0), (.07, .40, .05), .02) for x in (-.8, 0, .8)], box((0, .45, .0), (1.2, .065, .035), .02), box((0, .18, 0), (1.2, .065, .035), .02), gloss=.3)
    m = M('arbol', res=.10, tris=2200, ao=.9); m.part('#8A5A36', path([(0, -.2, 0), (.1, 1.2, 0), (0, 2.0, 0)], [.34, .24, .2], k=.1)); m.part('#4FAE4A', sphere((0, 2.9, 0), 1.1), sphere((.8, 2.5, .3), .75), sphere((-.75, 2.55, -.1), .8), sphere((.1, 3.7, -.2), .75), k=.35, gloss=.15); m.part('#FF4D4D', *[sphere(p, .13) for p in ((.55, 3.0, .95), (-.5, 2.6, .85), (.05, 3.6, .7), (-.9, 3.1, .55), (1.1, 2.7, .85))], gloss=.8)
    # ---- pinball
    m = M('bumper', res=.045, tris=3200, ao=.4); m.part('#FFF3D6', cyl((0, .30, 0), .78, .30, .06, .70), gloss=.7); m.part('#FF3D7F', torus((0, .32, 0), .80, .14), gloss=.8, emit=.5); m.part('#FFD42E', cyl((0, .70, 0), .92, .14, .10, .80), gloss=.9, emit=.35); m.part('#7A3FE6', rot(star((0, 0, .86), .52, .25, .05), (0, 0, 0), x=-90), emit=.7)
    m = M('flipper', res=.045, tris=1500, ao=.35); m.part('#FF3D3D', capsule((0, .28, 0), (2.1, .28, 0), .36, .22), k=0, gloss=.85, emit=.15); m.part('#FFF3D6', cyl((0, .45, 0), .22, .22, .05), capsule((.45, .52, 0), (1.7, .47, 0), .10, .06), gloss=.8)
    m = M('sling', res=.05, tris=1600, ao=.35); m.part('#19C7B7', union(capsule((0, .25, -1.3), (0, .25, .8), .2), capsule((0, .25, .8), (1.15, .25, 1.5), .2), capsule((1.15, .25, 1.5), (0, .25, -1.3), .2)), gloss=.8, emit=.3); m.part('#0B4F63', Prim(lambda P: np.maximum(np.maximum(-P[..., 0], np.maximum((P[..., 0] * 2.8 - (P[..., 2] + 1.3) * 1.15) / 3.03, (P[..., 2] - .8 - P[..., 0] * .61) / 1.17)), np.abs(P[..., 1] - .22) - .2), (0, 0, -1.3), (1.2, .45, 1.5)), gloss=.6)
    # ---- torre de pastel (modo escalada): capas redondas que el juego aplasta a lo profundo; el origen es el piso de cada capa
    def glasa(R, seed, lo=.45, hi=1.35, n=30):
        r = np.random.RandomState(seed); q = [cyl((0, -.13, 0), R + .13, .13, .11)]
        for i in range(n):
            a = 2 * np.pi * (i + r.uniform(-.25, .25)) / n; L = r.uniform(lo, hi); w = r.uniform(.17, .30); x, z = np.sin(a) * (R + .01), np.cos(a) * (R + .01); q += [capsule((x, -.14, z), (x, -L, z), w, w * .92), sphere((x, -L - .02, z), w * 1.12)]
        return q
    def franja(p, f, e=.012): return Prim(lambda P: np.maximum(p(P) - e, f(P)), p.lo - e, p.hi + e)   # dibujo en relieve: borde nítido con pocos triángulos
    def capa(n, R, H, col, veta, glas, perla, seed):
        m = M(n, res=.085, tris=9000, ao=.6)
        m.part(col, cyl((0, -H / 2 - .06, 0), R, H / 2 - .02, .08), gloss=.12, tris=2400); m.part(veta, bumpy(cyl((0, -H * .56, 0), R + .03, .13, .06), .03, 2.2, seed), gloss=.4, tris=3600)
        m.part(glas, *glasa(R, seed, n=int(R * 4.6)), k=.16, gloss=.8, tris=11000)
        k = int(R * 5.2); m.part(perla, *[sphere((np.sin(2 * np.pi * i / k) * (R + .10), -H + .12, np.cos(2 * np.pi * i / k) * (R + .10)), .20) for i in range(k)], gloss=.75, tris=5000)
    capa('torta_1', 6.6, 3.2, '#D93F6C', '#FFC9A0', '#F7DDB0', '#FFF3DC', 3); capa('torta_2', 4.7, 3.2, '#17A08E', '#F7E3A8', '#FF8FBE', '#FFE3EE', 8); capa('torta_3', 2.9, 3.0, '#F59A1C', '#FFEBC0', '#9A4DE0', '#FFE9C0', 5)
    m = M('torta_0', res=.14, tris=3600, ao=1.0); m.part('#8FD6F2', cyl((0, -.42, 0), 8.6, .42, .16), gloss=.6); m.part('#FFF8EA', torus((0, -.14, 0), 8.58, .20), gloss=.9); m.part('#FFD42E', torus((0, -.72, 0), 8.5, .13), gloss=.9, emit=.1)
    m.part('#FFF8EA', cyl((0, -1.5, 0), 5.4, .8, .3, 8.0), k=.4, gloss=.85); m.part('#FF8CB8', cyl((0, -3.6, 0), 1.7, 1.8, .3, 3.6), torus((0, -2.6, 0), 2.6, .4), k=.4, gloss=.85); m.part('#FFF8EA', cyl((0, -6.2, 0), 6.4, 1.0, .4, 2.4), gloss=.85)
    m = M('agarre', res=.022, tris=260, ao=.15); m.part('#FFFFFF', cut(ellipsoid((0, 0, 0), (.21, .18, .17)), box((0, 0, -.6), (.6, .6, .56), .01), .02), gloss=.95)
    def helice(p, w=1.1): return franja(p, lambda P: (np.abs((P[..., 1] / w + np.arctan2(P[..., 0], P[..., 2]) / (2 * np.pi)) % 1.0 - .5) - .25) * w * .6)
    m = M('baston', res=.045, tris=3000, ao=.3); m.part('#FFF6EC', capsule((0, -.3, 0), (0, 6.36, 0), .26), gloss=.95, tris=900); m.part('#F0223F', helice(capsule((0, -.3, 0), (0, 6.36, 0), .26)), gloss=.95, tris=4200); m.part('#FFD42E', torus((0, .1, 0), .30, .12), torus((0, 6.1, 0), .28, .09), gloss=.8)
    r_ = np.random.RandomState(4); m = M('galleta', res=.04, tris=3200, ao=.35); m.part(lambda v: np.clip(np.tile(hexc('#D99A4E'), (len(v), 1)) * (1 + .28 * noise(v, 5, 2)[:, None]), 0, 1), bumpy(cyl((0, -.15, 0), 1.0, .15, .11), .03, 3.4, 6), gloss=.2); m.part('#4A2716', *[ellipsoid((np.cos(a) * q, .0, np.sin(a) * q), (.12, .06, .12)) for a, q in zip(r_.uniform(0, 6.28, 13), np.sqrt(r_.uniform(.02, .72, 13)))], gloss=.7)
    m = M('gelatina', res=.035, tris=3000, ao=.3); g = [cyl((0, .22, 0), .80, .22, .12, .62)] + [capsule((np.cos(i * np.pi / 5) * .76, .06, np.sin(i * np.pi / 5) * .76), (np.cos(i * np.pi / 5) * .58, .40, np.sin(i * np.pi / 5) * .58), .16, .13) for i in range(10)]; m.part('#FF3355', *g, k=.05, gloss=1.0, emit=.22); m.part('#FFF8EA', ellipsoid((0, .47, 0), (.30, .13, .30)), sphere((0, .62, 0), .13), k=.08, gloss=.6)
    def giro(P): r = np.sqrt(P[..., 0] ** 2 + P[..., 1] ** 2); return (np.abs((np.arctan2(P[..., 1], P[..., 0]) / (2 * np.pi) * 5 + r * 1.6) % 1.0 - .5) - .25) * (r + .05) * 1.1
    m = M('dulce', res=.028, tris=2400, ao=.3); m.part('#FFE3EC', ellipsoid((0, 0, 0), (.56, .52, .46)), gloss=1.0); m.part('#FF2E63', franja(ellipsoid((0, 0, 0), (.56, .52, .46)), giro, .020), gloss=1.0, tris=5200, res=.018)
    for sx in (-1, 1): m.part('#FFD42E', union(*[rot(capsule((sx * .50, 0, 0), (sx * 1.02, 0, 0), .06, .17), (sx * .50, 0, 0), z=q) for q in (-34, -17, 0, 17, 34)], *[rot(capsule((sx * .50, 0, 0), (sx * .98, 0, 0), .05, .13), (sx * .50, 0, 0), y=q) for q in (-22, 22)], k=.05), gloss=.9, emit=.10); m.part('#FF2E63', rot(torus((sx * .55, 0, 0), .12, .05, 0), (0, 0, 0)), gloss=.8)
    m = M('ala', res=.025, tris=1400, ao=.2); m.part('#FFFFFF', *[rot(ellipsoid((.10 + .11 * i, .34 - .05 * i, 0), (.13, .36 - .04 * i, .05)), (0, 0, 0), z=-18 - 24 * i) for i in range(4)], k=.05, gloss=.5, emit=.12)
    m = M('vela', res=.03, tris=1800, ao=.3); m.part('#FFF6EC', capsule((0, 0, 0), (0, 1.25, 0), .12), gloss=.8, tris=500); m.part('#F0223F', helice(capsule((0, 0, 0), (0, 1.25, 0), .12), .42), gloss=.8); m.part('#FFB02E', ellipsoid((0, 1.62, 0), (.12, .24, .12)), emit=2.4); m.part('#FFF3C0', ellipsoid((0, 1.55, 0), (.065, .13, .065)), emit=2.4)
    def espiral(P): x, y = P[..., 0], P[..., 1] - 5.2; return (np.abs((np.arctan2(y, x) / (2 * np.pi) + np.sqrt(x * x + y * y) * .62) % 1.0 - .5) - .25) * 1.3
    m = M('paleta', res=.10, tris=5000, ao=.8); m.part('#FFF8EA', capsule((0, -5, 0), (0, 4, 0), .20), gloss=.5, res=.05, tris=700); m.part('#F2DDB4', rot(cyl((0, 5.2, 0), 2.3, .34, .28), (0, 5.2, 0), x=90), gloss=.9, tris=1600); m.part('#E8407E', franja(rot(cyl((0, 5.2, 0), 2.3, .34, .28), (0, 5.2, 0), x=90), espiral, .03), gloss=.9, res=.07, tris=5200)
    m = M('algodon', res=.16, tris=3400, ao=1.4); m.part(rockcol('#D9609F', '#FFB3D6', -1.6, 2.0, 2), *[bumpy(sphere(c, q), .10, 1.4, 3) for c, q in (((0, 0, 0), 1.9), ((1.9, -.3, .2), 1.4), ((-1.9, -.4, 0), 1.5), ((.8, 1.2, -.2), 1.3), ((-.8, 1.0, .3), 1.2), ((3.1, -.8, 0), .9), ((-3.1, -.8, .2), .95))], k=.5, gloss=.1)
    m = M('chicle', res=.05, tris=1500, ao=.2); m.part('#FFFFFF', sphere((0, 0, 0), .55), gloss=1.0); m.part('#FFFFFF', ellipsoid((-.18, .30, .36), (.13, .09, .06)), gloss=1.0, emit=.9)
    return A
