# pisos pintados de las canchas (8.4 x 5.4 unidades, 200 px por unidad)
from PIL import Image, ImageDraw
import math, random
S = 200; W, H = int(16.8 * S / 2), int(10.8 * S / 2); K = 2   # se dibuja al doble y se achica
def P(x, y): return ((x + 8.4) * S / 2 * K, (y + 5.4) * S / 2 * K)
def C(d, x, y, r, col, w=None, a0=0, a1=360):
    q = P(x - r, y - r) + P(x + r, y + r)
    if w is None: d.pieslice(q, a0, a1, fill=col)
    else: d.arc(q, a0, a1, fill=col, width=int(w * S / 2 * K))
def R(d, x0, y0, x1, y1, col=None, line=None, w=.09): d.rectangle(P(x0, y0) + P(x1, y1), fill=col, outline=line, width=int(w * S / 2 * K))
def new(col): im = Image.new('RGB', (W * K, H * K), col); return im, ImageDraw.Draw(im)
def save(im, n): im.resize((W, H), Image.LANCZOS).save('textures/piso_%s.png' % n)
def L(d, x0, y0, x1, y1, col, w=.09): d.line(P(x0, y0) + P(x1, y1), fill=col, width=int(w * S / 2 * K))
# futbol
im, d = new('#3ecb6b')
for i in range(12):
    if i % 2: R(d, -8.4 + i * 1.4, -5.4, -7 + i * 1.4, 5.4, '#35bb60')
w = '#fbfff0'; R(d, -8.2, -5.2, 8.2, 5.2, None, w); L(d, 0, -5.2, 0, 5.2, w); C(d, 0, 0, 1.75, w, .09); C(d, 0, 0, .2, w)
for s in (-1, 1):
    a, b = sorted((s * 8.2, s * 5.9)); R(d, a, -3.0, b, 3.0, None, w); a, b = sorted((s * 8.2, s * 7.2)); R(d, a, -2.0, b, 2.0, None, w); C(d, s * 6.6, 0, .13, w); C(d, s * 5.9, 0, 1.1, w, .09, 90 if s > 0 else -90, 270 if s > 0 else 90)
    for t in (-1, 1): C(d, s * 8.2, t * 5.2, .45, w, .09)
save(im, 'futbol')
# basquet: parquet de goma
random.seed(3); im, d = new('#f2a05a')
for j in range(27):
    x = -8.4 - random.random() * 2
    while x < 8.4: l = 1.6 + random.random(); g = random.randint(-10, 10); R(d, x, -5.4 + j * .4, x + l - .02, -5.0 + j * .4 - .02, (min(255, 243 + g), 163 + g, 92 + g)); x += l
w = '#fff6e4'; pu = '#8a3fd0'; pk = '#ff4d8d'
C(d, 0, 0, 1.9, pu); C(d, 0, 0, 1.9, w, .09); C(d, 0, 0, .8, pk); C(d, 0, 0, .8, w, .07)
for s in (-1, 1):
    a, b = sorted((s * 8.2, s * 4.6)); R(d, a, -1.5, b, 1.5, pu, w); C(d, s * 4.6, 0, 1.5, pk, None, 90 if s > 0 else -90, 270 if s > 0 else 90); C(d, s * 4.6, 0, 1.5, w, .09)
    h = s * 7.1; al = math.degrees(math.acos(min(1, 1.1 / 4.3))); C(d, h, 0, 4.3, w, .10, 180 - (180 - al) if s > 0 else -(180 - al), 180 + (180 - al) if s > 0 else 180 - al); C(d, h, 0, .7, w, .06)
R(d, -8.2, -5.2, 8.2, 5.2, None, w); L(d, 0, -5.2, 0, 5.2, w); save(im, 'basquet')
# hockey
im, d = new('#e4f6ff')
for i in range(420):
    x, y, a, l = random.uniform(-8.4, 8.4), random.uniform(-5.4, 5.4), random.uniform(0, 6.28), random.uniform(.3, 1.5); L(d, x, y, x + math.cos(a) * l, y + math.sin(a) * l, random.choice(['#d3edfb', '#f4fcff']), .025)
rd = '#ff4d5e'; bl = '#3a7dff'; L(d, 0, -5.4, 0, 5.4, rd, .16); C(d, 0, 0, 1.7, bl, .09); C(d, 0, 0, .16, bl)
for s in (-1, 1):
    L(d, s * 2.8, -5.4, s * 2.8, 5.4, bl, .16); L(d, s * 7.9, -5.4, s * 7.9, 5.4, rd, .06); C(d, s * 7.9, 0, 1.5, '#a9dcff', None, 90 if s > 0 else -90, 270 if s > 0 else 90); C(d, s * 7.9, 0, 1.5, rd, .06, 90 if s > 0 else -90, 270 if s > 0 else 90)
    for t in (-1, 1): C(d, s * 5.4, t * 2.9, 1.15, rd, .07); C(d, s * 5.4, t * 2.9, .18, rd)
save(im, 'hockey')
