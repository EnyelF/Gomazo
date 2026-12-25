# Canciones originales del juego: cada una es un bucle perfecto (la cola se pliega sobre el inicio).
import sys, subprocess, wave; from lib import *
from multiprocessing import Pool
CH = {'': (0, 4, 7), 'm': (0, 3, 7), '7': (0, 4, 7, 10), 'm7': (0, 3, 7, 10), 'maj7': (0, 4, 7, 11), 'dim': (0, 3, 6, 9), 'm7b5': (0, 3, 6, 10)}
def m2h(m): return 440 * 2 ** ((m - 69) / 12)
def nn(n): return N[n[:-1]] + 12 * (int(n[-1]) + 1)
def chord(c): r = c[:2] if len(c) > 1 and c[1] in '#b' else c[:1]; return N[r], CH[c[len(r):]]
def voic(c, lo=60): r, iv = chord(c); return sorted(lo + (r + i - lo) % 12 for i in iv)
@lru_cache(None)
def ks(f, d, br=.5, g=.996, pick=.13, seed=3):   # cuerda pulsada
    n = int(d * SR); P = SR / f - .5; M = int(P); r = np.random.default_rng(seed); ex = r.uniform(-1, 1, M); ex = lp(ex, 1200 + 9000 * br, 1); k = max(1, int(M * pick)); ex = ex - np.roll(ex, k); x = np.zeros(n); x[:M] = ex[:n]; fr = P - M; a = np.zeros(M + 3); a[0] = 1; w = np.convolve([1 - fr, fr], [.5, .5]) * g; a[M:M + 3] -= w; y = lfilter([1], a, x); return fade(y / (np.abs(y).max() + 1e-9), .001, .03)
@lru_cache(None)
def tuba(f, d): t = T(d); return sum(np.sin(2 * np.pi * f * k * t) * a * np.minimum(1, t / (.012 + .004 * k)) for k, a in enumerate((1, .75, .5, .32, .2, .1, .05), 1)) * lin(d, (0, 1), (.6, .75), (.9, .5), (1, 0)) * .5
@lru_cache(None)
def slap(f, d): return sat(ks(f, d, .55, .994, .2) * 1.0 + .5 * np.sin(2 * np.pi * f * T(d)) * dec(d, 4), 1.6) * .8
@lru_cache(None)
def horn(f, d, br=1.0, vib=1.0):
    t = T(d); o = np.zeros(len(t)); p = ph(f * (1 + .007 * vib * np.sin(2 * np.pi * 5.6 * t) * np.clip((t - .12) / .2, 0, 1)) * (1 - .02 * np.exp(-t * 60)))
    for dt in (-.0025, .0025):
        for k in range(1, 18):
            if f * k > 14000: break
            o += np.sin(k * p * (1 + dt) + k * dt * 500) * k ** (-1.05 / br) * np.minimum(1, t / (.006 + .0055 * k)) * np.exp(-t * .5 * k ** .5)
    return o * lin(d, (0, 1), (.8, .8), (1, 0)) * .30
