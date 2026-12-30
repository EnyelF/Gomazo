# etiqueta del vinilo y superficie del pinball, en español y en inglés (_en)
from PIL import Image, ImageDraw, ImageFont
import math, sys, os
F = os.path.join(os.path.dirname(__file__), '..', 'fonts', 'Chango-Regular.ttf')
def ft(s): return ImageFont.truetype(F, s)
for SUF, TX in (('', ('LADO A · 45 RPM', 'GOLPES BAILABLES', 'BOLA EXTRA')), ('_en', ('SIDE A · 45 RPM', 'SMASHING HITS', 'EXTRA BALL'))):
    S = 1024; im = Image.new('RGB', (S, S), '#FFC81A'); d = ImageDraw.Draw(im); c = S // 2
    for i in range(24):
        if i % 2: d.pieslice((0, 0, S, S), i * 15, i * 15 + 15, fill='#FF9A1F')
    d.ellipse((90, 90, S - 90, S - 90), fill='#E8301F'); d.ellipse((108, 108, S - 108, S - 108), outline='#FFF3D6', width=8)
    def ctr(y, t, s, col):
        f = ft(s); w = d.textlength(t, font=f); d.text((c - w / 2, y), t, font=f, fill=col)
    ctr(250, '¡GOMAZO!', 124, '#FFF3D6'); ctr(640, TX[0], 52, '#FFD42E'); ctr(720, TX[1], 46, '#FFF3D6')
    d.ellipse((c - 46, c - 30, c + 46, c + 62), fill='#C9D3E6'); d.ellipse((c - 20, c - 4, c + 20, c + 36), fill='#2B1230'); im.save(f'textures/vinilo{SUF}.png')
    W, H = 1024, 1229; im = Image.new('RGB', (W, H), '#2A1A6E'); d = ImageDraw.Draw(im)
    for i in range(36):
        a0 = i * 10; 
        if i % 2: d.pieslice((W / 2 - 1300, H * .42 - 1300, W / 2 + 1300, H * .42 + 1300), a0, a0 + 10, fill='#352390')
    for r, cc in ((330, '#FF3D7F'), (300, '#2A1A6E'), (285, '#19C7B7'), (262, '#1E1254')): d.ellipse((W / 2 - r, H * .47 - r, W / 2 + r, H * .47 + r), fill=cc)
    f = ft(92); t = '¡GOMAZO!'; w = d.textlength(t, font=f); d.text((W / 2 - w / 2, H * .47 - 95), t, font=f, fill='#FFD42E'); f = ft(44); t = TX[2]; w = d.textlength(t, font=f); d.text((W / 2 - w / 2, H * .47 + 20), t, font=f, fill='#FFF3D6')
    for s in (-1, 1):
        for i in range(5): x = W / 2 + s * (400 - i * 6); y = H * .30 + i * 82; d.polygon([(x, y), (x - s * 40, y + 30), (x, y + 60), (x + s * 40, y + 30)], fill=['#FFD42E', '#FF9A1F', '#FF3D7F', '#7DE8FF', '#7CF27C'][i])
        d.polygon([(W / 2 + s * 90, H * .80), (W / 2 + s * 170, H * .80), (W / 2 + s * 130, H * .86)], fill='#19C7B7')
    im.save(f'textures/pinball{SUF}.png')
