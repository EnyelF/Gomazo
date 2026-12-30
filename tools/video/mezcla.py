# Mezcla del tráiler: música + sonido propio de cada toma + golpes del montaje.
# uso: python3 mezcla.py carpeta_hd musica.wav salida.wav [vertical]
import sys, os, re, subprocess, wave, numpy as np
HD, MUS, OUT = sys.argv[1:4]; SR = 44100; F = SR // 60; VERT = len(sys.argv) > 4 and sys.argv[4] == 'vertical'; FIN = 1520 if VERT else 4140; AQ = os.path.dirname(os.path.abspath(__file__)); AU = AQ + '/../../audio/'; n = (FIN + 20) * F; fx = np.zeros((n, 2)); rng = np.random.default_rng(3)
def lee(p, ini=0.0, dur=None):
    r = subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(ini), '-i', p] + (['-t', str(dur)] if dur else []) + ['-vn', '-f', 's16le', '-ac', '2', '-ar', str(SR), '-'], capture_output=True, check=True); return np.frombuffer(r.stdout, '<i2').reshape(-1, 2) / 32768.0
def pon(x, cuadro, db=0.0):
    i = int(cuadro * F); j = min(len(x), n - i); fx[i:i + j] += x[:j] * 10 ** (db / 20)
def son(nom, cuadro, db=0.0, tono=1.0, pan=0.0):
    x = lee(AU + nom + '.wav'); m = int(len(x) / tono); k = np.arange(m) * tono; x = np.stack([np.interp(k, np.arange(len(x)), x[:, c]) for c in (0, 1)], 1); pon(x * [np.cos((pan + 1) * np.pi / 4) * 1.41, np.sin((pan + 1) * np.pi / 4) * 1.41], cuadro, db)
def silbido(cuadro, d=.42):   # algo que cae
    t = np.arange(int(d * SR)) / SR; fr = 1900 * (420 / 1900) ** (t / d) * (1 + .012 * np.sin(2 * np.pi * 7 * t)); z = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.minimum(1, t / .02) * np.minimum(1, (d - t) / .02) * .32; pon(np.stack([z, z], 1), cuadro)
CUENTA = []; CORTES = []
for l in open(AQ + ('/cortes_vertical.txt' if VERT else '/cortes.txt')):
    if l[0] == '!': CUENTA = [int(x) for x in l[1:].split()]
    if l[0] in '#!' or not l.strip(): continue
    t, d, s, off = l.split('|')[:4]; t, d, off = int(t), int(d), int(off); CORTES.append(t); mar = int(re.search(r'MARCA (\d+)', open(f'{HD}/{s}.log').read()).group(1)); x = lee(f'{HD}/{s}.avi', (mar + off) / 60, d / 60).copy(); a = min(len(x), int(.004 * SR)); b = min(len(x), int(.09 * SR)); x[:a] *= np.linspace(0, 1, a)[:, None]
    sigue = s == '12_carga' and off == 0
    if not sigue: x[-b:] *= np.linspace(1, 0, b)[:, None]
    if s == '00_tarde': x *= np.interp(np.arange(len(x)) / F, [230, 246, 279.5, 280.5], [1, .32, .32, 1])[:, None]   # la carga suena más bajo para que el golpe sorprenda
    if s == 'v00_tarde': x *= np.interp(np.arange(len(x)) / F, [55, 68, 98.5, 99.5], [1, .32, .32, 1])[:, None]
    pico = np.abs(x).max(); rms = np.sqrt((x ** 2).mean()); tope = (.30 if t < 160 or t >= 960 else .185) if VERT else .30 if t < 800 or t >= 3360 else (.19 if t < 1120 or 1760 <= t < 2400 else .145)   # en las peleas grandes manda la música
    g = {'00_tarde': 2.0}.get(s, 0.0) + min(0.0, 20 * np.log10(tope / rms)); print(f'{s:14s} pico {pico:.2f} rms {rms:.3f} ajuste {g:+.1f} dB'); pon(x, t, g)
