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
# ---- minijuegos de la 1.3
# pintura: lienzo con cuadrícula suave y salpicaduras viejas
random.seed(5); im, d = new('#fbf6ee')
for i in range(17): L(d, -8.4 + i * 1.05, -5.4, -8.4 + i * 1.05, 5.4, '#ece4da', .03)
for i in range(11): L(d, -8.4, -5.25 + i * 1.05, 8.4, -5.25 + i * 1.05, '#ece4da', .03)
R(d, -8.2, -5.2, 8.2, 5.2, None, '#d8cbe8', .10); save(im, 'pintura')
# quemados: patio de recreo, dos mitades y línea central
im, d = new('#ffb35c'); R(d, -8.4, -5.4, 0, 5.4, '#ff9fae'); R(d, 0, -5.4, 8.4, 5.4, '#8fe6d0')
for i in range(12):
    if i % 2: R(d, -8.4 + i * 1.4, -5.4, -7 + i * 1.4, 5.4, '#ff94a5' if i < 6 else '#82dcc6')
w = '#fffaf0'; R(d, -8.2, -5.2, 8.2, 5.2, None, w); L(d, 0, -5.4, 0, 5.4, w, .24); L(d, -5.6, -5.2, -5.6, 5.2, w, .06); L(d, 5.6, -5.2, 5.6, 5.2, w, .06); C(d, 0, 0, 1.5, w, .09)
for i, c in enumerate(['#ff4d6d', '#ffd42e', '#2fc7ff', '#7a4de0']): R(d, -7.4, -2.0 + i * 1.0, -6.4, -1.0 + i * 1.0, c, w, .05); R(d, 6.4, -2.0 + i * 1.0, 7.4, -1.0 + i * 1.0, c, w, .05)
save(im, 'quemados')
# mudanza: damero de dulcería con la zona de cada equipo
im, d = new('#ffe7f1')
for i in range(17):
    for j in range(11):
        if (i + j) % 2: R(d, -8.5 + i, -5.5 + j, -7.5 + i, -4.5 + j, '#ffd3e4')
for s, c, c2 in ((-1, '#ff6f86', '#ff4d6d'), (1, '#5fe0c0', '#19c394')): C(d, s * 6.0, 0, 1.75, c); C(d, s * 6.0, 0, 1.75, '#fffaf0', .12); C(d, s * 6.0, 0, 1.25, c2, .08)
C(d, 0, 0, 1.6, '#ffd42e', .12); R(d, -8.2, -5.2, 8.2, 5.2, None, '#ff8fb8'); save(im, 'mudanza')
# carrito: rieles de punta a punta
im, d = new('#ffd9a0')
for i in range(12):
    if i % 2: R(d, -8.4 + i * 1.4, -5.4, -7 + i * 1.4, 5.4, '#ffcf8c')
R(d, -8.4, -5.4, -6.6, 5.4, '#ff9fae'); R(d, 6.6, -5.4, 8.4, 5.4, '#8fe6d0')
for i in range(34): R(d, -8.2 + i * .5, -.62, -8.0 + i * .5, .62, '#b06a3a')
for z in (-.42, .42): L(d, -8.4, z, 8.4, z, '#7a4de0', .13); L(d, -8.4, z - .03, 8.4, z - .03, '#c9b0ff', .03)
L(d, 0, -5.2, 0, 5.2, '#fffaf0', .10); R(d, -8.2, -5.2, 8.2, 5.2, None, '#fffaf0'); save(im, 'carrito')
# pato: carriles hacia la meta a cuadros
im, d = new('#7ad9f2')
for i in range(6): R(d, -8.4, -5.4 + i * 1.8, 8.4, -4.5 + i * 1.8, '#8fe2f6')
R(d, -8.4, -5.4, -6.6, 5.4, '#ffe07a'); L(d, -6.6, -5.4, -6.6, 5.4, '#fffaf0', .14)
for i in range(4):
    for j in range(27):
        R(d, 6.4 + i * .4, -5.4 + j * .4, 6.8 + i * .4, -5.0 + j * .4, '#2b1230' if (i + j) % 2 else '#fffaf0')
R(d, 8.0, -5.4, 8.4, 5.4, '#2fc77a')
for i in range(7):
    x = -5.2 + i * 1.7
    for z in (-3.6, -1.8, 0, 1.8, 3.6): C(d, x + (.5 if int(z * 10) % 4 else 0), z + .45, .35, '#c9f3ff', .05, 200, 340)
save(im, 'pato')
