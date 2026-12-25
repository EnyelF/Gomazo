# control objetivo del audio: afinación de cada instrumento, acordes por compás, costura del bucle, niveles de efectos
from music import *; import glob, wave, os
def f0(x, f):   # autocorrelación cerca de f
    x = x[int(.08 * SR):int(.4 * SR)]; F = np.fft.rfft(x, 1 << 19); P = np.abs(F); fr = np.fft.rfftfreq(1 << 19, 1 / SR); s = np.linspace(.94, 1.06, 481); sc = [sum(np.interp(f * k * q, fr, P) for k in (1, 2, 3)) for q in s]; return 1200 * np.log2(s[int(np.argmax(sc))])
for nm, ins, n in [('ks', ks, 'A4'), ('ks', ks, 'E3'), ('slap', slap, 'A2'), ('tuba', tuba, 'A2'), ('horn', horn, 'A4'), ('marimba', marimba, 'A4'), ('silbo', silbo, 'A5'), ('kazoo', kazoo, 'A4'), ('acord', acord, 'A4'), ('fiddle', fiddle, 'A4'), ('tere', tere, 'A4')]: print(f'{nm}:{f0(ins(hz(n), .6), hz(n)):+.0f}c', end=' ')
print()
PR = {'batalla1': ('Am Am Dm E7 Am F E7 Am F G C Am F G E7 E7 Am Am Dm E7 Am F E7 Am Dm Dm Am Am Dm Dm E7 E7'), 'batalla2': 'Dm Dm A7 A7 A7 A7 Dm Dm Gm Dm A7 Dm Gm Dm A7 Dm Dm C Bb A7 Dm C Bb A7', 'batalla3': 'Em7 A7 Cmaj7 B7 Em7 A7 Cmaj7 B7 Am7 D7 G C F#m7b5 B7 Em E7 Em7 A7 Cmaj7 B7 Em7 A7 Cmaj7 B7', 'batalla4': 'G G C G G G D7 G G G C G G G D7 G Em Em B7 B7 Em C D7 D7 G G C G G G D7 G', 'menu': 'F D7 Gm C7 F D7 C7 F Bb Bdim F D7 G7 G7 C7 C7 F D7 Gm C7 F D7 C7 F', 'podio': 'Bb Eb F Bb Bb Eb F7 Bb Bb Eb F Bb Bb Eb F7 Bb'}
for k, p in PR.items():
    w = wave.open(f'/tmp/{k}.wav'); x = np.frombuffer(w.readframes(w.getnframes()), '<i2').reshape(-1, 2) / 32768; m = x.mean(1); p = p.split(); L = len(m) // len(p); r = []
    for b, c in enumerate(p):
        F = np.abs(np.fft.rfft(m[b * L:(b + 1) * L] * np.hanning(L))) ** 2; fr = np.fft.rfftfreq(L, 1 / SR); i = (fr > 60) & (fr < 1500); pc = np.round(69 + 12 * np.log2(fr[i] / 440)).astype(int) % 12; ch = np.bincount(pc, F[i], 12); a, iv = chord(c); r.append(sum(ch[(a + j) % 12] for j in iv) / ch.sum())
    j = np.abs(np.diff(m)).max(); print(k, 'energía dentro del acorde: media %.2f, mínimo %.2f (compás %d)' % (np.mean(r), min(r), int(np.argmin(r)) + 1), 'costura %.3f de %.3f' % (abs(m[0] - m[-1]), j), 'pico %.2f' % np.abs(x).max())
o = []
for f in sorted(glob.glob('../../audio/*.wav')):
    w = wave.open(f); x = np.frombuffer(w.readframes(w.getnframes()), '<i2') / 32768; P = np.abs(np.fft.rfft(x)) ** 2; c = (P * np.fft.rfftfreq(len(x), 1 / SR)).sum() / P.sum(); o.append(f'{os.path.basename(f)[:-4]} {len(x) / SR:.2f}s {c:.0f}Hz rms{np.sqrt((x ** 2).mean()):.2f}' + (' NAN' if not np.isfinite(x).all() else ''))
print(' | '.join(o))
