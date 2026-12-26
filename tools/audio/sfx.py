import sys; from lib import *
from multiprocessing import Pool
def thump(d, f0, f1, k): return sin(f1 + (f0 - f1) * dec(d, 35)) * dec(d, k)
def slide(d, a, b, vib=0.0): t = T(d); return add(np.geomspace(a, b, len(t)) * (1 + vib * np.sin(2 * np.pi * 14 * t)), d, (1, .18, .1, .04)) * lin(d, (0, 0), (.06, 1), (.85, .9), (1, 0)) + bp(noise(d), 1500, 5000) * .05
def bell(f, d, k): return (sin(f, d) * dec(d, k) + .5 * sin(f * 2.76, d) * dec(d, k * 1.8) + .22 * sin(f * 5.4, d) * dec(d, k * 3))
def boing(d, f, depth, r, k): t = T(d); return add(f * (1 + depth * np.sin(2 * np.pi * r * t * (1 + t)) * np.exp(-t * k)), d, (1, .5, .35, .2, .1)) * ad(d, .003, k * .8)
def wh(d, a, b, q, e=.35): x = sweep_bp(noise(d), lin(d, (0, a), (e, b), (1, a * .8)), q); return x * np.sin(np.pi * np.linspace(0, 1, len(x)) ** .7) ** 1.5
def crackle(d, n, fa, fb, seed=0):
    r = np.random.default_rng(seed); o = np.zeros(int(d * SR) + SR // 4)
    for _ in range(n): i = int(r.random() ** 1.6 * d * SR); L = r.uniform(.004, .03); c = bp(r.standard_normal(int(L * SR) + 40), fa, fb) * np.exp(-np.arange(int(L * SR) + 40) / SR * 130); o[i:i + len(c)] += c * r.uniform(.2, 1)
    return o
def glass(d, n, seed=0):
    r = np.random.default_rng(seed); o = np.zeros(int(d * SR) + SR)
    for _ in range(n): i = int(r.random() ** 1.8 * d * SR); f = r.uniform(1900, 7500); c = bell(f, .35, r.uniform(14, 34)); o[i:i + len(c)] += c * r.uniform(.15, .8)
    return o
def splash(d, k, f):
    x = lp(noise(d), f) * ad(d, .012, k) + bp(noise(d), 800, 6000) * ad(d, .05, k * .8) * .6
    return mix(x, *[at(sin(lin(.07, (0, a), (1, a * 2))) * dec(.07, 40) * .22, t) for a, t in zip((420, 610, 330, 700, 500), (.08, .15, .22, .3, .37))])
def brass(n, d, vib=(5.5, .006)): f = hz(n); t = T(d); o = np.zeros(len(t)); p = ph(np.full(len(t), f) * (1 + vib[1] * np.sin(2 * np.pi * vib[0] * t) * np.minimum(1, t / .3))); return sum(np.sin(k * p) / k ** .9 * np.minimum(1, t / (.008 + .006 * k)) for k in range(1, 14) if f * k < 15000) * lin(d, (0, 0), (.04, 1), (.75, .8), (1, 0))
S = {}
def s(f): S[f.__name__.lstrip('_')] = f; return f
@s
def jump(): d = .17; return add(np.geomspace(230, 620, int(d * SR)), d, (1, .3, .12)) * lin(d, (0, 0), (.08, 1), (1, 0)) * .6
@s
def land(): return thump(.16, 170, 65, 26) + lp(noise(.16), 900) * dec(.16, 45) * .7
@s
def whoosh(): return wh(.32, 350, 1700, 2.2)
@s
def whoosh_s(): return wh(.18, 600, 2400, 2.5)
@s
def punch(): d = .24; return sat(thump(d, 330, 85, 19) * 1.1 + bp(noise(d), 900, 4200) * dec(d, 75) * 1.7 + lp(noise(d), 700) * dec(d, 30), 2.2)
@s
def kick(): d = .22; return sat(thump(d, 420, 120, 24) + bp(noise(d), 1500, 6500) * dec(d, 60) * 1.6, 2)
@s
def bigpunch(): d = .7; return rev(sat(thump(d, 420, 46, 7) * 1.5 + bp(noise(d), 600, 5000) * dec(d, 38) * 2 + lp(noise(d), 420) * dec(d, 9) * 1.4, 3), .6, .2)
@s
def bonk(): d = .3; return (sin(560 + 160 * dec(d, 60)) * dec(d, 21) + .6 * sin(1290, d) * dec(d, 34) + .3 * sin(2070, d) * dec(d, 50) + bp(noise(d), 1500, 5000) * dec(d, 160))
@s
def thud(): d = .3; return sat(thump(d, 150, 48, 14) * 1.3 + lp(noise(d), 500) * dec(d, 24), 2)
@s
def ko():
    b = [at((sin(lin(.09, (0, f), (.5, f * 1.35), (1, f * .95))) * np.sin(np.pi * np.linspace(0, 1, int(.09 * SR)))) * .35, .35 + i * .13) for i, f in enumerate((2100, 2500, 2200, 2650, 2250))]; return mix(slide(.42, 900, 230, .03) * .8, *b)
@s
def grab(): d = .11; return bp(noise(d), 400, 2200) * ad(d, .01, 50) * 1.4 + sin(lin(d, (0, 260), (1, 480))) * ad(d, .008, 38) * .7
@s
def lift(): return slide(.3, 260, 520, .03) * .7 + wh(.3, 300, 900, 2) * .5
@s
def throw(): return mix(wh(.34, 400, 2300, 2), slide(.3, 340, 880) * .35)
@s
def stretch():
    d = .5; f = lin(d, (0, 90), (.6, 210), (1, 260)); p = ph(f); x = np.sign(np.sin(p)) * .4 + ((p / (2 * np.pi)) % 1 - .5); return sweep_bp(x, lin(d, (0, 500), (1, 1900)), 5) * lin(d, (0, 0), (.1, 1), (.8, .8), (1, 0))
@s
def slip(): return mix(slide(.24, 480, 1900), at(thump(.2, 200, 70, 20) * .8, .23))
@s
def pickup(): return rev(mix(*[at(bell(hz(n), .5, 9), i * .055) for i, n in enumerate(('E5', 'G#5', 'B5', 'E6'))]), .4, .2)
@s
def fury(): d = .9; return mix(sweep_bp(noise(d), lin(d, (0, 200), (.5, 1800), (1, 500)), 1.2) * lin(d, (0, 0), (.4, 1), (1, 0)) * 1.6, voz(.7, [(0, 110), (.4, 190), (1, 120)], [(0, 'o'), (.4, 'a'), (1, 'o')], [(0, 0), (.15, 1), (.7, .9), (1, 0)], rough=1.0) * .9)
@s
def portal(): d = .45; t = T(d); return sin(lin(d, (0, 1500), (1, 160)) + 260 * np.sin(2 * np.pi * 38 * t)) * lin(d, (0, 0), (.03, 1), (1, 0)) + sweep_bp(noise(d), lin(d, (0, 4000), (1, 300)), 4) * .8
@s
def portal_in(): d = .55; t = T(d); return (sin(np.geomspace(900, 70, len(t)) * (1 + .12 * np.sin(2 * np.pi * 22 * t))) + .5 * sin(np.geomspace(1360, 100, len(t)))) * lin(d, (0, .2), (.5, 1), (1, 0)) + wh(d, 2500, 300, 3) * .8
@s
def portal_out(): d = .5; t = T(d); return mix(sin(np.geomspace(90, 1400, len(t)) * (1 + .1 * np.sin(2 * np.pi * 26 * t))) * lin(d, (0, 0), (.6, 1), (1, 0)), at(thump(.35, 500, 60, 12) * 1.3 + lp(noise(.35), 1500) * dec(.35, 20), .36))
@s
def ice(): return rev(mix(wh(.25, 2500, 6000, 1.5), glass(.12, 7, 3) * .5), .35, .2, 9000)
@s
def freeze(): return rev(mix(crackle(.45, 60, 2500, 9000, 4) * 1.2, glass(.4, 16, 5) * .55, thump(.2, 200, 80, 25) * .5), .6, .3, 9000)
@s
def shatter(): return rev(mix(hp(noise(.3), 2500) * dec(.3, 26) * 1.6, glass(.45, 34, 6) * .7, thump(.2, 300, 90, 28) * .7), .4, .2, 9000)
@s
def pop(): d = .1; return sin(lin(d, (0, 380), (.5, 980), (1, 1100))) * ad(d, .003, 42) + bp(noise(d), 800, 4000) * dec(d, 170)
@s
def plop(): d = .2; return sin(np.geomspace(260, 1100, int(d * SR))) * ad(d, .01, 24) + lp(noise(d), 800) * dec(d, 70) * .6
@s
def balloon(): d = .5; f = lin(d, (0, 620), (.3, 900), (.6, 760), (1, 1250)); p = ph(f * (1 + .02 * np.interp(T(d), np.arange(0, d + .02, .012), rng.standard_normal(len(np.arange(0, d + .02, .012)))))); return bp(np.sign(np.sin(p)) + .5 * np.sin(2.01 * p), 700, 5000) * lin(d, (0, 0), (.1, 1), (.8, .7), (1, 0))
@s
def balloon_pop(): d = .25; return sat(hp(noise(d), 500) * dec(d, 60) * 4 + thump(d, 700, 120, 40), 3)
@s
def chicken(): b = lambda a, c, d, v: voz(d, [(0, a), (.4, c), (1, a * .9)], v, [(0, 0), (.12, 1), (.7, .8), (1, 0)], shift=1.45, tilt=.6); return mix(b(420, 520, .10, [(0, 'o'), (1, 'o')]), at(b(430, 540, .10, [(0, 'o'), (1, 'o')]), .16), at(b(480, 980, .42, [(0, 'o'), (.35, 'a'), (1, 'e')]) * 1.25, .33))
@s
def spring(): return boing(.6, 190, .55, 13, 5)
@s
def aura(): d = 1.0; return rev(mix(thump(d, 260, 42, 5) * 1.6, sum(sin(hz(n) * 1.0, d) for n in ('E3', 'B3', 'E4', 'G#4')) * ad(d, .02, 5) * .4, wh(.6, 200, 2600, 1.2, .2) * 1.5), .7, .3)
@s
def boom(): d = 1.1; x = noise(d); return rev(sat(lp(x, 1800) * dec(d, 14) * 3.5 + lp(noise(d), 260) * dec(d, 4.5) * 5 + thump(d, 160, 34, 5) * 1.8, 2.5), .8, .25, 2500)
@s
def hole(): d = 1.6; t = T(d); return (sin(lin(d, (0, 48), (1, 92)) * (1 + .06 * np.sin(2 * np.pi * 7 * t))) * 1.2 + .5 * sin(lin(d, (0, 97), (1, 187))) + sweep_bp(noise(d), lin(d, (0, 300), (1, 1500)) * (1 + .4 * np.sin(2 * np.pi * 5 * t)), 4) * 1.6) * lin(d, (0, 0), (.15, 1), (.85, 1), (1, 0))
@s
def splat(): d = .3; return lp(noise(d), 1700) * ad(d, .004, 28) * 2 + sin(lin(d, (0, 300), (.3, 120), (1, 90))) * dec(d, 20) + mix(*[at(plop() * .3, x) for x in (.05, .1)])[:int(d * SR)]
@s
def out(): return mix(slide(.75, 1500, 260, .02) * .8, at(boom()[:int(.8 * SR)] * .4, .7))
@s
def win(): return rev(mix(*[at(brass(n, l) * .35, t) for n, t, l in [('C4', 0, .16), ('E4', 0, .16), ('G4', 0, .16), ('E4', .16, .16), ('G4', .16, .16), ('C5', .16, .16), ('G4', .32, .16), ('C5', .32, .16), ('E5', .32, .16), ('C4', .5, .9), ('G4', .5, .9), ('C5', .5, .9), ('E5', .5, .9), ('G5', .5, .9)]], at(hp(noise(1), 5000) * dec(1, 5) * .6, .5)), .6, .25)
@s
def draw(): return rev(mix(*[at(sum(np.sin(k * ph(hz(n) * lin(l, (0, 1.0), (.1, 1), (1, .97 if l < .5 else .90)) * (1 + (.018 * np.sin(2 * np.pi * 6 * T(l)) if l > .5 else 0)))) / k ** .8 * (.6 + .4 * np.sin(2 * np.pi * (2.2 / l) * T(l) - 1.5)) for k in range(1, 12)) * lin(l, (0, 0), (.08, 1), (.8, .8), (1, 0)) * .4, t) for n, t, l in [('D4', 0, .3), ('C#4', .34, .3), ('C4', .68, .3), ('B3', 1.02, 1.1)]]), .5, .2)
@s
def tick(): return sin(1500, .06) * dec(.06, 70) + .4 * sin(3100, .06) * dec(.06, 110)
@s
def lava(): return mix(*[at(sin(np.geomspace(a, a * 2.6, int(.16 * SR))) * ad(.16, .02, 20), t) for a, t in ((95, 0), (130, .13), (80, .27), (160, .38))]) + 0
@s
def rumble(): d = 2.0; t = T(d); return sat((lp(noise(d), 130, 3) * 7 + lp(noise(d), 420) * .9 * (1 + .6 * np.sin(2 * np.pi * 9 * t))) * lin(d, (0, 0), (.2, 1), (.7, .9), (1, 0)), 1.5)
@s
def crack(): return rev(mix(crackle(.35, 34, 900, 6000, 9) * 1.6, thump(.3, 260, 70, 16), hp(noise(.12), 1500) * dec(.12, 60) * 1.6), .3, .15)
@s
def whale_far(): d = 2.4; t = T(d); return rev(add(lin(d, (0, 180), (.3, 420), (.55, 300), (.8, 520), (1, 240)) * (1 + .01 * np.sin(2 * np.pi * 5 * t)), d, (1, .5, .25, .1)) * lin(d, (0, 0), (.15, .8), (.5, .5), (.75, 1), (1, 0)), 1.2, .6, 2500)
@s
def whale(): d = 1.5; return rev(sat(voz(d, [(0, 75), (.25, 130), (.7, 95), (1, 55)], [(0, 'u'), (.3, 'a'), (1, 'o')], [(0, 0), (.1, 1), (.7, .9), (1, 0)], rough=.8, shift=.62, nh=90) * 1.5 + lp(noise(d), 300) * 2 * lin(d, (0, 0), (.1, 1), (1, 0)), 1.6), .9, .35, 3000)
@s
def _splash(): return splash(.7, 7, 2600)
@s
def splash_big(): return mix(splash(1.5, 3.2, 1800) * 1.5, thump(.6, 130, 38, 7))
@s
def burp(): return voz(.6, [(0, 95), (.3, 120), (1, 70)], [(0, 'o'), (.4, 'a'), (1, 'u')], [(0, 0), (.08, 1), (.75, .8), (1, 0)], rough=1.0, shift=.9, breath=.15)
@s
def scratch(): d = .42; f = np.abs(lin(d, (0, 300), (.2, 2600), (.35, 200), (.55, 3000), (.7, 200), (.85, 2200), (1, 100))); return sweep_bp(noise(d) + .5 * np.sign(sin(f * .4)), f, 4) * lin(d, (0, 0), (.05, 1), (.95, 1), (1, 0))
@s
def servo(): d = .5; t = T(d); return bp(np.sign(sin(lin(d, (0, 180), (.3, 330), (.8, 330), (1, 200)))) + .4 * np.sign(sin(lin(d, (0, 363), (.3, 667), (.8, 667), (1, 400)))), 300, 3500) * lin(d, (0, 0), (.08, 1), (.9, 1), (1, 0))
@s
def knife(): return rev(sum(sin(f, .7) * dec(.7, k) * a for f, k, a in ((2350, 7, 1), (3710, 9, .7), (5980, 12, .5), (7900, 16, .3))) + hp(noise(.7), 3000) * ad(.7, .03, 22), .4, .2, 9000)
@s
def chop(): d = .28; return sat(thump(d, 240, 85, 20) * 1.3 + bp(noise(d), 700, 3500) * dec(d, 70) * 2.2 + sin(880, d) * dec(d, 60) * .5, 2)
@s
def clack(): d = .09; return sin(1250, d) * dec(d, 75) + .7 * sin(2130, d) * dec(d, 95) + bp(noise(d), 1500, 6000) * dec(d, 160)
@s
def penguin(): return voz(.34, [(0, 330), (.3, 470), (.55, 400), (1, 520)], [(0, 'e'), (.5, 'a'), (1, 'e')], [(0, 0), (.1, 1), (.45, .5), (.6, 1), (1, 0)], rough=.6, shift=1.3, tilt=.5)
@s
def ufo(): d = 1.6; t = T(d); f = 560 + 170 * np.sin(2 * np.pi * 5.5 * t) + 60 * np.sin(2 * np.pi * .7 * t); return rev((sin(f) + .4 * sin(f * 1.5)) * lin(d, (0, 0), (.2, 1), (.8, 1), (1, 0)), .6, .3)
@s
def beam(): d = 1.4; t = T(d); return (sum(sin(f * lin(d, (0, .8), (1, 1.25)) * (1 + .01 * np.sin(2 * np.pi * (4 + i) * t))) for i, f in enumerate((220, 331, 441, 662))) * (.7 + .3 * np.sin(2 * np.pi * 11 * t))) * lin(d, (0, 0), (.1, 1), (.85, 1), (1, 0))
@s
def moo(): return voz(1.1, [(0, 150), (.25, 185), (.8, 165), (1, 120)], [(0, 'm'), (.2, 'u'), (.7, 'u'), (1, 'o')], [(0, 0), (.12, .7), (.4, 1), (.85, .8), (1, 0)], rough=.12, shift=.85)
@s
def bumper(): return mix(bell(880, .5, 9), bell(1320, .5, 11) * .6, thump(.2, 380, 110, 22) * 1.3, boing(.35, 330, .3, 22, 9) * .4)
@s
def flipper(): d = .1; return sat(thump(d, 300, 130, 45) + bp(noise(d), 1200, 5500) * dec(d, 110) * 2, 2)
@s
def ball(): return rev(sum(sin(f, .5) * dec(.5, k) * a for f, k, a in ((520, 12, 1), (1390, 16, .6), (2710, 22, .4))) + thump(.5, 180, 60, 16), .3, .2)
@s
def ui_move(): return bell(980, .08, 45) * .7 + sin(490, .08) * dec(.08, 60) * .3
@s
def ui_ok(): return mix(bell(784, .2, 20), at(bell(1175, .25, 16), .06))
@s
def ui_back(): return mix(bell(660, .16, 24), at(bell(440, .2, 20), .06))
@s
def ui_wipe(): return mix(wh(.5, 500, 3200, 1.6), *[at(crackle(.1, 8, 2500, 8000, i) * .5, .05 + i * .09) for i in range(4)])
@s
def alert(): return mix(*[at(bell(1047, .22, 14) + bell(1568, .22, 18) * .5, i * .13) for i in range(2)])
@s
def go(): d = .75; t = T(d); w = bp(noise(d), 2000, 4500) * .4; f = 2650 + 90 * np.sign(np.sin(2 * np.pi * 32 * t)); return (sin(f) + .4 * sin(f * 2) + w) * lin(d, (0, 0), (.03, 1), (.8, .9), (1, 0)) * (.75 + .25 * np.sin(2 * np.pi * 32 * t))
@s
def join(): return rev(mix(boing(.3, 260, .4, 16, 9) * .7, *[at(bell(hz(n), .4, 11), .05 + i * .07) for i, n in enumerate(('C5', 'G5', 'C6'))]), .3, .15)
@s
def key(): d = .05; return sin(720, d) * dec(d, 90) + bp(noise(d), 1500, 6000) * dec(d, 170) * .8
@s
def ready(): return rev(mix(*[at(brass(n, .14 if i < 3 else .5) * .4, i // 3 * .1) for i, n in enumerate(('G4', 'C5', 'E5', 'C5', 'E5', 'G5'))]), .4, .2)
# ---- version 1.1: cada accion con su propio sonido
@s
def swing_head(): return mix(wh(.26, 180, 700, 2.0, .6) * 1.3, slide(.22, 190, 310) * .35)
@s
def swing_kick(): return mix(wh(.42, 500, 3600, 2.6, .55), slide(.32, 420, 1250, .02) * .35)
@s
def crit(): d = .9; return rev(mix(sat(thump(d, 520, 60, 9) * 1.4 + bp(noise(d), 900, 7000) * dec(d, 45) * 2, 2), at(bell(1568, .7, 6) * .45 + bell(2349, .7, 7) * .3, .03)), .5, .2, 8000)
@s
def super_listo(): return rev(mix(*[at(mix(brass(n, .16 if i < 4 else .55) * .35, bell(hz(n) * 2, .4, 9) * .3), i * .06) for i, n in enumerate(('C5', 'E5', 'G5', 'C6', 'E6'))]), .4, .2)
@s
def super_carga(): d = .42; t = T(d); return sat(sin(np.geomspace(110, 980, len(t)) * (1 + .05 * np.sin(2 * np.pi * 34 * t))) * lin(d, (0, 0), (.9, 1), (1, .2)) + sweep_bp(noise(d), lin(d, (0, 300), (1, 5200)), 3) * lin(d, (0, 0), (1, 1)), 1.6)
@s
def super_hit(): d = 1.4; x = noise(d); return rev(sat(thump(d, 640, 38, 4.5) * 2.2 + bp(x, 700, 6500) * dec(d, 24) * 2.4 + lp(noise(d), 300) * dec(d, 5) * 4 + (sin(hz('C3'), d) + sin(hz('G3'), d) + sin(hz('C4'), d)) * dec(d, 5) * .35, 2.6), .8, .28, 6000)
@s
def grab_obj(): return mix(clack_() * .7, thump(.13, 240, 120, 34) * .8)
def clack_(): d = .13; return sin(820, d) * dec(d, 60) + bp(noise(d), 700, 3200) * dec(d, 90)
@s
def suelta(): return mix(slide(.16, 520, 260) * .6, at(thump(.16, 150, 60, 26), .10))
@s
def throw_f(): return mix(wh(.5, 260, 2600, 1.8, .4) * 1.2, slide(.5, 300, 1150, .05) * .5, thump(.2, 190, 80, 22) * .6)
@s
def cuelga(): d = .22; return mix(bp(noise(d), 300, 1500) * ad(d, .01, 24) * 1.5, slide(.2, 900, 620) * .45)
@s
def trepa(): return mix(slide(.13, 300, 520) * .6, at(slide(.15, 420, 860) * .7, .09), at(thump(.1, 180, 90, 40), .0))
@s
def zafa(): return mix(pop_(700) * .9, at(pop_(1000), .06), at(boing(.25, 420, .4, 20, 10) * .5, .1))
def pop_(f): d = .1; return sin(lin(d, (0, f * .4), (.5, f), (1, f * 1.1))) * ad(d, .003, 42)
@s
def paso(): d = .07; return thump(d, 210, 110, 60) + lp(noise(d), 1500) * dec(d, 90) * .5
@s
def paso_hielo(): d = .08; return bp(noise(d), 2600, 8000) * dec(d, 60) + sin(1900, d) * dec(d, 90) * .3
@s
def tira_arma(): return mix(wh(.3, 700, 2800, 2.6), *[at(clack_()[:int(.05 * SR)] * .35, .04 + i * .07) for i in range(3)])
@s
def tick_bomba(): d = .07; return sin(1150, d) * dec(d, 60) + bp(noise(d), 2500, 7000) * dec(d, 140) * .8
@s
def pasa_bomba(): return mix(boing(.3, 300, .5, 18, 8) * .8, at(crackle(.2, 16, 3000, 9000, 4) * .7, .02))
# armas
@s
def martillo(): d = .8; return rev(mix(sat(thump(d, 300, 48, 8) * 1.8 + lp(noise(d), 900) * dec(d, 28) * 1.6, 2.2), boing(.6, 210, .5, 11, 5) * .6), .4, .2)
@s
def estaca_t(): return mix(wh(.3, 320, 1500, 2.4), at(thump(.1, 520, 300, 50) * .7, .0), at(slide(.2, 700, 420) * .25, .05))
@s
def soga(): return mix(crackle(.22, 24, 500, 2600, 7) * .9, thump(.2, 260, 110, 24) * .8, at(crackle(.14, 12, 700, 3000, 8) * .6, .16))
@s
def banana_t(): return mix(slide(.22, 820, 1500, .08) * .5, wh(.24, 500, 1700, 2.5) * .7)
@s
def hoyo_t(): d = .5; t = T(d); return sin(np.geomspace(820, 95, len(t)) * (1 + .2 * np.sin(2 * np.pi * 17 * t))) * lin(d, (0, 0), (.05, 1), (1, 0))
@s
def tomate_t(): return mix(pop_(520), wh(.24, 420, 1300, 2.2) * .7)
@s
def ventosa_t(): return mix(pop_(640) * 1.1, at(wh(.3, 900, 3800, 3.2) * .8, .02))
@s
def goma_on(): return mix(boing(.7, 150, .7, 7, 3.4), slide(.5, 200, 640, .06) * .4)
@s
def bumeran():
    d = .75; t = T(d); return bp(noise(d), 500, 3000) * (.5 + .5 * np.sin(2 * np.pi * 15 * t)) ** 2 * lin(d, (0, 0), (.1, 1), (.8, .7), (1, 0)) + sin(330 + 90 * np.sin(2 * np.pi * 15 * t)) * lin(d, (0, 0), (.1, .35), (1, 0))
@s
def pastel(): d = .4; return mix(lp(noise(d), 2300) * ad(d, .003, 20) * 2 + sin(lin(d, (0, 380), (.25, 140), (1, 80))) * dec(d, 14), *[at(pop_(500 + i * 160) * .4, .1 + i * .05) for i in range(4)])
@s
def cohete(): d = 1.5; x = noise(d); return sat(sweep_bp(x, lin(d, (0, 300), (.2, 1700), (1, 2600)), 1.0) * lin(d, (0, 0), (.06, 1), (.8, .8), (1, 0)) * 2 + lp(noise(d), 220) * lin(d, (0, 0), (.05, 1), (1, .1)) * 3 + sin(lin(d, (0, 500), (1, 1500))) * lin(d, (0, 0), (.1, .15), (1, 0)), 1.8)
@s
def mecha(): d = .7; return mix(crackle(d, 90, 2500, 9000, 3), hp(noise(d + .2), 4000) * .16 * lin(d + .2, (0, 1), (1, 0)))
# objetos segun material
@s
def madera(): d = .24; return sin(330, d) * dec(d, 34) + .7 * sin(545, d) * dec(d, 44) + bp(noise(d), 500, 2600) * dec(d, 60) * 1.3
@s
def barril(): d = .4; return sin(150, d) * dec(d, 14) * 1.2 + .5 * sin(362, d) * dec(d, 22) + .3 * sin(720, d) * dec(d, 30) + lp(noise(d), 1200) * dec(d, 48)
@s
def yunque(): return rev(sum(sin(f, 1.1) * dec(1.1, k) * a for f, k, a in ((640, 5, 1), (1710, 7, .7), (2980, 10, .5), (4400, 14, .3))) + thump(1.1, 200, 70, 18) * 1.2, .5, .2, 8000)
@s
def piedra(): return sat(mix(thump(.3, 210, 75, 22) * 1.4, crackle(.06, 10, 400, 2600, 2) * 1.2), 1.8)
@s
def paja(): d = .28; return bp(noise(d), 900, 5200) * ad(d, .012, 22) * 1.2 + thump(d, 120, 60, 26) * .7
# canchas
@s
def pelota(): d = .22; return sat(thump(d, 310, 110, 22) * 1.3 + bp(noise(d), 700, 3200) * dec(d, 85) * 1.2 + sin(520, d) * dec(d, 40) * .25, 1.6)
@s
def patea(): d = .34; return sat(thump(d, 460, 92, 15) * 1.6 + bp(noise(d), 1000, 5200) * dec(d, 65) * 1.8, 2.2)
@s
def bote(): d = .26; return sin(95 + 120 * dec(d, 60)) * dec(d, 17) * 1.4 + sin(410, d) * dec(d, 48) * .4 + bp(noise(d), 900, 3600) * dec(d, 130)
@s
def palo(): return rev(sum(sin(f, .9) * dec(.9, k) * a for f, k, a in ((290, 5, 1), (712, 7, .7), (1380, 9, .45), (2510, 14, .25))) + thump(.9, 160, 60, 20) * .8, .4, .2, 6000)
def aro_s(): return sum(sin(f, .6) * dec(.6, k) * a for f, k, a in ((430, 9, 1), (1130, 12, .6), (1890, 16, .4))) + bp(noise(.6), 1500, 6000) * dec(.6, 80)
@s
def red(): d = .34; return sweep_bp(noise(d), lin(d, (0, 2400), (.3, 5200), (1, 1800)), 1.6) * lin(d, (0, 0), (.12, 1), (.5, .6), (1, 0))
@s
def disco_s(): d = .16; return sin(1450, d) * dec(d, 46) + .6 * sin(2600, d) * dec(d, 60) + thump(d, 330, 130, 40)
@s
def silbato():
    d = .55; t = T(d); f = 2750 + 110 * np.sign(np.sin(2 * np.pi * 27 * t)); return (sin(f) + .35 * sin(f * 2) + bp(noise(d), 2000, 5000) * .35) * lin(d, (0, 0), (.04, 1), (.85, .95), (1, 0))
def multitud(d, tono, brillo):
    r = np.random.default_rng(11); o = np.zeros(int(d * SR))
    for i in range(16):
        L = d * r.uniform(.6, 1.0); f = tono * r.choice((1, 1.26, 1.5, 2.0)) * r.uniform(.93, 1.07); v = voz(L, [(0, f * .8), (.2, f * 1.25), (.6, f * 1.15), (1, f * .85)], [(0, 'o'), (.4, 'a'), (1, 'e')], [(0, 0), (.12, 1), (.6, .8), (1, 0)], rough=.3, breath=.25, shift=r.uniform(.95, 1.35)); k = int(r.uniform(0, .12) * SR); n = min(len(v), len(o) - k); o[k:k + n] += v[:n] * r.uniform(.4, 1)
    return o / 5 + bp(noise(d), 700, brillo) * lin(d, (0, 0), (.15, 1), (.6, .7), (1, 0)) * 1.4
@s
def gol(): return rev(mix(multitud(2.6, 230, 4200), *[at(brass(n, l) * .5, t) for n, t, l in (('G4', .0, .14), ('C5', .16, .14), ('E5', .32, .14), ('G5', .48, .8), ('E5', .48, .8), ('C5', .48, .8))]), .8, .25)
@s
def uuh(): return rev(multitud(1.4, 170, 1800), .6, .25)
# remate
@s
def gong(): d = 3.2; return rev(sum(sin(f * (1 + .004 * i), d) * dec(d, k) * a for i, (f, k, a) in enumerate(((82, 1.0, 1.2), (131, 1.2, 1), (197, 1.5, .8), (263, 1.8, .6), (391, 2.6, .5), (587, 3.6, .35), (911, 5, .25)))) + lp(noise(d), 900) * dec(d, 12) * 1.5, 1.2, .3)
@s
def drama(): return rev(sat(mix(*[at(brass(n, 1.1) * .4, 0) for n in ('C3', 'G3', 'C4', 'Eb4')], *[at(thump(.5, 160, 45, 9) * 1.4, t) for t in (0, .0)], at(brass('Ab3', 1.3) * .4 + brass('C4', 1.3) * .35 + brass('Eb4', 1.3) * .35 + brass('Ab2', 1.3) * .5, .75), at(thump(.6, 160, 42, 8) * 1.5, .75)), 1.4), .9, .3)
@s
def gomalidad(): return rev(mix(*[at((brass(n, l) * .4), t) for n, t, l in (('C4', 0, .18), ('C4', .2, .18), ('C4', .4, .18), ('Ab3', .6, .45), ('Bb3', 1.05, .3), ('C4', 1.4, 1.2), ('E4', 1.4, 1.2), ('G4', 1.4, 1.2), ('C5', 1.4, 1.2), ('C3', 1.4, 1.2))], *[at(thump(.5, 180, 45, 9) * 1.2, t) for t in (0, .6, 1.4)]), .8, .28)
@s
def estira(): return mix(slide(.9, 140, 760, .03) * .8, sweep_bp(noise(.9), lin(.9, (0, 400), (1, 2600)), 3) * lin(.9, (0, 0), (1, 1)) * .5)
@s
def catapum(): d = .5; return sat(mix(boing(d, 130, .8, 9, 5), thump(d, 800, 70, 10) * 1.4), 1.8)
@s
def infla(): d = .38; return bp(noise(d), 900, 4200) * lin(d, (0, 0), (.2, 1), (.8, .8), (1, 0)) + slide(d, 240, 420, .02) * .5
@s
def pop_grande(): d = .7; return rev(sat(hp(noise(d), 300) * dec(d, 32) * 4 + thump(d, 900, 90, 14) * 2, 3), .5, .25)
@s
def luna_s(): return rev(mix(thump(.4, 260, 80, 12) * 1.2, *[at(bell(hz(n), .7, 6) * .5, .1 + i * .08) for i, n in enumerate(('E6', 'B5', 'G5', 'E5', 'C5'))]), .8, .35)
@s
def vidrio(): return rev(mix(sat(lp(noise(.3), 1900) * dec(.3, 24) * 2.6, 1.5), thump(.3, 260, 70, 18), at(slide(.5, 900, 420, .05) * .25, .2)), .3, .15)
@s
def desliza(): d = 1.3; t = T(d); return sin(lin(d, (0, 980), (1, 340)) * (1 + .03 * np.sin(2 * np.pi * 23 * t))) * lin(d, (0, 0), (.1, .7), (.8, .6), (1, 0)) + bp(noise(d), 1200, 3800) * .12
@s
def aplasta(): return rev(mix(sat(thump(.9, 380, 36, 6) * 2 + lp(noise(.9), 700) * dec(.9, 16) * 2.4, 2.4), at(lp(noise(.3), 1600) * dec(.3, 22) * 1.4, .02), at(boing(.7, 160, .4, 9, 4) * .4, .1)), .6, .25)
@s
def amistad(): return rev(mix(*[at(bell(hz(n), .6, 6) * .6, i * .14) for i, n in enumerate(('C5', 'E5', 'G5', 'E5', 'A5', 'G5', 'E5', 'C6'))]), .5, .25)
@s
def corona(): return rev(mix(*[at(bell(hz(n), .5, 8), i * .045) for i, n in enumerate(('C6', 'E6', 'G6', 'C7'))], brass('C5', .4) * .25), .4, .2)
E = [(0, 0), (.1, 1), (.7, .8), (1, 0)]
# ---- 1.2: escalada, torre de pastel y ruleta
@s
def agarra_pared(): d = .16; return mix(thump(d, 240, 110, 34) * .9, bp(noise(d), 500, 2600) * dec(d, 48) * 1.1, at(sin(lin(.06, (0, 380), (1, 520))) * dec(.06, 40) * .4, .03))
@s
def escala(): d = .11; return bp(noise(d), 350, 1700) * ad(d, .008, 52) * 1.2 + thump(d, 210, 120, 46) * .7
@s
def resbala_mano(): d = .34; f = lin(d, (0, 1150), (.3, 900), (.6, 1050), (1, 620)); return add(f, d, (1, .5, .3, .2)) * lin(d, (0, 0), (.08, .8), (.8, .6), (1, 0)) * (.7 + .3 * np.sin(2 * np.pi * 34 * T(d))) * .6 + bp(noise(d), 1800, 5200) * ad(d, .02, 9) * .3
@s
def dulce(): return rev(mix(*[at(bell(hz(n), .6, 8), i * .06) for i, n in enumerate(('C6', 'E6', 'G6', 'C7'))], boing(.35, 420, .4, 18, 8) * .5), .5, .22)
@s
def dulce_baja(): return rev(mix(slide(.7, 980, 260, .05) * .8, *[at(bell(hz(n), .35, 12) * .6, i * .13) for i, n in enumerate(('G6', 'E6', 'C6', 'G5', 'E5'))]), .4, .2)
@s
def dulce_gana(): return rev(mix(crackle(.3, 26, 1200, 6000, 7) * 1.3, at(thump(.18, 420, 160, 26), .02), *[at(bell(hz(n), .7, 6), .16 + i * .07) for i, n in enumerate(('C6', 'E6', 'G6', 'C7', 'E7'))]), .6, .25)
@s
def aletea(): return mix(*[at(bp(noise(.09), 260, 1500) * np.sin(np.pi * np.linspace(0, 1, int(.09 * SR))) * (1 - i * .1), i * .085) for i in range(7)]) * 1.6
@s
def gelatina(): return mix(boing(.6, 150, .6, 10, 5), lp(noise(.12), 900) * dec(.12, 40) * .6, at(boing(.35, 240, .5, 15, 8) * .4, .08))
@s
def choco():
    r = np.random.default_rng(3); return rev(mix(lp(noise(1.6), 320) * lin(1.6, (0, 0), (.3, 1), (1, 0)) * 2.4, *[at(sin(lin(.13, (0, f), (1, f * 2.1))) * dec(.13, 18) * .8, .08 + i * .13) for i, f in enumerate(r.uniform(90, 260, 11))]), .5, .15)
@s
def viento(): d = 2.4; return sweep_bp(noise(d), lin(d, (0, 300), (.25, 900), (.5, 520), (.75, 1050), (1, 280)), 3.5) * lin(d, (0, 0), (.15, 1), (.8, .8), (1, 0)) * 2 + lp(noise(d), 260) * lin(d, (0, 0), (.3, .8), (1, 0))
@s
def jabon():
    r = np.random.default_rng(9); return mix(slide(.3, 500, 1500, .04) * .4, *[at(sin(lin(.05, (0, f), (1, f * 1.8))) * dec(.05, 45) * .7, .05 + i * .06) for i, f in enumerate(r.uniform(700, 2300, 12))])
@s
def ruleta_tic(): d = .06; return sin(1500, d) * dec(d, 90) + sin(2600, d) * dec(d, 130) * .5 + bp(noise(d), 2000, 7000) * dec(d, 150) * .7
@s
def ruleta_fin(): return rev(mix(*[at(bell(hz(n), .8, 5), i * .09) for i, n in enumerate(('G5', 'B5', 'D6', 'G6'))], *[at(brass(n, .55) * .11, .28) for n in ('G4', 'B4', 'D5')], thump(.25, 300, 90, 18)), .6, .25)

# ---- 1.3: despertar, sujetar y minijuegos nuevos
@s
def combo_ok(): return mix(bell(880, .22, 16) * .8, pop_(900) * .5, bell(1760, .15, 26) * .3)
@s
def combo_mal(): d = .22; t = T(d); return lp(np.sign(sin(lin(d, (0, 190), (1, 120)))), 1400) * ad(d, .004, 14) * .7 + thump(d, 160, 80, 22) * .6
@s
def despierta(): return rev(mix(*[at(bell(hz(n), .5, 9) * .8, i * .06) for i, n in enumerate(('C5', 'E5', 'G5', 'C6'))], at(boing(.35, 330, .5, 16, 8) * .6, .10), at(thump(.2, 420, 160, 18) * .7, .22)), .4, .18)
@s
def forcejeo(): d = .16; t = T(d); f = lin(d, (0, 300), (.5, 420), (1, 340)); p = ph(f); return bp(np.sign(np.sin(p)) * .5 + noise(d) * .4, 500, 2600) * ad(d, .01, 20)
@s
def galleta_c(): return mix(crackle(.16, 14, 1200, 6500, 21) * 1.4, thump(.10, 220, 120, 40) * .5)
@s
def galleta_r(): return rev(mix(crackle(.32, 40, 700, 5500, 22) * 1.7, thump(.24, 240, 70, 17) * 1.1, bp(noise(.2), 900, 3600) * dec(.2, 30) * 1.0), .25, .12)
@s
def pared(): d = 1.1; return mix(lp(noise(d), 380) * lin(d, (0, 0), (.4, 1), (1, 0)) * 2.0, slide(.8, 120, 210, .05) * .5, wh(d, 200, 900, 2, .6) * .7)
@s
def plaf(): d = .34; return sat(mix(bp(noise(.16), 500, 4200) * dec(.16, 32) * 1.9, thump(d, 260, 60, 13) * 1.2, at(boing(.3, 150, .4, 15, 10) * .5, .05)), 2.2)
@s
def dulce_in(): return rev(mix(pop_(760) * .8, at(bell(hz('B5'), .35, 13) * .7, .04), at(bell(hz('E6'), .4, 11) * .6, .10)), .3, .12)
@s
def robo(): return mix(*[at(bell(hz(n), .22, 18) * .7, i * .055) for i, n in enumerate(('G5', 'Eb5', 'C5', 'A4'))], wh(.25, 1800, 500, 2) * .5)
@s
def carrito(): return mix(*[at(thump(.07, 300, 170, 45) * .6 + bp(noise(.07), 1500, 5000) * dec(.07, 80) * .5, t) for t in (0, .09)], at(bell(2300, .15, 30) * .12, .05))
@s
def pato_n(): b = voz(.17, [(0, 300), (.3, 360), (1, 290)], [(0, 'e'), (.5, 'a'), (1, 'a')], [(0, 0), (.1, 1), (.7, .8), (1, 0)], rough=.9, shift=1.15, tilt=.4); return mix(b, thump(.15, 200, 90, 22) * .5)
@s
def pato_s(): b = voz(.62, [(0, 260), (.15, 400), (.5, 350), (1, 210)], [(0, 'e'), (.2, 'a'), (1, 'a')], [(0, 0), (.05, 1), (.75, .9), (1, 0)], rough=1.3, shift=.85, tilt=.3); return rev(sat(mix(b * 1.6, thump(.5, 200, 50, 8) * 1.1), 1.8), .5, .22)
@s
def pato_r(): d = .42; t = T(d); return rev(mix(sin(np.geomspace(2600, 180, len(t)) * (1 + .06 * np.sin(2 * np.pi * 45 * t))) * dec(d, 7), at(thump(.3, 420, 70, 13) * 1.1 + crackle(.2, 16, 1500, 7000, 23)[:int(.3 * SR)] * .8, .08)), .3, .15)
@s
def atrapa(): return rev(mix(bp(noise(.09), 700, 3500) * dec(.09, 45) * 1.8 + thump(.09, 330, 150, 34), *[at(bell(hz(n), .45, 10) * .7, .07 + i * .06) for i, n in enumerate(('E5', 'A5', 'C#6'))]), .35, .15)
@s
def quemado(): return rev(mix(sat(thump(.4, 460, 70, 11) * 1.3 + bp(noise(.4), 800, 5000) * dec(.4, 34) * 1.6, 2.2), at(crackle(.4, 30, 1500, 7000, 24) * .7, .05), at(slide(.4, 900, 260, .04) * .5, .08)), .35, .15)

VO = {'jump': [(.17, [(0, 250), (1, 430)], [(0, 'u'), (.5, 'a'), (1, 'u')], {}), (.2, [(0, 280), (.6, 460), (1, 400)], [(0, 'o'), (1, 'e')], {})],
 'punch': [(.2, [(0, 330), (.3, 400), (1, 260)], [(0, 'i'), (.35, 'a'), (1, 'a')], dict(breath=.2)), (.18, [(0, 300), (1, 230)], [(0, 'u'), (.3, 'a'), (1, 'o')], dict(breath=.25))],
 'kick': [(.28, [(0, 320), (.4, 500), (1, 420)], [(0, 'i'), (.3, 'a'), (1, 'a')], dict(breath=.15)), (.26, [(0, 280), (.5, 460), (1, 300)], [(0, 'u'), (.3, 'a'), (1, 'i')], dict(breath=.15))],
 'hurt': [(.26, [(0, 420), (.2, 480), (1, 230)], [(0, 'a'), (.5, 'a'), (1, 'u')], {}), (.24, [(0, 460), (1, 280)], [(0, 'u'), (.4, 'o'), (1, 'i')], dict(rough=.3))],
 'ko': [(.85, [(0, 380), (.2, 300), (1, 120)], [(0, 'a'), (.4, 'e'), (1, 'u')], dict(rough=.25)), (.8, [(0, 300), (.3, 340), (.6, 220), (1, 110)], [(0, 'o'), (.5, 'u'), (1, 'm')], dict(rough=.2))],
 'fear': [(.6, [(0, 420), (.2, 560), (.4, 480), (.6, 590), (.8, 500), (1, 560)], [(0, 'u'), (.2, 'a'), (1, 'a')], dict(rough=.35)), (.55, [(0, 500), (.25, 620), (.5, 520), (.75, 640), (1, 540)], [(0, 'i'), (.3, 'i'), (1, 'e')], dict(rough=.25))],
 'rage': [(.7, [(0, 150), (.4, 260), (1, 180)], [(0, 'o'), (.3, 'a'), (1, 'a')], dict(rough=1.0)), (.65, [(0, 180), (.5, 300), (1, 210)], [(0, 'e'), (.3, 'a'), (1, 'o')], dict(rough=.9))],
 'scream': [(1.25, [(0, 480), (.12, 720), (.5, 600), (1, 230)], [(0, 'u'), (.1, 'a'), (1, 'a')], dict(rough=.2)), (1.2, [(0, 420), (.15, 660), (.45, 700), (1, 210)], [(0, 'o'), (.15, 'a'), (.7, 'a'), (1, 'o')], dict(rough=.3))]}
PK = {'combo_ok': .5, 'combo_mal': .5, 'despierta': .7, 'forcejeo': .32, 'galleta_c': .34, 'galleta_r': .55, 'pared': .5, 'plaf': .85, 'dulce_in': .5, 'robo': .5, 'carrito': .3, 'pato_n': .6, 'pato_s': .9, 'pato_r': .8, 'atrapa': .8, 'quemado': .9, 'agarra_pared': .5, 'escala': .30, 'resbala_mano': .45, 'dulce': .65, 'dulce_baja': .7, 'dulce_gana': .9, 'aletea': .45, 'gelatina': .6, 'choco': .75, 'viento': .6, 'jabon': .5, 'ruleta_tic': .4, 'ruleta_fin': .75, 'lift': .38, 'slip': .55, 'ko': .62, 'out': .7, 'ui_move': .4, 'ui_ok': .5, 'ui_back': .45, 'key': .5, 'tick': .5, 'whoosh': .5, 'whoosh_s': .42, 'jump': .45, 'land': .55, 'bigpunch': .97, 'boom': .97, 'whale': .97, 'grab': .5, 'servo': .35, 'beam': .5, 'ufo': .5, 'go': .55, 'balloon': .45, 'clack': .55, 'scratch': .6, 'knife': .6, 'hole': .8, 'lava': .7, 'paso': .30, 'paso_hielo': .28, 'swing_head': .5, 'swing_kick': .6, 'crit': .97, 'super_hit': .99, 'super_carga': .7, 'super_listo': .6, 'grab_obj': .6, 'suelta': .5, 'cuelga': .55, 'trepa': .5, 'zafa': .6, 'tira_arma': .5, 'tick_bomba': .55, 'martillo': .95, 'hoyo_t': .55, 'banana_t': .5, 'bumeran': .5, 'mecha': .45, 'bote': .6, 'red': .55, 'silbato': .5, 'gol': .9, 'uuh': .6, 'gong': .9, 'drama': .9, 'aplasta': .97, 'pop_grande': .95, 'desliza': .5, 'infla': .55, 'amistad': .6, 'estira': .7}
def one(n):
    import zlib, lib; lib.rng = np.random.default_rng(zlib.crc32(n.encode())); globals()['rng'] = lib.rng
    if n[:2] == 'v_': d, f, v, o = VO[n[2:-1]][int(n[-1])]; save(n, voz(d, f, v, E, **o), .75)
    else: save(n, S[n](), PK.get(n, .8))
if __name__ == '__main__':
    L = list(S) + [f'v_{k}{i}' for k in VO for i in (0, 1)]; L = [x for x in L if len(sys.argv) < 2 or x in sys.argv[1:]]
    with Pool(4) as p: p.map(one, L, 1)
    print(len(L), 'sonidos')
