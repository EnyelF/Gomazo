# Arma la portada de YouTube (2560×1440). uso: python3 portada.py carpeta salida.png [guias.png]   (la carpeta sale de tests/portada.gd)
# En celular se ve solo el centro (1546×423) y en computadora una franja de lado a lado de 423 de alto; el resto aparece en televisores.
import sys, math, random
from PIL import Image, ImageDraw, ImageFilter
DIR, OUT = sys.argv[1:3]; W, H = 2560, 1440; S = 2; INK, CREAM = '#2b1230', '#fff3d6'; random.seed(4)
A, B, C = '#6a2fd6', '#7d44ea', '#a478ff'; LC = ['#ffd42e', '#ff3355', '#45bbff', '#2fd39a', '#ff8ad0', '#ff9a1f', '#b98bff']
im = Image.new('RGB', (W * S, H * S), A); d = ImageDraw.Draw(im); cx, cy = W * S * .5, 800 * S
for i in range(22): a = i * math.tau / 22 + .07; w = math.tau / 44; d.polygon([(cx, cy), (cx + 6000 * math.cos(a), cy + 6000 * math.sin(a)), (cx + 6000 * math.cos(a + w), cy + 6000 * math.sin(a + w))], fill=B)
g = Image.new('L', (W, H), 0); ImageDraw.Draw(g).ellipse((560, 420, 2000, 1120), fill=150); im.paste(Image.new('RGB', im.size, C), (0, 0), g.filter(ImageFilter.GaussianBlur(150)).resize(im.size))
def tierra(y, k, col): d.polygon([(0, H * S)] + [(x * S, (y + k * ((x - W / 2) / (W / 2)) ** 2) * S) for x in range(0, W + 20, 20)] + [(W * S, H * S)], fill=col)
def papel(n, y0, y1):   # papel picado
    for _ in range(n):
        x, y, a, t = random.uniform(0, W), random.uniform(y0, y1), random.uniform(0, math.tau), random.uniform(.35, 1); u, v = (math.cos(a) * 15, math.sin(a) * 15), (-math.sin(a) * 9 * t, math.cos(a) * 9 * t)
        d.polygon([((x + p * u[0] + q * v[0]) * S, (y + p * u[1] + q * v[1]) * S) for p, q in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=random.choice(LC))
papel(230, 0, 1050); tierra(985, 40, '#4a1f9e'); tierra(1150, 46, '#ff3d6e'); tierra(1262, 46, '#ff6288'); im = im.resize((W, H), Image.LANCZOS)
def crece(m, r):   # agranda la silueta para el contorno de calcomanía
    P = 200; b = Image.new('L', (W + 2 * P, H + 2 * P)); b.paste(m, (P, P)); b = b.filter(ImageFilter.GaussianBlur(r / 2)).point(lambda v: 255 if v > 5 else 0).filter(ImageFilter.GaussianBlur(3)).point(lambda v: max(0, min(255, int((v - 128) * 4 + 128)))); return b.crop((P, P, P + W, P + H))
def capa(n, borde=0, linea=10, sombra=10):
    p = Image.open(f'{DIR}/{n}.png').convert('RGBA'); a = p.getchannel('A'); l = crece(a, linea)
    if borde: c = crece(a, borde); im.paste(INK, (0, sombra), c); im.paste(CREAM, (0, 0), c)
    elif sombra: im.paste(INK, (0, sombra), l)
    im.paste(INK, (0, 0), l); im.paste(p, (0, 0), p)
def sombras(L, col):   # manchas bajo los pies
    m = Image.new('L', (W, H), 0); q = ImageDraw.Draw(m)
    for x, y, r in L: q.ellipse((x - r, y - r * .2, x + r, y + r * .2), fill=130)
    im.paste(col, (0, 0), m.filter(ImageFilter.GaussianBlur(5)))
sombras([(x, 1012, 105) for x in (598, 962, 1092, 1226, 1366, 1502, 1640, 1972)], '#1d0b45'); sombras([(786, 1196, 165), (1812, 1196, 165)], '#7a1238'); capa('cosas', 0, 8, 7); capa('atras', 0, 9, 0); capa('publico', 0, 7, 0); capa('adelante', 24, 9, 9); capa('logo', 0, 1, 0)
im.save(OUT, optimize=True); print(OUT)
if len(sys.argv) > 3:
    def corta(w, h, r): return im.crop(((W - w) // 2, (H - h) // 2, (W + w) // 2, (H + h) // 2)).resize((r, round(h * r / w)), Image.LANCZOS)
    L = [im.resize((1500, 844), Image.LANCZOS), corta(2560, 423, 1500), corta(1546, 423, 1500)]; o = Image.new('RGB', (1500, sum(x.height for x in L) + 40), 'white'); y = 0
    for x in L: o.paste(x, (0, y)); y += x.height + 20
    o.save(sys.argv[3])
