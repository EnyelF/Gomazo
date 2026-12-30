# Tema del tráiler: silbido tranquilo, frenazo, ska de batalla y final. 180 pulsos por minuto: 1 compás = 80 cuadros a 60 fps.
# uso: python3 musica.py salida.wav [vertical]
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../audio')); from music import *
VERT = len(sys.argv) > 2 and sys.argv[2] == 'vertical'; BARS = 19 if VERT else 52; s = Song(180, BARS)
A = 'Am Am Dm E7 Am F E7 Am'.split(); B = 'F G C Am F G E7 E7'.split(); C = 'Dm Dm Am Am Dm Dm E7 E7'.split()
a = 'E4 A4 C5 E5:2 D5 C5 B4 | A4:2 - A4 B4 C5 D5 D#5 | F5:3 E5 D5:2 F5:2 | E5:3 D5 B4:2 G#4:2 | E4 A4 C5 E5:2 D5 C5 E5 | F5:2 - C5 A4 C5 F5 A5 | G#5:2 E5 D5 B4 D5 G#4 B4 | A4 - E5 - A4:2 -:2'
b = 'A5:2 F5 A5:2 G5 F5:2 | G5:2 D5 G5:2 F5 D5:2 | E5:2 C5 E5 G5:2 E5:2 | C5 B4 A4:2 - E5 D5 C5 | A4 C5 F5:2 E5 F5 A5:2 | G5 F5 D5:2 B4 D5 G5:2 | E5 - E5 - E5 D5 C5 B4 | G#4 B4 D5 E5 G#5:2 -:2'
c = 'D5 F5 A5:3 G5 F5 E5 | D5:4 -:4 | C5 E5 A5:3 G5 E5 C5 | A4:4 -:4 | D5 F5 A5:2 B5 A5 F5 D5 | F5:3 D5 A4:2 D5:2 | E5:2 G#5:2 B5:2 G#5:2 | E5 E5 E5 - E5 -:3'
def bars(t, i, j): return ' | '.join(x.strip() for x in t.split('|')[i:j])
def banda(bar, P, k=1.0, hat='5.9.5.9.5.9.5.95'):   # bajo caminante, contratiempos y batería
    walk(s, bar, P, .85 * k); n = len(P)
    for i, ch in enumerate(P):
        v = voic(ch, 60)
        for e in (1, 3, 5, 7): s.put(strum(tuple(v), .13, .8), (bar + i) * 8 + e, .55 * k, -.45, .15); s.put(mix(*[organ(round(m2h(q), 3), .10) for q in v]), (bar + i) * 8 + e, .24 * k, .4, .15)
    s.pat(bar, n, 'k', '9...9...9...9...', .78 * k); s.pat(bar, n, 's', '....9.......9...', .62 * k, .08, .15); s.pat(bar, n, 'h', hat, .42 * k, .3); s.pat(bar, 1, 'z', '9...............', .45, -.2)
def golpe(e, notas, g=1.0, d=.35, z=True):   # tutti
    f = round(d, 3)
    for n in notas.split(): s.put(horn(round(m2h(nn(n)), 3), f), e, .62 * g, .1, .35, 0); s.put(horn(round(m2h(nn(n) - 12), 3), f), e, .4 * g, -.3, .3, 0)
    s.put(tuba(round(m2h(nn(notas.split()[0]) - 24), 3), f + .1), e, 1.0 * g, 0, .1, 0); s.put(D['k'], e, .9 * g, 0, .1, 0); s.put(D['s'], e, .7 * g, .05, .25, 0)
    if z: s.put(D['z'], e, .6 * g, -.15, .3, 0)
def remate(e0, d):   # casi sin música: mandan los efectos. e0 = donde arranca, d = corrimiento de la luna y el gomerazo
    s.put(D['w'], e0, 1.0, 0, .5, 0); s.put(D['z'], e0, .6, 0, .5, 0); s.put(tuba(round(m2h(nn('A1') + 12), 3), 1.1), e0, 1.0, 0, .3, 0)
    for e in (338, 340, 341, 342, 343) if d == 0 else (): s.put(D['w'], e, .55 if e < 341 else .7, .1, .4, 0)
    s.put(pad(tuple(round(m2h(nn(n)), 3) for n in ('A3', 'C4', 'E4')), 1.5), e0, .8, 0, .6)
    s.put(silbo(m2h(nn('E6')), .42) * np.linspace(1, .4, int(.42 * SR)), 346.2 + d, .35, 0, .8)
    for e, n, l in ((348, 'E5', 1), (349, 'G#5', 1), (350, 'B5', 1.4)): s.put(tere(round(m2h(nn(n)), 3), round(l * s.e, 3)), e + d, .5, 0, .9)
    for e in (356, 356.5, 357, 357.5, 358): s.put(ks(round(m2h(nn('A2') + (e - 356) * 5), 3), .3, .7), e + d, .55, 0, .3)
    for e, n, l in ((364, 'D5', 1), (365, 'C#5', 1), (366, 'C5', 1), (367, 'B4', 1)): s.put(horn(round(m2h(nn(n) - 12), 3), round(l * s.e * (1 if e < 367 else 1.0), 3), .8, 3.5), e + d, .65, 0, .4)
