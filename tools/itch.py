# Termina las imágenes de la página de descarga. uso: python3 itch.py tapa.png encabezado.png carpeta_cosas salida
# encabezado.png y la carpeta con cosas.png salen de tests/portada.gd con "no" y tools/portada.py; tapa.png, de tools/tapa.py
import sys, random
from PIL import Image, ImageChops, ImageFilter
TAPA, ENC, DIR, OUT = sys.argv[1:5]; FONDO, DIB = '#2a1257', '#341a69'
Image.open(TAPA).convert('RGB').save(f'{OUT}/1-tapa-1260x1000.png', optimize=True)
Image.open(ENC).convert('RGB').crop((64, 330, 2496, 1250)).resize((1920, 726), Image.LANCZOS).save(f'{OUT}/2-encabezado-1920x726.png', optimize=True)
a = Image.open(f'{DIR}/cosas.png').getchannel('A'); N = 600; t = Image.new('L', (N, N), 0)   # fondo: siluetas de las armas, se repite sin que se note el corte
R = {'pollo': (20, 680, 280, 980), 'cohete': (10, 500, 300, 740), 'martillo': (230, 480, 500, 930), 'guante': (2080, 640, 2400, 860), 'pastel': (2300, 500, 2540, 730), 'hielo': (2290, 700, 2520, 960)}
P = [('martillo', 95, 110, 20), ('pastel', 300, 90, -14), ('cohete', 500, 130, 25), ('pollo', 110, 330, -10), ('guante', 320, 300, 18), ('hielo', 510, 340, -20), ('cohete', 100, 520, -40), ('martillo', 300, 510, -35), ('pastel', 500, 525, 12)]
def pieza(n):   # deja solo la mancha más grande del recorte (los vecinos se cuelan por los bordes)
    m = a.crop(R[n]).point(lambda v: 255 if v > 90 else 0); w, h = m.size; px = m.load(); vis = set(); mejor = []
    for y in range(0, h, 3):
        for x in range(0, w, 3):
            if px[x, y] and (x, y) not in vis:
                pila = [(x, y)]; vis.add((x, y)); L = []
                while pila:
                    u, v = pila.pop(); L.append((u, v))
                    for q in ((u + 3, v), (u - 3, v), (u, v + 3), (u, v - 3)):
                        if 0 <= q[0] < w and 0 <= q[1] < h and px[q] and q not in vis: vis.add(q); pila.append(q)
                if len(L) > len(mejor): mejor = L
    o = Image.new('L', (w, h), 0); [o.paste(255, (x, y, x + 3, y + 3)) for x, y in mejor]; o = ImageChops.multiply(o, m); return o.crop(o.getbbox())
for n, x, y, g in P:
    m = pieza(n); k = 135 / max(m.size); m = m.resize((round(m.width * k), round(m.height * k)), Image.LANCZOS).rotate(g, expand=True, resample=Image.BICUBIC)
    for dx in (-N, 0, N):
        for dy in (-N, 0, N): t.paste(255, (x - m.width // 2 + dx, y - m.height // 2 + dy), m)
im = Image.new('RGB', (N, N), FONDO); im.paste(DIB, (0, 0), t); im.save(f'{OUT}/3-fondo-600x600.png', optimize=True); print('ok')
