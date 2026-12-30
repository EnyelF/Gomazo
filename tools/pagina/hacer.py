# Arma la guía para publicar en itch.io y los textos sueltos. uso: python3 hacer.py carpeta_itch carpeta_guia
# carpeta_itch: la que termina tools/itch.py, con capturas/ y gif/. En carpeta_guia queda la página (index.html + img/).
import sys, os, re, shutil, html
from PIL import Image
ITCH, G = sys.argv[1:3]; V = os.path.dirname(os.path.abspath(__file__)); os.makedirs(G + '/img', exist_ok=True); L = {i: open(f'{V}/{i}.html', encoding='utf8').read().strip() for i in ('en', 'es')}
s = open(V + '/guia.html', encoding='utf8').read().replace('{{EN}}', L['en']).replace('{{ES}}', L['es']); open(G + '/index.html', 'w', encoding='utf8').write(s)
def jpg(a, b, w): im = Image.open(a).convert('RGB'); im.resize((w, round(im.height * w / im.width)), Image.LANCZOS).save(f'{G}/img/{b}.jpg', quality=86, optimize=True)
jpg(ITCH + '/1-tapa-1260x1000.png', 'tapa', 900); jpg(ITCH + '/2-encabezado-1920x726.png', 'encabezado', 1920); shutil.copy(ITCH + '/3-fondo-600x600.png', G + '/img/fondo.png')
for f in sorted(os.listdir(ITCH + '/capturas')): jpg(f'{ITCH}/capturas/{f}', f[:-4], 640)
for f in os.listdir(ITCH + '/gif'): shutil.copy(f'{ITCH}/gif/{f}', G + '/img/' + f)
limpio = {i: re.sub(r'<figure>.*?</figure>\n?', '', t) for i, t in L.items()}; open(ITCH + '/descripcion.html', 'w', encoding='utf8').write('<!DOCTYPE html>\n<meta charset="utf-8">\n<title>¡GOMAZO!</title>\n' + limpio['en'] + '\n<hr>\n' + limpio['es'] + '\n')
def plano(t): t = re.sub(r'<h2>(.*?)</h2>', lambda m: '\n' + m[1].upper(), t); t = re.sub(r'<li>', '- ', t); return html.unescape(re.sub(r'<[^>]+>', '', t)).replace('\n\n\n', '\n\n').strip()
open(ITCH + '/descripcion.txt', 'w', encoding='utf-8-sig', newline='\r\n').write(plano(limpio['en']) + '\n\n' + '-' * 40 + '\n\n' + plano(limpio['es']) + '\n'); print('ok')
