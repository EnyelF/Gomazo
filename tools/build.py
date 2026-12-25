import sys, os, hashlib, json, time
from multiprocessing import Pool
os.environ.setdefault('OMP_NUM_THREADS', '1'); os.environ.setdefault('OPENBLAS_NUM_THREADS', '1')
sys.path.insert(0, os.path.dirname(__file__))
import sdf, chars
OUT = '/tmp/gomazo_bin'
def job(a):
    t = time.time(); kind, key = a
    if kind == 'body':
        chars.bake_texture(key, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'textures', key + '.png')); return 'tex_' + key, 0, 0, round(time.time() - t, 1)
    elif kind == 'base':
        m = sdf.Model('body', res=.0125, ao=.18, ao_str=.8); m.parts.append(chars.body_part('#ffffff')); d = m.build(); d['uv'] = d['v'][:, :2].copy(); d['c'][:, 0] = d['v'][:, 2] + .5; w = sdf.save('body', d, OUT, chars.weights(d['v'])); n = 'body'
    else:
        mod = __import__(kind); m = [x for x in (mod.accessories() if kind == 'chars' else mod.models()) if x.name == key][0]; d = m.build(); w = sdf.save(key, d, OUT); n = key
    return n, w['verts'], w['idx'] // 3, round(time.time() - t, 1)
if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); pat = sys.argv[1:] 
    jobs = [('base', 'body')] + [('body', k) for k in chars.CHARS] + [('chars', m.name) for m in chars.accessories()]
    for mod in ('props', 'worlds'):
        if os.path.exists(os.path.join(os.path.dirname(__file__), mod + '.py')): jobs += [(mod, m.name) for m in __import__(mod).models()]
    if pat: jobs = [j for j in jobs if any(p in (('body_' + j[1]) if j[0] == 'body' else j[1]) for p in pat)]
    with Pool(4) as p:
        for r in p.imap_unordered(job, jobs): print(*r)