def trailer():
    # 0-3: una tarde tranquila (el chile entra en la corchea 20, pega en la 28)
    for e, n, l in ((0, 'E5', 2), (2, 'G5', 1), (3, 'C6', 2.6), (6, 'A5', 1), (7, 'G5', 1), (8, 'E5', 3), (12, 'F5', 1), (13, 'A5', 1), (14, 'G5', 1), (15, 'E5', 1), (16, 'D5', 2), (18, 'G5', 1.6)): s.put(silbo(round(m2h(nn(n)), 3), round(l * s.e * .97 + .02, 3)), e, .62, 0, .7)
    for bar, ch in ((0, 'C'), (1, 'Am'), (2, 'G')):
        v = voic(ch, 60); r, iv = chord(ch); lo = 36 + (r - 4) % 12 + 4
        for h in ((0, 4) if bar < 2 else (0,)): s.put(ks(round(m2h(lo + (iv[2] if h else 0)), 3), .7, .4), bar * 8 + h, .7, 0, .2)
        for h in ((2, 3, 6, 7) if bar < 2 else (2, 3)): s.put(strum(tuple(v), .4, .45), bar * 8 + h, .42 if h % 4 == 2 else .26, .3, .3)
    s.put(marimba(m2h(nn('C6'))), 10, .35, .4, .5); s.put(marimba(m2h(nn('E6'))), 11, .35, .4, .5)
    for e, n in ((20, 'D2'), (22, 'D#2'), (24, 'D2'), (25, 'D#2'), (26, 'E2')): s.put(tuba(round(m2h(nn(n) + 12), 3), .22 if e < 26 else .3), e, .95, 0, .35)
    # 4-5: el logo: GO-MA-ZO
    for i in range(6): s.put(D['w'], 29 + i * .5, .45 + .09 * i, -.4 + .16 * i, .2, 0)
    golpe(32, 'A4 C5 E5', .9, .26); golpe(34, 'C5 E5 A5', .95, .26); golpe(36, 'E5 G#5 B5 D6', 1.15, .9)
    for i in range(8): s.put(D['s'], 40 + i, .25 + .045 * i, .1, .15, 0); s.put(D['w'], 40 + i, .2 + .05 * i, -.2, .15, 0)
    s.mel(horn, 5, 'E4 G#4 B4 D5 E5 F5 F#5 G#5', .5, .1); s.pat(5, 1, 'k', '9...9...9.9.9999', .6)
    # 6-13: jugadores y movidas · 14-21: arenas · 22-29: armas
    banda(6, A); s.mel(horn, 6, a, .75, .1)
    banda(14, B); s.mel(kazoo, 14, b, .62, -.1); s.mel(horn, 14, 'C5:2 -:6 | B4:2 -:6 | -:4 G4 C5 E5:2 | -:4 A4:2 C5:2 | C5:2 -:6 | B4:2 -:6 | G#4 - G#4 - G#4:4 | B4:4 D5:2 -:2', .5, .3); s.pat(13, 1, 'w', '........9.97.977', .6, .2)
    banda(22, C); s.mel(silbo, 22, c, .66, 0, .5); s.pat(22, 7, 'x', '..9..9..9..9..9.', .5, -.3); s.mel(horn, 23, 'F4 - A4 - D5 D5 - -', .6, .3); s.mel(horn, 25, 'E4 - A4 - C5 C5 - -', .6, .3); s.mel(marimba, 26, bars(c, 4, 6), .4, .4, tr=12); s.pat(29, 1, 's', '9.9.9...9.779999', .55)
    # 30-41: minijuegos (sube la fiesta) y redoble
    banda(30, A, 1.04); s.mel(horn, 30, a, .75, .1); s.mel(marimba, 30, a, .55, .5, tr=12); s.mel(kazoo, 30, a, .28, -.4, tr=-12); s.pat(30, 8, 'c', '....9.......9...', .4, -.1, .2)
    banda(38, 'F G E7 E7'.split(), 1.04, '9.9.9.9.9.9.9.99'); s.mel(horn, 38, bars(b, 4, 6), .7, .1); s.mel(kazoo, 38, bars(b, 4, 6), .45, -.2)
    for i in range(16): k = i / 15; s.put(horn(round(m2h(nn('E4') + [0, 4, 7, 10][i % 4] + 12 * (i // 8)), 3), .13), 320 + i, .35 + .35 * k, .1, .25)
    for i in range(32): s.put(D['s'], 320 + i * .5, .15 + .5 * (i / 31) ** 1.4, .1 * (-1) ** i, .15, 0)
    remate(336, 0)   # 42-45
    # 46-49: final con todo
    banda(46, 'Am F E7 Am'.split(), 1.05); t = bars(a, 4, 8); s.mel(horn, 46, t, .78, .1); s.mel(marimba, 46, t, .55, .5, tr=12); s.mel(silbo, 46, t, .4, -.3, .5, tr=12); s.mel(kazoo, 46, t, .28, -.4, tr=-12); s.pat(46, 4, 'c', '....9.......9...', .4, -.1, .2); s.pat(49, 1, 'w', '........9.97.977', .6, .2)
    golpe(400, 'A4 C5 E5 A5', 1.1, .55)
def vertical():   # 19 compases: el golpe cae en la corchea 10 y no para hasta el remate
    for e, n, l in ((0, 'E5', 1.6), (2, 'G5', 1), (3, 'C6', 2.2), (6, 'A5', 1), (7, 'G5', 1), (8, 'E5', 1)): s.put(silbo(round(m2h(nn(n)), 3), round(l * s.e * .97 + .02, 3)), e, .62, 0, .7)
    for h, ch in ((0, 'C'), (2, 'C'), (3, 'C'), (4, 'Am'), (6, 'Am'), (7, 'Am')): s.put(strum(tuple(voic(ch, 60)), .4, .45), h, .4 if h % 2 == 0 else .26, .3, .3)
    for e, n in ((4, 'D2'), (5, 'D#2'), (6, 'D2'), (7, 'D#2'), (8, 'E2'), (9, 'E2')): s.put(tuba(round(m2h(nn(n) + 12), 3), .2), e, .95, 0, .3)
    golpe(10, 'A4 C5 E5', .85, .3)
    for i in range(6): s.put(D['s'], 13 + i * .5, .28 + .07 * i, .1, .15, 0); s.put(D['w'], 13 + i * .5, .25 + .08 * i, -.2, .15, 0)
    banda(2, A, 1.04); s.mel(horn, 2, a, .75, .1); s.mel(marimba, 2, a, .5, .5, tr=12); s.mel(kazoo, 6, bars(a, 4, 8), .28, -.4, tr=-12); s.pat(6, 6, 'c', '....9.......9...', .4, -.1, .2); s.pat(9, 1, 'w', '........9.97.977', .6, .2)
    banda(10, 'F G'.split(), 1.04, '9.9.9.9.9.9.9.99'); s.mel(horn, 10, bars(b, 4, 6), .7, .1); s.mel(kazoo, 10, bars(b, 4, 6), .45, -.2)
    for i in range(32): s.put(D['s'], 80 + i * .5, .12 + .42 * (i / 31) ** 1.4, .1 * (-1) ** i, .15, 0)
    remate(96, -248)
    banda(15, 'Am F E7'.split(), 1.05); t = bars(a, 4, 7); s.mel(horn, 15, t, .78, .1); s.mel(marimba, 15, t, .55, .5, tr=12); s.mel(silbo, 15, t, .4, -.3, .5, tr=12); s.mel(kazoo, 15, t, .28, -.4, tr=-12); s.pat(15, 3, 'c', '....9.......9...', .4, -.1, .2); s.pat(17, 1, 'w', '........9.97.977', .6, .2)
    golpe(144, 'A4 C5 E5 A5', 1.1, .55)
vertical() if VERT else trailer()
L, R = (x + .5 * fftconvolve(s.S, (lambda q: q / np.sqrt((q ** 2).sum()))(lp(np.random.default_rng(k).standard_normal(int(.9 * SR)) * np.exp(-T(.9) * 6.9 / .9), 4200)))[:len(x)] for k, x in ((1, s.L), (2, s.R)))
x = np.stack([hp(y, 32) for y in (L, R)], 1)[:int(BARS * 80 / 60 * SR)]; ref = np.sqrt((x[int((3 if VERT else 8) * SR):int((15 if VERT else 40) * SR)] ** 2).mean()); x = np.tanh(x * (.17 / ref) * 1.15); x *= .89 / np.abs(x).max()
w = wave.open(sys.argv[1], 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
print('dura %.2f s' % (len(x) / SR), 'rms por compás:', ' '.join('%.2f' % np.sqrt((x[int(k * 4 / 3 * SR):int((k + 1) * 4 / 3 * SR)] ** 2).mean()) for k in range(BARS)))