@lru_cache(None)
def marimba(f, d=.6): return (np.sin(2 * np.pi * f * T(d)) * dec(d, 7) + .35 * np.sin(2 * np.pi * f * 3.93 * T(d)) * dec(d, 22) + .12 * np.sin(2 * np.pi * f * 9.2 * T(d)) * dec(d, 55)) * .6
@lru_cache(None)
def glock(f, d=1.0): return (np.sin(2 * np.pi * f * T(d)) * dec(d, 4.5) + .4 * np.sin(2 * np.pi * f * 2.76 * T(d)) * dec(d, 9) + .15 * np.sin(2 * np.pi * f * 5.4 * T(d)) * dec(d, 18)) * .4
@lru_cache(None)
def silbo(f, d): t = T(d); fr = f * (1 + .011 * np.sin(2 * np.pi * 5.8 * t) * np.clip((t - .1) / .2, 0, 1)) * (1 - .05 * np.exp(-t * 45)); return (np.sin(ph(fr)) + .06 * np.sin(2 * ph(fr)) + bp(np.random.default_rng(1).standard_normal(len(t)), f * .8, f * 1.3) * .22) * lin(d, (0, 0), (.06, 1), (.8, .85), (1, 0)) * .5
@lru_cache(None)
def kazoo(f, d): t = T(d); p = ph(f * (1 + .012 * np.sin(2 * np.pi * 6 * t))); x = np.zeros(len(t)); [x.__iadd__(np.sin(k * p + k * k * .2) * (1 / (1 + ((f * k - 950) / 420) ** 2) + .45 / (1 + ((f * k - 2600) / 700) ** 2) + .05)) for k in range(1, 24) if f * k < 12000]; return sat(x, 1.2) * lin(d, (0, 0), (.05, 1), (.85, .9), (1, 0)) * .42
@lru_cache(None)
def acord(f, d): t = T(d); return sum(sum(np.sin(2 * np.pi * f * (1 + dt) * k * t + k) * a for k, a in enumerate((1, .55, .75, .3, .42, .18, .22, .1, .1), 1) if f * k < 14000) for dt in (-.0035, 0, .0035)) * lin(d, (0, 0), (min(.4, .02 / d), 1), (.85, .85), (1, 0)) * .13
@lru_cache(None)
def fiddle(f, d): t = T(d); p = ph(f * (1 + .009 * np.sin(2 * np.pi * 6 * t) * np.clip(t / .12, 0, 1)) * (1 - .03 * np.exp(-t * 50))); return sum(np.sin(k * p) / k * (1 + 1.2 / (1 + ((f * k - 1100) / 350) ** 2) + .9 / (1 + ((f * k - 3000) / 600) ** 2)) for k in range(1, 22) if f * k < 14000) * lin(d, (0, 0), (min(.4, .03 / d), 1), (.85, .85), (1, 0)) * .24
@lru_cache(None)
def organ(f, d): t = T(d); return sum(np.sin(2 * np.pi * f * m * t) * a for m, a in ((1, 1), (2, .7), (3, .4), (4, .25), (6, .12))) * fade(np.ones(len(t)), .004, .02) * .3
@lru_cache(None)
def pad(fs, d): t = T(d); return sum(sum(np.sin(2 * np.pi * f * (1 + dt) * k * t + 9 * dt * 1000 * k) / k ** 1.5 for k in range(1, 9)) for f in fs for dt in (-.004, .0, .004)) * lin(d, (0, 0), (.12, 1), (.85, 1), (1, .1)) * .07
def drum(k):
    r = np.random.default_rng(5); z = lambda d: r.standard_normal(int(d * SR)) * .35
    if k == 'k': return sat(sin(46 + 130 * dec(.3, 38)) * dec(.3, 11) * 1.2 + hp(z(.3), 2000) * dec(.3, 220), 1.8)
    if k == 's': return sat((sin(185, .22) + .6 * sin(330, .22)) * dec(.22, 26) * .7 + hp(z(.22), 1200) * dec(.22, 20) * 1.9, 1.5) * .8
    if k == 'x': return (sin(1650, .06) * dec(.06, 90) + bp(z(.06), 1500, 6000) * dec(.06, 120)) * .7
    if k == 'h': return hp(z(.06), 7500) * dec(.06, 85) * 1.2
    if k == 'o': return hp(z(.28), 6500) * dec(.28, 13) * .95
    if k == 'c': return bp(mix(*[at(z(.16) * dec(.16, 32 if i == 3 else 160), i * .011) for i in range(4)]), 900, 5500) * 1.8
    if k == 'b': return sat((np.sign(sin(560, .2)) + np.sign(sin(845, .2))) * dec(.2, 22) * .3, 1.2) * .6
    if k == 'g': return bp(mix(*[at(z(.012) * dec(.012, 250), i * .0105) for i in range(15)]), 2200, 7000) * 1.5   # güiro largo
    if k == 'r': return bp(mix(*[at(z(.012) * dec(.012, 250), i * .009) for i in range(5)]), 2600, 7500) * 1.3    # güiro corto
    if k == 'm': return hp(z(.07), 5000) * np.sin(np.pi * np.linspace(0, 1, int(.07 * SR))) * .55
    if k == 'l': return sin(205 + 70 * dec(.25, 60)) * dec(.25, 15) * .8          # conga grave
    if k == 'u': return sin(320 + 90 * dec(.2, 70)) * dec(.2, 20) * .75          # conga aguda
    if k == 't': return sat(sin(420 + 60 * dec(.25, 50)) * dec(.25, 14) + .4 * sin(980, .25) * dec(.25, 25), 1.4) * .8
    if k == 'z': return hp(z(1.4), 4000) * dec(1.4, 3.2) * 1.1                     # platillo
    if k == 'w': return sat(sin(95 + 90 * dec(.35, 22)) * dec(.35, 9), 1.3)       # tom
