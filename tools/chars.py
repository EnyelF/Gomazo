from sdf import *
# ---------- esqueleto (frente = +Z). (nombre, a, b, radio de influencia)
SH = (.24, 1.03, 0); EL = (.40, .82, 0); WR = (.545, .635, 0); HA = (.585, .585, 0)
HP = (.125, .46, 0); KN = (.135, .27, .01); AN = (.14, .11, 0)
def mx(p): return (-p[0], p[1], p[2])
BONES = [('hips', (0, .50, 0), (0, .60, 0), .23), ('chest', (0, .78, 0), (0, .98, 0), .25), ('head', (0, 1.34, 0), (0, 1.42, 0), .28),
  ('uarm_l', SH, EL, .09), ('farm_l', EL, WR, .09), ('hand_l', HA, HA, .12), ('uarm_r', mx(SH), mx(EL), .09), ('farm_r', mx(EL), mx(WR), .09), ('hand_r', mx(HA), mx(HA), .12),
  ('thigh_l', HP, KN, .11), ('shin_l', KN, (.14, .08, .03), .11), ('thigh_r', mx(HP), mx(KN), .11), ('shin_r', mx(KN), (-.14, .08, .03), .11)]
PAR = {'hips': None, 'chest': 'hips', 'head': 'chest', 'uarm_l': 'chest', 'farm_l': 'uarm_l', 'hand_l': 'farm_l', 'uarm_r': 'chest', 'farm_r': 'uarm_r', 'hand_r': 'farm_r', 'thigh_l': 'hips', 'shin_l': 'thigh_l', 'thigh_r': 'hips', 'shin_r': 'thigh_r'}

def body_part(color):
    p = Part(color, gloss=.55, tris=6000)
    p.add(sphere((0, .55, 0), .225)); p.add(ellipsoid((0, .66, .03), (.255, .24, .235)), .12); p.add(capsule((0, .80, 0), (0, .96, 0), .245, .225), .14)
    p.add(ellipsoid((0, 1.38, 0), (.285, .265, .265)), .10)
    p.add(mirx(capsule(SH, EL, .088, .082)), .12); p.add(mirx(capsule(EL, WR, .082, .085)), .04); p.add(mirx(sphere(HA, .118)), .05)
    p.add(mirx(sphere((.535, .55, .085), .045)), .05)
    p.add(mirx(capsule(HP, KN, .12, .108)), .08); p.add(mirx(capsule(KN, AN, .105, .098)), .04); p.add(mirx(ellipsoid((.142, .075, .045), (.105, .075, .15))), .06)
    return p
def weights(v):
    D = np.stack([capsule(a, b, .001)(v) / r for _, a, b, r in BONES], 1); names = [b[0] for b in BONES]
    W = np.exp(-(D ** 2) * 3.2)
    arm = [i for i, n in enumerate(names) if 'arm' in n or 'hand' in n]; leg = [i for i, n in enumerate(names) if 'thigh' in n or 'shin' in n]
    side = v[:, 0]
    for i, n in enumerate(names):
        if n.endswith('_l'): W[:, i] *= smoothstep(-.02, .05, side)
        if n.endswith('_r'): W[:, i] *= smoothstep(-.02, .05, -side)
        if 'arm' in n or 'hand' in n: W[:, i] *= smoothstep(.17, .30, np.abs(side))
        if n in ('hips', 'chest', 'head'): W[:, i] *= 1 - smoothstep(.26, .36, np.abs(side)) * (v[:, 1] < 1.12)
        if n == 'head': W[:, i] *= smoothstep(1.08, 1.22, v[:, 1])
        if n == 'chest': W[:, i] *= 1 - smoothstep(1.14, 1.28, v[:, 1])
    W += 1e-9; idx = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, idx, 1); w /= w.sum(1, keepdims=True)
    return idx.astype(np.int32), w.astype(F)

