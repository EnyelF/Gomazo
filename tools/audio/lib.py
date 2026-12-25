import numpy as np, subprocess
from scipy.signal import butter, sosfilt, lfilter, fftconvolve
from functools import lru_cache
SR = 44100
N = {'C':0,'C#':1,'Db':1,'D':2,'D#':3,'Eb':3,'E':4,'F':5,'F#':6,'Gb':6,'G':7,'G#':8,'Ab':8,'A':9,'A#':10,'Bb':10,'B':11}
def hz(n): return 440 * 2 ** ((N[n[:-1]] + 12 * (int(n[-1]) + 1) - 69) / 12) if isinstance(n, str) else n
def T(d): return np.arange(int(d * SR)) / SR
def lin(d, *pts):   # curva por puntos (t0..1, v)
    return np.interp(np.linspace(0, 1, int(d * SR)), [p[0] for p in pts], [p[1] for p in pts])
def ph(f): return 2 * np.pi * np.cumsum(f) / SR
def sin(f, d=None): return np.sin(ph(f)) if d is None else np.sin(2 * np.pi * f * T(d))
def dec(d, k): return np.exp(-T(d) * k)
def ad(d, a, k):    # ataque lineal y caída exponencial
    t = T(d); return np.minimum(1, t / max(a, 1e-4)) * np.exp(-np.maximum(0, t - a) * k)
def fade(x, a=.002, b=.01):
    x = x.copy(); n = min(int(a * SR), len(x) // 2); m = min(int(b * SR), len(x) // 2)
    if n: x[:n] *= np.linspace(0, 1, n)
    if m: x[-m:] *= np.linspace(1, 0, m)
    return x
rng = np.random.default_rng(7)
def noise(d): return rng.standard_normal(int(d * SR)) * .35
def lp(x, f, o=2): return sosfilt(butter(o, min(f, SR * .45), 'low', fs=SR, output='sos'), x)
def hp(x, f, o=2): return sosfilt(butter(o, f, 'high', fs=SR, output='sos'), x)
def bp(x, a, b, o=2): return sosfilt(butter(o, [a, min(b, SR * .45)], 'band', fs=SR, output='sos'), x)
def sweep_bp(x, fc, q=2.0, blk=256):   # pasabanda móvil (filtro de estado variable)
    fc = np.asarray(fc); lo = bd = 0.0; y = np.empty_like(x); f = 2 * np.sin(np.pi * np.minimum(fc, SR / 7) / SR); qi = 1 / q
    for i in range(len(x)):
        lo += f[i] * bd; h = x[i] - lo - qi * bd; bd += f[i] * h; y[i] = bd
    return y * qi
def mix(*xs):
    n = max(len(x) for x in xs); o = np.zeros(n)
    for x in xs: o[:len(x)] += x
    return o
def at(x, t): return np.concatenate([np.zeros(int(t * SR)), x])
def rev(x, d=.5, w=.25, c=5000, seed=1):
    r = np.random.default_rng(seed); ir = r.standard_normal(int(d * SR)) * np.exp(-T(d) * 6.9 / d); ir = lp(ir, c); ir /= np.sqrt((ir ** 2).sum()); y = fftconvolve(np.concatenate([x, np.zeros(len(ir))]), ir)[:len(x) + len(ir)]
    return np.concatenate([x, np.zeros(len(ir))]) + w * y
def sat(x, g=1.5): return np.tanh(x * g) / np.tanh(g)
def add(f, d, amps, detune=0.0, vib=(0, 0), ph0=0):  # síntesis aditiva
    t = T(d); fr = np.full(len(t), f) if np.isscalar(f) else f; fr = fr * (1 + vib[1] * np.sin(2 * np.pi * vib[0] * t) * np.minimum(1, t / .15)); p = ph(fr) * (1 + detune); o = np.zeros(len(t)); m = fr.max()
    for k, a in enumerate(amps, 1):
        if m * k > SR * .45: break
        o += a * np.sin(k * p + ph0 * k * 1.7)
    return o
# formantes (F1..F4) de una voz de juguete
V = {'a': (850, 1250, 2700, 3700), 'e': (500, 1850, 2600, 3600), 'i': (320, 2350, 3100, 3800), 'o': (480, 880, 2600, 3500), 'u': (330, 760, 2500, 3400), 'm': (250, 900, 2200, 3300)}
def voz(d, f0, vocales, env, breath=.06, rough=0.0, tilt=1.0, shift=1.12, nh=44):
    """f0 = [(t,Hz)…], vocales = [(t,'a')…]"""
    n = int(d * SR); x = np.linspace(0, 1, n); f = np.interp(x, *zip(*f0)); t = np.arange(n) / SR
    if rough: f = f * (1 + rough * .10 * np.sin(2 * np.pi * 31 * t) + rough * .05 * np.interp(t, np.arange(0, d + .02, .01), rng.standard_normal(len(np.arange(0, d + .02, .01)))))
    p = ph(f); F = [np.interp(x, [v[0] for v in vocales], [V[v[1]][i] * shift for v in vocales]) for i in range(4)]; o = np.zeros(n)
    G = (1, .62, .26, .16); B = (95, 120, 170, 240)
    def H(fr): return sum(g * 1 / (1 + ((fr - Fi) / b) ** 2) for g, Fi, b in zip(G, F, B)) + .012
    for k in range(1, nh):
        fr = k * f; w = np.where(fr < SR * .42, 1.0, 0.0)
        if not w.any(): break
        o += w * H(fr) * k ** (-tilt * .55) * np.sin(k * p + k * k * .3)
    if rough: o *= 1 - rough * .45 * (.5 + .5 * np.sin(2 * np.pi * 43 * t))
    o += breath * sosfilt(butter(1, [900, 5000], 'band', fs=SR, output='sos'), rng.standard_normal(n)) * 2; e = np.interp(x, *zip(*env)); return fade(o * e, .004, .015)
def save(name, x, peak=.85, out='../../audio'):
    x = np.asarray(x, float); x = x - x.mean() if x.ndim == 1 else x; m = np.abs(x).max(); x = x * (peak / m) if m > 0 else x
    if x.ndim == 1:   # recorta el silencio final
        nz = np.nonzero(np.abs(x) > .0015)[0]; x = fade(x[:nz[-1] + 200], 0, .01)
    import wave; w = wave.open(f'{out}/{name}.wav', 'wb'); w.setnchannels(1 if x.ndim == 1 else 2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(x, -1, 1) * 32767).astype('<i2').tobytes()); w.close()