D = {k: drum(k) for k in 'ksxhocbgrmlutzw'}
class Song:
    def __init__(s, bpm, bars, swing=0.0): s.e = 30 / bpm; s.n = int(bars * 8 * s.e * SR); s.L = np.zeros(s.n + 4 * SR); s.R = s.L.copy(); s.S = s.L.copy(); s.sw = swing
    def tm(s, e): i = int(np.floor(e)); f = e - i; return (e + (s.sw * (1 - f) if i % 2 else s.sw * f)) * s.e   # e en corcheas
    def put(s, x, e, g=1.0, pan=0.0, send=.2, hum=.004):
        i = max(0, int((s.tm(e) + rng.uniform(-hum, hum)) * SR)) if e > 0 else 0; j = min(len(x), len(s.L) - i); a = (pan + 1) * np.pi / 4; s.L[i:i + j] += x[:j] * g * np.cos(a) * 1.41; s.R[i:i + j] += x[:j] * g * np.sin(a) * 1.41; s.S[i:i + j] += x[:j] * g * send
    def mel(s, ins, bar, txt, g=1.0, pan=0.0, send=.3, tr=0, leg=.95, ok=8):
        e = bar * 8
        for k, tk in enumerate(txt.replace('|', ' ').split()):
            n, l = tk.split(':') if ':' in tk else (tk, '1'); l = float(l)
            if n != '-': s.put(ins(round(m2h(nn(n) + tr), 3), round(l * s.e * leg + .02, 4)), e, g * (1.06 if e % 2 == 0 else .94), pan, send)
            e += l
        assert abs((e - bar * 8) / 8 - round((e - bar * 8) / 8)) < 1e-6, (txt[:60], (e - bar * 8) / 8); return int(round((e - bar * 8) / 8))
    def pat(s, bar, nb, k, p, g=1.0, pan=0.0, send=.08):   # p = 16 semicorcheas, 0-9 = fuerza
        for b in range(nb):
            for i, c in enumerate(p):
                if c != '.': s.put(D[k], (bar + b) * 8 + i * 8 / len(p), g * int(c) / 9 * rng.uniform(.93, 1.05), pan, send, .002)
    def out(s, name, wet=.5, d=.9):
        ir = lambda q: (lambda x: x / np.sqrt((x ** 2).sum()))(lp(np.random.default_rng(q).standard_normal(int(d * SR)) * np.exp(-T(d) * 6.9 / d), 4200)); L = s.L + wet * fftconvolve(s.S, ir(1))[:len(s.L)]; R = s.R + wet * fftconvolve(s.S, ir(2))[:len(s.L)]; o = []
        for x in (L, R): y = x[:s.n].copy(); tl = x[s.n:]; y[:len(tl)] += tl; o.append(y)
        x = np.stack(o, 1); x = np.stack([hp(np.concatenate([x[-SR:, i], x[:, i]]), 32)[SR:] for i in (0, 1)], 1); rms = np.sqrt((x ** 2).mean()); x = np.tanh(x * (.17 / rms) * 1.15) / 1.0; x *= .89 / np.abs(x).max(); w = wave.open(f'/tmp/{name}.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f'/tmp/{name}.wav', '-c:a', 'libvorbis', '-q:a', '4', f'../../audio/{name}.ogg'], check=True); print(name, f'{s.n / SR:.1f}s rms={np.sqrt((x ** 2).mean()):.3f}')
def strum(cs, d, br=.5, ins=ks, sp=.011): return mix(*[at(ins(round(m2h(n), 3), d, br, .990), i * sp) for i, n in enumerate(cs)]) * .45
def walk(s, bar, prog, g, ins=tuba):    # bajo caminante
    for b, c in enumerate(prog):
        r, iv = chord(c); nx, _ = chord(prog[(b + 1) % len(prog)]); lo = 36 + (r - 4) % 12 + 4 - 0; seq = [lo, lo + iv[1], lo + iv[2], (36 + (nx - 4) % 12 + 4) + (1 if rng.random() < .5 else -1)]
        for i, n in enumerate(seq): s.put(ins(round(m2h(n), 3), round(s.e * 1.85, 4)), (bar + b) * 8 + i * 2, g, 0, .05)
def batalla1():   # ska de piratas
    s = Song(172, 32); A = 'Am Am Dm E7 Am F E7 Am'.split(); B = 'F G C Am F G E7 E7'.split(); C = 'Dm Dm Am Am Dm Dm E7 E7'.split(); P = A + B + A + C; walk(s, 0, P, .85)
    for b, c in enumerate(P):
        v = voic(c, 60)
        for i in (1, 3, 5, 7): s.put(strum(tuple(v), .13, .8), b * 8 + i, .55, -.45, .15); s.put(mix(*[organ(round(m2h(n), 3), .10) for n in v]), b * 8 + i, .24, .4, .15)
    a = 'E4 A4 C5 E5:2 D5 C5 B4 | A4:2 - A4 B4 C5 D5 D#5 | F5:3 E5 D5:2 F5:2 | E5:3 D5 B4:2 G#4:2 | E4 A4 C5 E5:2 D5 C5 E5 | F5:2 - C5 A4 C5 F5 A5 | G#5:2 E5 D5 B4 D5 G#4 B4 | A4 - E5 - A4:2 -:2'; bb = 'A5:2 F5 A5:2 G5 F5:2 | G5:2 D5 G5:2 F5 D5:2 | E5:2 C5 E5 G5:2 E5:2 | C5 B4 A4:2 - E5 D5 C5 | A4 C5 F5:2 E5 F5 A5:2 | G5 F5 D5:2 B4 D5 G5:2 | E5 - E5 - E5 D5 C5 B4 | G#4 B4 D5 E5 G#5:2 -:2'
    s.mel(horn, 0, a, .75, .1); s.mel(kazoo, 8, bb, .62, -.1); s.mel(horn, 8, 'C5:2 -:6 | B4:2 -:6 | -:4 G4 C5 E5:2 | -:4 A4:2 C5:2 | C5:2 -:6 | B4:2 -:6 | G#4 - G#4 - G#4:4 | B4:4 D5:2 -:2', .5, .3); s.mel(horn, 16, a, .75, .1); s.mel(marimba, 16, a, .5, .5, tr=12); s.mel(kazoo, 16, a, .25, -.4, tr=-12)
    s.mel(silbo, 24, 'D5 F5 A5:3 G5 F5 E5 | D5:4 -:4 | C5 E5 A5:3 G5 E5 C5 | A4:4 -:4 | D5 F5 A5:2 B5 A5 F5 D5 | F5:3 D5 A4:2 D5:2 | E5:2 G#5:2 B5:2 G#5:2 | E5 E5 E5 - E5 -:3', .62, 0, .5)
    for b in (25, 27): s.mel(horn, b, 'F4 - A4 - D5 D5 - -' if b == 25 else 'E4 - A4 - C5 C5 - -', .6, .3)
    s.pat(0, 31, 'k', '9...9...9...9...', .75); s.pat(0, 31, 's', '....9.......9...', .62, .08, .15); s.pat(0, 32, 'h', '5.9.5.9.5.9.5.95', .42, .3); s.pat(0, 1, 'z', '9...............', .4, -.2); s.pat(8, 1, 'z', '9...............', .4, .2); s.pat(16, 1, 'z', '9...............', .4, -.2); s.pat(24, 7, 'x', '..9..9..9..9..9.', .5, -.3); s.pat(15, 1, 'w', '........9.97.977', .6, .2); s.pat(31, 1, 's', '9.9.9...9.779999', .55); s.pat(31, 1, 'k', '9...9...9...9...', .75); s.out('batalla1')
def batalla2():   # cumbia volcánica
    s = Song(108, 24); A = 'Dm Dm A7 A7 A7 A7 Dm Dm'.split(); B = 'Gm Dm A7 Dm Gm Dm A7 Dm'.split(); C = 'Dm C Bb A7 Dm C Bb A7'.split(); P = A + B + C
    for b, c in enumerate(P):
        r, iv = chord(c); lo = 36 + (r - 3) % 12 + 3; v = voic(c, 58)
        for h in (0, 4):
            for i, n, l in ((0, lo, 1.7), (2, lo + iv[1], .85), (3, lo + iv[2], .85)): s.put(slap(round(m2h(n), 3), round(s.e * l, 4)), b * 8 + h + i, .95, 0, .04)
        for i in (1, 3, 5, 7): s.put(strum(tuple(v), .16, .7), b * 8 + i, .5, .45, .15)
        for i in (2, 6): s.put(mix(*[acord(round(m2h(n), 3), .2) for n in v]), b * 8 + i, .22, -.45, .15)
    a = 'D5 F5 A5 F5 D5 F5 A5:2 | A5 G5 F5 E5 F5:2 D5:2 | E5 G5 A5 G5 E5 G5 A5:2 | A5 G5 F5 E5 C#5:2 A4:2 | E5 G5 A#5 A5 G5 F5 E5:2 | A5 G5 F5 G5 E5:2 C#5:2 | D5 F5 A5 D6 A5 F5 D5:2 | A4 C#5 D5:2 -:4'
    b = 'A#5:3 A5 G5:2 D5:2 | A5:3 G5 F5:2 D5:2 | G5 F5 E5 F5 G5 E5 C#5:2 | F5 E5 D5:2 A4:2 -:2 | A#5 A#5 A5 A#5 G5:2 A#5:2 | A5 A5 G5 A5 F5:2 A5:2 | G5 F5 E5 D5 C#5 E5 A5:2 | D5:2 - D5 D5:2 -:2'
    s.mel(acord, 0, a, .8, .12); s.mel(acord, 0, a, .28, -.2, tr=-12); s.mel(silbo, 8, b, .55, 0, .4); s.mel(acord, 8, b, .42, .3, tr=-12); m = 'D5 A4 F5 A4 D5 A4 F5 E5 | C5 G4 E5 G4 C5 G4 E5 D5 | A#4 F4 D5 F4 A#4 F4 D5 C5 | A4 E4 C#5 E4 G4 E4 C#5 E5 |'; s.mel(marimba, 16, (m * 2).strip('| '), .8, -.2); s.mel(horn, 16, ('A4 - A4 D5 - - - - | G4 - G4 C5 - - - - | F4 - F4 A#4 - A#4 - - | E4 G4 A4 C#5 E5:2 -:2 |' * 2).strip('| '), .62, .25); s.mel(horn, 7, '-:4 D5 - D5 -', .5, .3); s.mel(horn, 15, '-:4 A4 - D5 -', .5, .3)
    s.pat(0, 24, 'k', '9.......9.......', .8); s.pat(0, 24, 'g', '9...9...9...9...', .5, .35); s.pat(0, 24, 'r', '..7...7...7...7.', .5, .35); s.pat(0, 24, 'r', '...7...7...7...7', .4, .35); s.pat(0, 24, 'l', '......9.......99', .6, -.35, .15); s.pat(0, 24, 'u', '..9.....9.9.....', .5, -.3, .15); s.pat(0, 24, 'm', '5.7.5.7.5.7.5.7.', .5, -.5); s.pat(8, 16, 'b', '9...7...9...7...', .34, .2); s.pat(16, 7, 't', '...9..9....9.99.', .5, .3, .2); s.pat(16, 8, 's', '....7.......7...', .4); s.pat(23, 1, 't', '9.9999.9.99.9999', .55, .3, .2); s.pat(7, 1, 't', '..........9.9999', .5, .3, .2); s.pat(16, 1, 'z', '9...............', .4); s.out('batalla2')
def batalla3():   # disco funk
    s = Song(122, 24); A = 'Em7 A7 Cmaj7 B7'.split() * 2; B = 'Am7 D7 G C F#m7b5 B7 Em E7'.split(); P = A + B + A
    for b, c in enumerate(P):
        r, iv = chord(c); lo = 28 + (r - 4) % 12; v = voic(c, 62)
        for i in range(8): n = lo + 12 * (i % 2) if i != 7 else lo + iv[2]; s.put(slap(round(m2h(n), 3), round(s.e * (.8 if i % 2 else .95), 4)), b * 8 + i, .95 if i % 2 == 0 else .8, 0, .03)
        for i in (.5, 1.5, 3, 4.5, 5.5, 7): s.put(strum(tuple(v), .09, 1.0, ks, .003), b * 8 + i, .55, .5, .1)
        s.put(pad(tuple(round(m2h(n), 3) for n in v), round(8 * s.e, 4)), b * 8, .75 if 8 <= b < 16 else .45, -.25, .5)
    a = 'B4 - E5 - G5 F#5 E5 D5 | E5:3 C#5 A4:2 -:2 | E5 - G5 - B5 A5 G5 E5 | F#5:3 D#5 B4:2 -:2 | B4 - E5 - G5 F#5 E5 G5 | A5:3 G5 E5:2 C#5:2 | C5 E5 G5 B5 A5 G5 F#5 E5 | D#5 F#5 B5:2 -:4'; bb = 'C6:4 B5:2 A5:2 | A5:3 F#5 D5:4 | B5:4 A5:2 G5:2 | G5:3 E5 C5:4 | A5:2 C6:2 B5:2 A5:2 | F#5:2 A5:2 G5 F#5 D#5:2 | E5 - E5 G5 E5 - D5 E5 | G#4 B4 D5 E5 G#5:2 -:2'
    s.mel(horn, 0, a, .72, .1); s.mel(fiddle, 8, bb, .62, -.15, .5); s.mel(fiddle, 8, bb, .35, .3, .5, tr=-12); s.mel(horn, 16, a, .72, .1); s.mel(horn, 16, a, .35, -.35, tr=-12); s.mel(glock, 16, a, .35, .5, .5, tr=12); s.mel(horn, 8, 'E5 - - E5 - - - - | F#5 - - F#5 - - - - | G5 - - G5 - - - - | E5 - - E5 - - - - | E5 - - E5 - - - - | D#5 - - D#5 - - - - | G5 - - G5 - - - - | E5 E5 - E5 - E5 E5 -', .4, .4, tr=-12)
    s.pat(0, 24, 'k', '9...9...9...9...', .9); s.pat(0, 24, 'c', '....9.......9...', .5, .1, .2); s.pat(0, 24, 's', '....7.......7...', .45); s.pat(0, 24, 'o', '..9...9...9...9.', .34, .3); s.pat(0, 24, 'h', '6.565.565.565.56', .3, .3); s.pat(8, 16, 'b', '9..9..9...9.9...', .26, -.4); s.pat(16, 8, 'u', '..9..9.9..9..9.9', .38, -.5, .2); s.pat(7, 1, 's', '........9.9.9999', .5); s.pat(15, 1, 'w', '9..9..9.9.9.9999', .6); s.pat(23, 1, 's', '........9999.999', .5)
    for b in (0, 8, 16): s.pat(b, 1, 'z', '9...............', .45, -.2)
    s.out('batalla3', .55)
def tere(f, d): t = T(d); return (np.sin(ph(f * (1 + .02 * np.sin(2 * np.pi * 6.2 * t)) * (1 - .10 * np.exp(-t * 20)))) + .12 * np.sin(2 * ph(np.full(len(t), f)))) * lin(d, (0, 0), (.1, 1), (.85, .9), (1, 0)) * .5
def batalla4():   # country con visita extraterrestre
    s = Song(148, 32); A = 'G G C G G G D7 G'.split(); C = 'Em Em B7 B7 Em C D7 D7'.split(); P = A + A + C + A
    for b, c in enumerate(P):
        r, iv = chord(c); lo = 31 + (r - 7) % 12; v = voic(c, 62); w = voic(c, 67); roll = [w[0], w[1], w[2], w[0] + 12, w[1], w[2], w[0] + 12, w[1]]; q = 16 <= b < 24
        for h, n in ((0, lo), (4, lo + iv[2] if lo < 38 else lo + iv[2] - 12)): s.put(tuba(round(m2h(n), 3), round(s.e * 2.4, 4)), b * 8 + h, .95, 0, .04)
        for i in (2, 6): s.put(strum(tuple(v), .22, .6), b * 8 + i, .55, .4, .1)
        if not q:
            for i, n in enumerate(roll): s.put(ks(round(m2h(n), 3), .35, 1.0, .985, .08), b * 8 + i, .42 * (1.2 if i in (0, 3, 6) else .85), -.4, .1)
        else: s.put(pad(tuple(round(m2h(n), 3) for n in v), round(8 * s.e, 4)), b * 8, .5, 0, .5)
    a = 'G5 A5 B5 G5 D5 E5 G5 A5 | B5 D6 B5 A5 G5:2 B5:2 | C6 B5 C6 E6 C6 A5 G5 E5 | D5 E5 G5 A5 B5:2 G5:2 | G5 A5 B5 G5 D5 E5 G5 A5 | B5 D6 B5 A5 G5 E5 D5:2 | F#5 A5 D6 A5 C6 B5 A5 F#5 | G5 - G5 - G5:2 -:2'
    s.mel(fiddle, 0, a, .62, .1); s.mel(kazoo, 8, a, .5, -.1, tr=-12); s.mel(fiddle, 8, a, .32, .3); s.mel(tere, 16, 'E5:6 G5:2 | F#5:4 E5:4 | D#5:6 F#5:2 | B5:8 | G5:6 B5:2 | C6:6 A5:2 | F#5:4 A5:4 | D6:4 F#5:4', .62, 0, .7, leg=1.0); s.mel(fiddle, 24, a, .62, .15); s.mel(silbo, 24, a, .32, -.3); s.mel(marimba, 24, a, .4, .5)
    s.pat(0, 32, 'k', '9.......9.......', .75); s.pat(0, 32, 's', '....8.......8...', .42, .1); s.pat(0, 32, 'm', '6.796.796.796.79', .6, .35); s.pat(0, 16, 'x', '..6...6...6...6.', .3, -.3); s.pat(24, 8, 'c', '....9.......9...', .4, -.1, .2); s.pat(16, 8, 'b', '9.......7.......', .25, .4, .3); s.pat(15, 1, 's', '........99.99999', .45); s.pat(23, 1, 'w', '9..9..9.9.9.9999', .6); s.out('batalla4')
def menu():       # paseo silbado
    s = Song(116, 24, .30); A = 'F D7 Gm C7 F D7 C7 F'.split(); B = 'Bb Bdim F D7 G7 G7 C7 C7'.split(); P = A + B + A
    for b, c in enumerate(P):
        r, iv = chord(c); lo = 36 + (r - 3) % 12 + 3; v = voic(c, 62)
        for h, n in ((0, lo), (4, lo + iv[2] if lo < 43 else lo + iv[2] - 12)): s.put(tuba(round(m2h(n), 3), round(s.e * 2.2, 4)), b * 8 + h, .9, 0, .05)
        for i, g in ((2, 1), (3, .5), (6, 1), (7, .6)): s.put(strum(tuple(v), .24, .55), b * 8 + i, .6 * g, .35, .15)
    a = 'A5:2 G5 F5 C5:3 A4 | F#5:2 E5 D5 A4:2 C5:2 | A#4 D5 G5:2 F5 D5 A#4:2 | C5 E5 G5 A#5 A5 G5 E5:2 | A5:2 G5 F5 C5:3 A4 | F#5:2 A5 F#5 D5:2 C5:2 | A#4 E5 G5 A#5 A5 G5 E5 G5 | F5:2 C5 D5 F5:2 -:2'; bb = 'D5:2 F5:2 A#5:3 A5 | G#5:2 F5:2 D5:4 | C5:2 F5:2 A5:3 G5 | F#5:2 D5:2 C5:4 | B4 D5 F5 A5 G5:2 F5:2 | D5:2 B4:2 G4:4 | C5 E5 G5 A#5 C6:2 A#5:2 | G5 - E5 - C5:2 -:2'
    s.mel(silbo, 0, a, .7, 0, .5); s.mel(kazoo, 8, bb, .5, .1); s.mel(marimba, 8, bb, .4, -.4); s.mel(silbo, 16, a, .62, 0, .5); s.mel(glock, 16, a, .5, -.4, .5); s.mel(marimba, 16, 'C5:2 A4:2 F4:2 A4:2 | D5:2 A4:2 F#4:2 A4:2 | D5:2 A#4:2 G4:2 A#4:2 | E5:2 C5:2 A#4:2 C5:2 | C5:2 A4:2 F4:2 A4:2 | D5:2 A4:2 F#4:2 A4:2 | E5:2 C5:2 A#4:2 C5:2 | A4:2 C5:2 F4:2 -:2', .5, .4)
    s.pat(0, 24, 'k', '9.......9.......', .55); s.pat(0, 24, 'x', '....9.......9...', .4, .1); s.pat(0, 24, 'm', '5.7.5.7.5.7.5.7.', .6, .4); s.pat(8, 16, 'c', '....8.......8...', .32, -.2, .2); s.pat(15, 1, 'u', '........9.9.9.9.', .5, -.3); s.out('menu')
def podio():
    s = Song(126, 16); P = 'Bb Eb F Bb Bb Eb F7 Bb'.split() * 2
    for b, c in enumerate(P):
        r, iv = chord(c); lo = 34 + (r - 10) % 12; v = voic(c, 60)
        for i, n in ((0, lo), (3, lo), (4, lo + 7), (7, lo + 7)): s.put(tuba(round(m2h(n), 3), round(s.e * 1.3, 4)), b * 8 + i, .85, 0, .05)
        for i in (.5, 1.5, 2.5, 4, 5, 6.5, 7.5): s.put(strum(tuple(v), .12, .8, ks, .006), b * 8 + i, .5, .4, .12)
    a = 'F4 A#4 D5 F5:3 D5 F5 | G5:3 D#5 A#4:2 D#5:2 | F5 C5 A4 C5 F5:2 D#5:2 | D5:3 C5 A#4:4 | F5 F5 D5 A#5:3 A5 G5 | G5:2 A#5:2 G5 F5 D#5:2 | A5 G5 F5 D#5 C5:2 A4:2 | A#4 D5 F5 - A#5:2 -:2'
    s.mel(horn, 0, a, .75, 0); s.mel(horn, 0, a, .35, .35, tr=-12); s.mel(silbo, 8, a, .5, 0, .5); s.mel(horn, 8, a, .5, -.2, tr=-12); s.mel(marimba, 8, a, .5, .4); s.pat(0, 16, 'k', '9..99..99..99..9', .7); s.pat(0, 16, 's', '9.7.97.7.7.97.77', .24, .1, .15); s.pat(0, 16, 'm', '7579757975797579', .6, .4); s.pat(0, 16, 'b', '9.9..9.9.9..9.9.', .28, -.35); s.pat(0, 16, 'l', '......99......99', .5, -.4); s.pat(0, 1, 'z', '9...............', .5); s.pat(8, 1, 'z', '9...............', .5); s.pat(15, 1, 'w', '9..9..9.9.9.9999', .55); s.out('podio')
if __name__ == '__main__':
    L = sys.argv[1:] or ['batalla1', 'batalla2', 'batalla3', 'batalla4', 'menu', 'podio']
    with Pool(4) as p: r = [p.apply_async(globals()[x]) for x in L]; [x.get() for x in r]