def trailer():
    for t, g, p in ((320, -3, 1.0), (340, -2, 1.08), (360, 0, .9)): son('bigpunch', t, g, p)
    son('bigpunch', 281, -2, .8); son('boom', 281, -7); son('boom', 360, -5); son('v_scream0', 361, -8, 1.5, .4); son('pop_grande', 400, -8)
    for t in (480, 1120, 1760, 2400): son('ui_wipe', t - 12, -7)
    for i in range(8): son('plop', 480 + i * 10, -5, .8 * 2 ** (i * 2 / 12), -.7 + .2 * i)
    son('pop_grande', 494, -10)
    for i, (v, p) in enumerate((('v_rage0', .92), ('v_jump0', .8), ('v_fear0', 1.5), ('v_punch0', .72), ('v_jump1', 1.15), ('v_rage1', .85), ('v_scream1', 1.4), ('v_hurt0', 1.25), ('v_kick0', 1.02), ('v_jump0', 1.08))): son(v, 600 + i * 20, -4, p, .4 if i % 2 == 0 else -.4); son('whoosh_s', 599 + i * 20, -9)
    for t in (800, 880, 960, 1040): son('thud', t, -5); son('whoosh', t - 2, -10)
    for t in (1360, 1440, 1520, 1600, 1680, 1840, 1920, 1960, 2000, 2080, 2160, 2200, 2280, 2320, 2360, 2480, 2560, 2640, 2720, 2800, 2880, 2960, *range(3040, 3360, 40)): son('whoosh_s', t - 2, -13, 1 + .1 * rng.uniform(-1, 1))
    son('boom', 3680, -7)
    for i in range(8): son('pop', 3682 + i * 5, -8, .8 * 2 ** (i * 2 / 12), -.5 + .14 * i)
    son('pop_grande', 3760, -9)
    for i in range(3): son('plop', 3840 + i * 20, -7, 1 + .15 * i)
    silbido(4021)
    son('plaf', 4046, 0); son('bigpunch', 4046, -5, .85); son('pato_n', 4062, 0, 1.15); son('pato_n', 4074, -3, 1.3)
def vertical():
    son('bigpunch', 100, -2, .8); son('boom', 100, -6); ESC = [0, 2, 4, 5, 7, 9, 11]
    for i, c in enumerate(CUENTA): son('dulce', c + 1, -8, .7 * 2 ** ((ESC[i % 7] + 12 * (i // 7)) / 12))   # cada desgracia suena un poco más aguda
    for t in CORTES[1:]: son('whoosh_s', t - 2, -12, 1 + .1 * rng.uniform(-1, 1))
    son('boom', 960, -9); son('bigpunch', 1106, -3, .8); son('boom', 1200, -7)
    for i in range(8): son('pop', 1202 + i * 4, -8, .8 * 2 ** (i * 2 / 12), -.5 + .14 * i)
    son('pop_grande', 1240, -9); silbido(1295); son('plaf', 1320, 0); son('bigpunch', 1320, -5, .85); son('pato_n', 1336, 0, 1.15); son('pato_n', 1348, -4, 1.3); son('pop_grande', 1364, -8)
    son('whoosh', 1438, -6); son('v_rage0', 1441, -7, 1.0, -.4); son('v_punch0', 1443, -7, .9, .4); son('v_rage1', 1445, -9, 1.2, .1); son('pato_n', 1466, -1, 1.55)
vertical() if VERT else trailer()
mus = lee(MUS); m = np.zeros((n, 2)); m[:min(n, len(mus))] = mus[:n]
env = np.abs(fx).max(1); k = int(.02 * SR); e = np.convolve(env, np.ones(k) / k, 'same'); y = np.zeros(n // 441 + 1); v = 0.0   # la música baja cuando hay un golpe fuerte
for i in range(len(y)): q = e[min(n - 1, i * 441)]; v = max(q, v * .93); y[i] = v
duck = 1 / (1 + 1.1 * np.clip(np.interp(np.arange(n), np.arange(len(y)) * 441, y) - .12, 0, .6)); o = m * .78 * duck[:, None] + fx * .8; fin = int((1492 if VERT else 4100) * F); o[fin:] *= np.interp(np.arange(n - fin), [0, (27 if VERT else 34) * F], [1, 0])[:, None]; o = np.tanh(o * 1.05); o *= .92 / np.abs(o).max(); o = o[:FIN * F]
w = wave.open(OUT, 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((o * 32767).astype('<i2').tobytes()); w.close()
rm = lambda x, i: np.sqrt((x[i * 80 * F:(i + 1) * 80 * F] ** 2).mean()); print('compás: música/efectos', ' '.join(f'{i}:{rm(m * .78 * duck[:, None], i):.2f}/{rm(fx * .8, i):.2f}' for i in range(FIN // 80)))