# ---------- estampados del cuerpo: mismo cuerpo para todos, solo cambia el color
def pal(base, belly=None, hands=None, feet=None, fn=None):
    b = hexc(base)
    def f(v):
        c = np.tile(b, (len(v), 1)); x, y, z = v.T
        if belly:
            d = _len((v - V((0, .72, .22))) / V((.17, .27, .16))); c = mix(c, hexc(belly), 1 - smoothstep(.93, 1.05, d))
        if fn: c = fn(v, c)
        if hands: c = mix(c, hexc(hands), smoothstep(.485, .505, np.abs(x)))
        if feet: c = mix(c, hexc(feet), 1 - smoothstep(.125, .145, y))
        return c
    return f
def _len(a): return np.sqrt((a * a).sum(-1))
def f_luchador(v, c):
    x, y, z = v.T; s = 1 - smoothstep(-.01, .01, np.abs(y - .555) - .035); c = mix(c, hexc('#FFC91F'), s)
    bk = 1 - smoothstep(.055, .07, _len(np.stack([x, y - .555], 1))); return mix(c, hexc('#FFF3D6'), bk * (z > 0))
def f_dino(v, c):
    x, y, z = v.T; n = noise(v, 11, 3); return mix(c, hexc('#1E8E4A'), smoothstep(.34, .42, n) * (z < .12))
def f_pato(v, c): return c
def f_mago(v, c):
    x, y, z = v.T; s = 1 - smoothstep(.0, .012, np.abs(y - .56) - .03); c = mix(c, hexc('#FFD34D'), s); 
    st = smoothstep(.62, .70, noise(v, 16, 8)); return mix(c, hexc('#B99BFF'), st * (y < 1.1))
def f_ninja(v, c):
    x, y, z = v.T; e = 1 - smoothstep(.95, 1.03, _len(np.stack([x / .20, (y - 1.41) / .075], 1))); c = mix(c, hexc('#F6C9A0'), e * (z > .05))
    s = 1 - smoothstep(0, .012, np.abs(y - .56 + x * .12) - .035); return mix(c, hexc('#E3263A'), s)
def f_robot(v, c):
    x, y, z = v.T; l = 1 - smoothstep(0, .008, np.abs(np.abs(x) - .30 + .0) - .012); c = mix(c, hexc('#0E7C80'), l * (y < 1.1))
    l2 = 1 - smoothstep(0, .008, np.abs(y - 1.13) - .014); c = mix(c, hexc('#0E7C80'), l2)
    p = np.maximum(np.abs(x) - .115, np.abs(y - .86) - .085); c = mix(c, hexc('#143A45'), (1 - smoothstep(0, .012, p)) * (z > 0))
    for i, h in enumerate(('#FF5A4D', '#FFD34D', '#7CF27C')): c = mix(c, hexc(h), (1 - smoothstep(.018, .028, _len(np.stack([x - (i - 1) * .062, y - .885], 1)))) * (z > 0))
    b = np.maximum(np.abs(x) - .085, np.abs(y - .825) - .014); return mix(c, hexc('#7DE8FF'), (1 - smoothstep(0, .01, b)) * (z > 0))
def f_zorro(v, c):
    x, y, z = v.T; m = 1 - smoothstep(.93, 1.05, _len((v - V((0, 1.27, .2))) / V((.23, .10, .2)))); return mix(c, hexc('#FFF3E0'), m)
def f_tibu(v, c):
    x, y, z = v.T; m = 1 - smoothstep(.93, 1.05, _len((v - V((0, 1.24, .2))) / V((.22, .10, .2)))); c = mix(c, hexc('#EAF6FF'), m)
    g = 0
    for i in range(3): g = np.maximum(g, 1 - smoothstep(.0, .008, np.maximum(np.abs(z - .05 + i * .045) - .009, np.abs(y - .98) - .05)))
    return mix(c, hexc('#1B4FB0'), g * (np.abs(x) > .15))
