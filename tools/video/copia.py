# Prepara una copia del juego para filmar (el proyecto original no se toca): reloj atado al video, menos letreros flotantes y mejor calidad de imagen.
# uso: python3 copia.py /ruta/copia [vertical]
import sys, os, shutil, re
R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../..')); C = sys.argv[1]
shutil.copytree(R, C, ignore=shutil.ignore_patterns('.git', 'salida', 'builds')); os.makedirs(C + '/tomas')
for f in os.listdir(R + '/tools/video'):
    if f.endswith(('.gd', '.txt')): shutil.copy(f'{R}/tools/video/{f}', C + '/tomas/')
def cambia(p, *pares):
    p = f'{C}/scripts/{p}'; s = open(p).read()
    for a, b in pares: assert a in s, (p, a); s = s.replace(a, b)
    open(p, 'w').write(s)
RELOJ = ('Time.get_ticks_msec()', 'int(Engine.get_process_frames() * 1000.0 / Engine.get_meta("fps", 30.0))')
for p in ('fighter_visual.gd', 'ball.gd', 'match.gd', 'sfx.gd'): cambia(p, RELOJ)
cambia('fx.gd', RELOJ, ('k := 1.0, hold := 0.35) -> void:\n\tif not ok(): return\n', 'k := 1.0, hold := 0.35) -> void:\n\tif not ok() or tx in ["¡SÚPER LISTO!", "¡ÚLTIMA OPORTUNIDAD!", "¡SE SOLTÓ!", "¡DESPERTÓ!", "¡CRÍTICO!"] or Engine.has_meta("sin_palabras"): return\n\tk *= .72\n'),
       ('< 420)\n\tfor w in _said:\n\t\tif w[0].distance_to(p) > 2.4: continue\n\t\tif k <= w[2]: return', '< 700)\n\tfor w in _said:\n\t\tif k <= w[2] * 1.15: return'))
cambia('pickup.gd', ('lb = Label3D.new();', 'lb = Label3D.new(); lb.visible = false;'))
p = C + '/scripts/remate.gd'; s = open(p).read(); s = re.sub(r'\tif labt < 0\.0: Kit\.text\(c, Kit\.ui\(\), Vector2\(1840.*\n?', '', s); open(p, 'w').write(s)
open(C + '/project.godot', 'a').write('\n[editor]\n\nmovie_writer/video_quality=0.96\n')
if 'vertical' in sys.argv[2:]: open(C + '/override.cfg', 'w').write('[display]\n\nwindow/size/viewport_width=1080\nwindow/size/viewport_height=1920\n')
