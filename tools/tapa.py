# Arma la tapa de la página de descarga (1260×1000, se muestra a 630×500 o menos). uso: python3 tapa.py carpeta salida.png   (la carpeta sale de tests/tapa.gd)
import sys, math, random
from PIL import Image, ImageDraw, ImageFilter
DIR, OUT = sys.argv[1:3]; W, H = 2520, 2000; INK, CREAM = '#2b1230', '#fff3d6'; A, B, C = '#6a2fd6', '#8450ef', '#b18bff'; random.seed(6)
im = Image.new('RGB', (W, H), A); d = ImageDraw.Draw(im); cx, cy = 1480, 1120   # el punto del golpe
for i in range(18): a = i * math.tau / 18 + .1; w = math.tau / 36; d.polygon([(cx, cy), (cx + 4000 * math.cos(a), cy + 4000 * math.sin(a)), (cx + 4000 * math.cos(a + w), cy + 4000 * math.sin(a + w))], fill=B)
g = Image.new('L', (W, H), 0); ImageDraw.Draw(g).ellipse((cx - 900, cy - 700, cx + 900, cy + 700), fill=170); im.paste(Image.new('RGB', im.size, C), (0, 0), g.filter(ImageFilter.GaussianBlur(190))); d = ImageDraw.Draw(im)
LC = ['#ffd42e', '#ff3355', '#45bbff', '#2fd39a', '#ff8ad0', '#ff9a1f']
for _ in range(70):
    x, y, a, t = random.uniform(0, W), random.uniform(560, H), random.uniform(0, math.tau), random.uniform(.35, 1); u, v = (math.cos(a) * 30, math.sin(a) * 30), (-math.sin(a) * 18 * t, math.cos(a) * 18 * t)
    d.polygon([(x + p * u[0] + q * v[0], y + p * u[1] + q * v[1]) for p, q in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=random.choice(LC))
def estrella(x, y, r, n, k, col, g0=0): d.polygon([(x + (r if i % 2 == 0 else r * k) * (1 + .16 * math.sin(i * 2.7)) * math.cos(g0 + i * math.pi / n), y + (r if i % 2 == 0 else r * k) * (1 + .16 * math.sin(i * 2.7)) * math.sin(g0 + i * math.pi / n)) for i in range(2 * n)], fill=col)
def crece(m, r):
    P = 200; b = Image.new('L', (W // 2 + 2 * P, H // 2 + 2 * P)); s = m.resize((W // 2, H // 2)); b.paste(s, (P, P)); b.paste(s.crop((0, H // 2 - 1, W // 2, H // 2)).resize((W // 2, P)), (P, P + H // 2)); b.paste(s.crop((0, 0, 1, H // 2)).resize((P, H // 2)), (0, P))
    return b.filter(ImageFilter.GaussianBlur(r / 4)).point(lambda v: 255 if v > 5 else 0).filter(ImageFilter.GaussianBlur(3)).point(lambda v: max(0, min(255, int((v - 128) * 4 + 128)))).crop((P, P, P + W // 2, P + H // 2)).resize((W, H), Image.LANCZOS)
def capa(n, borde, linea, sombra):
    p = Image.open(f'{DIR}/{n}.png').convert('RGBA'); a = p.getchannel('A')
    if borde: c = crece(a, borde); im.paste(INK, (0, sombra), c); im.paste(CREAM, (0, 0), c)
    if linea: im.paste(INK, (0, 0), crece(a, linea))
    im.paste(p, (0, 0), p)
estrella(cx, cy + 14, 900, 13, .62, INK, .1); estrella(cx, cy, 840, 13, .62, '#ffd42e', .1); estrella(cx, cy, 640, 13, .62, '#fff6c8', .1); capa('pato', 60, 24, 22); capa('chile', 60, 24, 22); capa('logo', 0, 0, 0)
im.resize((1260, 1000), Image.LANCZOS).save(OUT, optimize=True); print(OUT)
