#!/usr/bin/env python3
# Recorta las fotos de tests/demo.gd (con MINI=carpeta) para las ventanitas de modos. uso: minis.py carpeta
import sys
from PIL import Image
R = {'clasico': (0, 55, 396), 'colina': (60, 60, 290), 'bomba': (120, 88, 250), 'corona': (80, 85, 240), 'lluvia': (20, 90, 330), 'escalada': (70, 28, 300), 'galletas': (0, 60, 420), 'muros': (60, 80, 330), 'pato': (120, 20, 300), 'marea': (132, 100, 236), 'futbol': (0, 75, 300), 'basquet': (20, 55, 260), 'hockey': (20, 45, 330), 'pintura': (0, 65, 330), 'quemados': (60, 80, 300), 'mudanza': (0, 60, 330), 'carrito': (90, 115, 240)}
for m, (x, y, w) in R.items():
    f = Image.open(f'{sys.argv[1]}/{m}.png').convert('RGB'); k = f.width / 420; f.crop([round(v * k) for v in (x, y, x + w, y + w / 2.4)]).resize((384, 160), Image.LANCZOS).save(f'textures/mini_{m}.jpg', quality=88)
