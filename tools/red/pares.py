#!/usr/bin/env python3
"""Junta las capturas de la sala (izquierda) y del invitado (derecha). uso: pares.py carpeta salida.png [máximo]"""
import sys,glob,os
from PIL import Image
d,o=sys.argv[1:3]; mx=int(sys.argv[3]) if len(sys.argv)>3 else 6; f=[]
for a in sorted(glob.glob(d+'/anf_*.png')):
    b=a.replace('/anf_','/inv1_')
    if os.path.exists(b): f.append((a,b))
f=f[:mx]; w,h=640,360; I=Image.new('RGB',(w*2+6,(h+6)*len(f)))
for i,(a,b) in enumerate(f):
    I.paste(Image.open(a).convert('RGB').resize((w,h)),(0,i*(h+6))); I.paste(Image.open(b).convert('RGB').resize((w,h)),(w+6,i*(h+6)))
I.save(o); print([os.path.basename(a) for a,_ in f])
