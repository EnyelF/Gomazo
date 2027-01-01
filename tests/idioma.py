#!/usr/bin/env python3
"""Revisa la traducción: que no falte ni sobre ningún texto, que los %s y %d coincidan y que traducir dos veces no cambie nada."""
import re, glob, sys
STR = r'"((?:[^"\\]|\\.)*)"'
def textos(ruta):
    out = {}
    for n, l in enumerate(open(ruta, encoding='utf8'), 1):
        l = re.sub(r'(^|\s)##?(?![0-9a-fA-F]{6}).*$', '', l) if '"' not in l.split('#')[0] or l.lstrip().startswith('#') else re.sub(r'\s{2,}#\s.*$', '', l)
        for m in re.finditer(STR, l): out.setdefault(m.group(1), f'{ruta}:{n}')
    return out
src = open('scripts/textos_en.gd', encoding='utf8').read()
pares = re.findall(STR + r':\s*' + STR, '\n'.join(l for l in src.split('\n') if not l.strip().startswith('#')))
T = {}; mal = []
for a, b in pares:
    if a in T: mal.append(f'repetido: «{a}» → «{T[a]}» / «{b}»')
    T[a] = b
usados = {}
for f in glob.glob('scripts/**/*.gd', recursive=True):
    if f.endswith(('textos_en.gd', 'idioma.gd')): continue
    for s, donde in textos(f).items(): usados.setdefault(s, donde)
# textos que son iguales en los dos idiomas o que no se muestran
IGUAL = set('XBOX PLAYSTATION BOT BOTS VS ENTER ESC NO WASD ABXY ESPAÑOL ENGLISH ESPACIO BORRAR SUPR DEL BACKSPACE DELETE ESCAPE SPACE RT R2 PERIOD COMMA SEMICOLON SLASH MINUS EQUAL APOSTROPHE BRACKETLEFT BRACKETRIGHT BACKSLASH QUOTELEFT LESS DOWN LEFT RIGHT UP IZQ DER CAPSLOCK LT L2 L1 R1 LB RB LS RS L3 R3 PINBALL HOCKEY DINO NINJA ROBOT TURBO TACO AURA AEIOUÁÉÍÓÚ QWERTYUIOP ASDFGHJKLÑ Windows Musica Efectos Master'.split()) | {'MAYÚS FIJA', 'IDIOMA / LANGUAGE', 'SUSHI EXPRESS', '¡GOMAZO!', 'wireless controller', 'cuerpo inválido, se recoloca', 'GOMAZO!', 'GOMAZO', 'UDP', 'ABCDEFGHJK', 'MNPQRSTVWX', 'Environment', 'Doll', 'Fighter', 'Ghost', 'Gradient', 'Curve'}
def parece(s):
    if s in IGUAL or re.search(r'res://|user://|^#[0-9a-fA-F]{6}|[_/=<>{}]|\.(gd|png|res)', s): return False
    if re.search(r'[áéíóúñÁÉÍÓÚÑ¡¿°]', s): return True
    if re.fullmatch(r'[A-Z][A-Z .!0-9]{2,}', s): return True
    return bool(re.search(r'[A-Za-z]{2,} [A-Za-z%]', s) or re.fullmatch(r'[A-Z][a-z]{3,}', s))
for s, d in sorted(usados.items(), key=lambda x: x[1]):
    if s not in T and parece(s): mal.append(f'falta: «{s}» ({d})')
for a, b in T.items():
    if a not in usados: mal.append(f'sobra: «{a}»')
    if re.findall(r'%%|%[sd]', a) != re.findall(r'%%|%[sd]', b): mal.append(f'datos distintos: «{a}» → «{b}»')
    if T.get(b, b) != b: mal.append(f'cambia dos veces: «{a}» → «{b}» → «{T[b]}»')
    if re.search(r'[áéíóúñÁÉÍÓÚÑ¡¿]', b): mal.append(f'letras de español en inglés: «{b}»')
print('\n'.join(mal)); print(f'{len(T)} textos traducidos, {len(mal)} avisos'); sys.exit(bool(mal))