CHARS = {
 'chile': pal('#E8301F', None, '#FFF3D6', '#2E9E3F', f_luchador), 'tiburon': pal('#2F7DF0', '#EAF6FF', None, None, f_tibu), 'pato': pal('#FFC81A', '#FFE48A', None, '#FF8A1F', f_pato),
 'dino': pal('#3FC25A', '#D9F7A8', None, None, f_dino), 'zorro': pal('#FF7A1A', '#FFF3E0', '#5A2A1A', '#5A2A1A', f_zorro), 'mago': pal('#7A3FE6', None, '#FFE0C2', '#FFD34D', f_mago),
 'ajolote': pal('#FF8CC6', '#FFD3E8', None, None), 'oveja': pal('#F6F1E6', None, '#3A3340', '#3A3340', lambda v, c: mix(c, hexc('#3A3340'), 1 - smoothstep(.93, 1.05, _len((v - V((0, 1.36, .2))) / V((.225, .19, .22)))))),
 'ninja': pal('#34364A', None, None, '#20212F', f_ninja), 'robot': pal('#19C7B7', None, '#DDF7F4', '#0E7C80', f_robot)}

def accessories():
    A = []
    def M(n, **k): m = Model(n, res=.014, tris=900, ao=.12, **k); A.append(m); return m
    H = (0, 1.38, 0); headball = ellipsoid(H, (.285, .265, .265))
    m = M('acc_chile_head'); g = '#2E9E3F'
    leaf = union(*[rot(ellipsoid((0, 1.625, .11), (.05, .022, .12)), (0, 1.64, 0), y=a, x=14) for a in range(0, 360, 60)], sphere((0, 1.64, 0), .07), k=.03)
    m.part(g, leaf); m.part('#256F33', path([(0, 1.64, 0), (0, 1.76, 0), (.03, 1.85, -.02), (.10, 1.90, -.03)], [.036, .03, .028, .034], k=.02))
    m.part('#2A1A18', mirx(path([(.0, 1.315, .285), (.07, 1.325, .28), (.15, 1.295, .25), (.21, 1.33, .20)], [.022, .032, .024, .010], k=.02)), gloss=.7)
    m = M('acc_tiburon_head'); m.part('#2F7DF0', rot(cut(ellipsoid((0, 1.62, -.03), (.035, .22, .17)), ellipsoid((0, 1.72, -.22), (.2, .16, .13)), .02), H, x=-8))
    m = M('acc_tiburon_hips'); m.part('#2F7DF0', path([(0, .55, -.18), (0, .57, -.32), (0, .60, -.42)], [.11, .06, .035], k=.04), rot(ellipsoid((0, .70, -.46), (.028, .15, .06)), (0, .60, -.42), x=-25), rot(ellipsoid((0, .52, -.46), (.028, .11, .05)), (0, .60, -.42), x=25), k=.05)
    m = M('acc_tiburon_chest'); m.part('#2F7DF0', rot(cut(ellipsoid((0, .92, -.27), (.03, .17, .14)), ellipsoid((0, .80, -.40), (.2, .13, .11)), .02), (0, .9, -.2), x=-30))
    m = M('acc_pato_head'); m.part('#FF8A1F', ellipsoid((0, 1.335, .30), (.125, .032, .135)), ellipsoid((0, 1.295, .28), (.10, .024, .11)), k=.015, gloss=.7); 
    m.part('#FFC81A', path([(0, 1.62, 0), (0, 1.71, -.02), (.02, 1.77, -.08)], [.045, .032, .012], k=.03), path([(0, 1.62, 0), (.05, 1.69, 0), (.10, 1.72, -.04)], [.04, .028, .01], k=.03), path([(0, 1.62, 0), (-.05, 1.70, -.01), (-.09, 1.73, -.06)], [.04, .028, .01], k=.03), k=.03)
    m = M('acc_pato_hips'); m.part('#FFC81A', path([(0, .58, -.18), (0, .64, -.30), (0, .74, -.36)], [.12, .075, .02], k=.05))
    m = M('acc_dino_head'); m.part('#FFB02E', *[rot(cyl((0, 1.70, 0), .065, .07, .012, .012), H, x=a) for a in (22, -12, -46, -78)], gloss=.6)
    m.part('#3FC25A', ellipsoid((0, 1.31, .22), (.17, .10, .13)), k=.03); m.part('#174D2A', mirx(sphere((.05, 1.355, .335), .014)))
    m = M('acc_dino_chest'); m.part('#FFB02E', *[rot(cyl((0, y, -.27), .06, .065, .012, .012), (0, y, -.22), x=-88) for y in (1.0, .84)], gloss=.6)
    m = M('acc_dino_hips'); m.part('#3FC25A', path([(0, .56, -.15), (0, .47, -.34), (0, .44, -.50), (0, .50, -.64)], [.15, .10, .065, .025], k=.05)); m.part('#FFB02E', rot(cyl((0, .60, -.33), .045, .05, .01, .01), (0, .5, -.33), x=-30), rot(cyl((0, .55, -.48), .035, .04, .01, .01), (0, .47, -.48), x=-25))
    m = M('acc_zorro_head'); ear = lambda s: rot(scale(cyl((.19, 1.67, -.02), .115, .13, .02, .015), s, (.17, 1.56, -.02)), (.17, 1.56, 0), z=-20)
    m.part('#FF7A1A', mirx(ear(1.0))); m.part('#5A2A1A', mirx(move(ear(.66), (.004, .02, .045)))); m.part('#FFF3E0', ellipsoid((0, 1.305, .24), (.11, .07, .12))); m.part('#2A1614', ellipsoid((0, 1.335, .355), (.036, .026, .024)), gloss=.9)
    m = M('acc_zorro_hips'); tl = path([(0, .55, -.18), (0, .52, -.36), (0, .62, -.52), (0, .80, -.58)], [.05, .11, .13, .05], k=.06)
    m.part(lambda v: mix(np.tile(hexc('#FF7A1A'), (len(v), 1)), hexc('#FFF3E0'), smoothstep(.66, .69, v[:, 1] + .02 * np.sin(v[:, 0] * 60))), tl)
    m = M('acc_mago_head'); m.part('#5B28C4', rot(union(cyl((0, 1.585, 0), .36, .018, .014), path([(0, 1.60, 0), (0, 1.80, -.02), (.03, 1.95, -.07), (.12, 2.03, -.10)], [.225, .13, .07, .022], k=.03), k=.05), H, x=-9)); m.part('#FFD34D', rot(torus((0, 1.62, 0), .222, .024), H, x=-9))
    m.part('#FFD34D', rot(star((0, 1.745, .165), .06, .028, .012, rnd=.006), H, x=-20), emit=.5); m.part('#F4F0FF', union(mirx(ellipsoid((.10, 1.20, .20), (.12, .10, .08))), mirx(ellipsoid((.055, 1.09, .235), (.085, .13, .06))), ellipsoid((.02, .97, .265), (.05, .12, .04)), k=.05), mirx(rot(ellipsoid((.075, 1.315, .265), (.085, .032, .035)), (.07, 1.31, .26), z=-16)), k=.012, tris=1500)
    m = M('acc_ajolote_head'); m.part('#E8408F', mirx(union(*[path([(.24, 1.38 + i * .055, -.04), (.36, 1.42 + i * .11, -.07), (.45, 1.42 + i * .17, -.06)], [.035, .032, .022], k=.02) for i in (-1, 0, 1)], *[sphere((.30 + j * .05, 1.41 + i * (.075 + j * .035) + .035 * sg, -.06), .024) for i in (-1, 0, 1) for j in range(3) for sg in (-1, 1)], k=.03)))
    m = M('acc_ajolote_hips'); m.part('#FF8CC6', path([(0, .55, -.18), (0, .47, -.36), (0, .50, -.56)], [.10, .06, .02], k=.05), ellipsoid((0, .53, -.42), (.02, .12, .17)), k=.04)
    m = M('acc_oveja_head'); r = np.random.RandomState(4); pts = []
    for i in range(20):
        a = i * 2.4; y = .10 + .9 * (i / 19); s = np.sqrt(max(0, 1 - y * y)); pts.append(((np.cos(a) * s) * .25, 1.38 + y * .235, np.sin(a) * s * .235 - .03))
    m.part('#FFFDF6', *[sphere(p, .085 + .02 * r.rand()) for p in pts if not (p[2] > .13 and p[1] < 1.50)], k=.03, gloss=.15); m.part('#3A3340', mirx(rot(ellipsoid((.33, 1.40, .02), (.10, .045, .06)), (.27, 1.4, .02), z=-22)))
    m = M('acc_oveja_chest'); pts = [(np.cos(a) * .20, y, np.sin(a) * .19) for j, y in enumerate((.72, .85, .98)) for a in np.arange(0, 6.28, .7) + j * .35]
    m.part('#FFFDF6', *[sphere(p, .085) for p in pts], k=.03, gloss=.15, tris=1600)
    m = M('acc_ninja_head'); m.part('#E3263A', cut(ellipsoid((0, 1.505, 0), (.272, .045, .256)), ellipsoid((0, 1.5, 0), (.22, .2, .2))), sphere((.02, 1.505, -.265), .05), rot(ellipsoid((.05, 1.43, -.40), (.035, .02, .16)), (0, 1.5, -.27), x=-28, y=-12), rot(ellipsoid((-.04, 1.46, -.38), (.035, .02, .14)), (0, 1.5, -.27), x=-8, y=16), k=.015)
    m.part('#C9D3E6', ellipsoid((0, 1.512, .262), (.085, .034, .018)), gloss=.95)
    m = M('acc_robot_head'); m.part('#C9D3E6', capsule((0, 1.62, 0), (0, 1.80, 0), .016), cyl((0, 1.65, 0), .06, .022, .01), mirx(rot(cyl((.295, 1.38, 0), .075, .035, .015), (.295, 1.38, 0), z=90)), gloss=.95); m.part('#FF5A4D', sphere((0, 1.835, 0), .05), emit=1.2, gloss=.9); m.part('#FFD34D', mirx(sphere((.335, 1.38, 0), .038)), gloss=.9)
    return A

