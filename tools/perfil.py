# Arma la foto de perfil con el pato. uso: python3 perfil.py pato.png salida.png [rojo|violeta|celeste]   (pato.png sale de tests/perfil.gd)
import sys, math
from PIL import Image, ImageDraw, ImageFilter
SRC, OUT = sys.argv[1:3]; FON = sys.argv[3] if len(sys.argv) > 3 else 'violeta'; N = 2160; INK = '#2b1230'
A, B, C = {'rojo': ('#ff3355', '#ff5a74', '#ff8a9c'), 'violeta': ('#6a2fd6', '#7f48ec', '#a478ff'), 'celeste': ('#1fa4f0', '#45bbff', '#8fdcff')}[FON]
im = Image.new('RGB', (N, N), A); d = ImageDraw.Draw(im); cx, cy = N * .5, N * .54
for i in range(14): a = i * math.tau / 14 + .1; w = math.tau / 28; d.polygon([(cx, cy), (cx + 3000 * math.cos(a), cy + 3000 * math.sin(a)), (cx + 3000 * math.cos(a + w), cy + 3000 * math.sin(a + w))], fill=B)
g = Image.new('L', (N, N), 0); ImageDraw.Draw(g).ellipse((N * .16, N * .18, N * .84, N * .86), fill=150); im.paste(Image.new('RGB', (N, N), C), (0, 0), g.filter(ImageFilter.GaussianBlur(N * .09)))
p = Image.open(SRC).convert('RGBA'); s = int(N * 1.0); p = p.resize((s, s), Image.LANCZOS); lay = Image.new('RGBA', (N, N)); lay.paste(p, ((N - s) // 2, N - s))
al = lay.getchannel('A'); pad = 160   # se agranda el lienzo para que el contorno no se corte abajo
big = Image.new('L', (N + 2 * pad, N + 2 * pad)); big.paste(al, (pad, pad)); big.paste(al.crop((0, N - 1, N, N)).resize((N, pad)), (pad, pad + N))
def crece(m, r): return m.resize((m.width // 2, m.height // 2)).filter(ImageFilter.GaussianBlur(r / 4)).point(lambda v: 255 if v > 5 else 0).filter(ImageFilter.GaussianBlur(5)).point(lambda v: max(0, min(255, int((v - 128) * 4 + 128)))).resize(m.size, Image.LANCZOS)
cr = crece(big, 64).crop((pad, pad, pad + N, pad + N)); bl = crece(big, 26).crop((pad, pad, pad + N, pad + N))
im.paste(Image.new('RGB', (N, N), INK), (0, 26), cr); im.paste(Image.new('RGB', (N, N), '#fff3d6'), (0, 0), cr); im.paste(Image.new('RGB', (N, N), INK), (0, 0), bl); im.paste(lay, (0, 0), lay)
im.resize((1080, 1080), Image.LANCZOS).save(OUT); print(OUT)