def bake_texture(key, path, S=512):
    """textura frente|dorso: color en funcion de la posicion de reposo (x,y) y el lado"""
    from PIL import Image
    fn = CHARS[key]; body = body_part('#ffffff'); W = int(S * 1.4 / 1.75); xs = (np.arange(W) + .5) / W * 1.4 - .7; ys = 1.7 - (np.arange(S) + .5) / S * 1.75; X, Y = np.meshgrid(xs, ys); out = []
    for sg in (1, -1):
        Z = np.full(X.shape, .45); 
        for _ in range(28): Z -= np.clip(body(np.stack([X, Y, sg * Z], -1).astype(F)) * .8, -.02, .06)
        Z = np.where((Z < 0) | (Z > .5), .02, Z); P = np.stack([X, Y, sg * Z], -1).reshape(-1, 3).astype(F); c = fn(P)
        if sg > 0 and key not in ('ninja', 'robot', 'oveja', 'mago'):
            b = 1 - smoothstep(.6, 1.1, _len(np.stack([(np.abs(P[:, 0]) - .175) / .05, (P[:, 1] - 1.315) / .035], 1))); c = mix(c, c * V((1, .62, .62)), b * .55)
        out.append(c.reshape(S, W, 3))
    Image.fromarray((np.clip(np.concatenate(out, 1), 0, 1) * 255).astype(np.uint8)).save(path)
