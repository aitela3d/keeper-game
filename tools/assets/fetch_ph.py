"""Скачивание CC0-материалов с Poly Haven: параллельно, с проверкой md5.
Список лежит в tools/assets/polyhaven.json, файлы попадают в raw/, источники в CREDITS.md."""
import json, os, hashlib, sys, urllib.request, concurrent.futures as cf
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
UA = {'User-Agent': 'asset-fetch/1.0'}
cfg = json.load(open(os.path.join(ROOT, 'tools/assets/polyhaven.json')))

def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60).read()

def save(job):
    url, md5, path = job
    if os.path.exists(path) and hashlib.md5(open(path, 'rb').read()).hexdigest() == md5:
        return 0
    data = get(url)
    if hashlib.md5(data).hexdigest() != md5:
        raise RuntimeError('md5 не совпал: ' + url)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, 'wb').write(data)
    return len(data)

def jobs_for(item):
    kind, slug, res = item
    f = json.loads(get('https://api.polyhaven.com/files/' + slug))
    out = []
    if kind == 'textures':
        for m in ('Diffuse', 'nor_gl', 'arm'):
            if m not in f:
                print('нет карты', slug, m, list(f)); continue
            e = f[m][res]['jpg']
            out.append((e['url'], e['md5'], f'{ROOT}/raw/textures/{slug}/{m}.jpg'))
    else:
        e = f['gltf'][res]['gltf']
        base = f'{ROOT}/raw/models/{slug}/'
        out.append((e['url'], e['md5'], base + slug + '.gltf'))
        for rel, inc in e['include'].items():
            p = os.path.normpath(base + rel)
            assert p.startswith(os.path.normpath(base)), rel
            out.append((inc['url'], inc['md5'], p))
    return out

items = [('textures', k, v) for k, v in cfg['textures'].items()] + [('models', k, v) for k, v in cfg['models'].items()]
with cf.ThreadPoolExecutor(12) as ex:
    jobs = sum(ex.map(jobs_for, items), [])
    total = sum(ex.map(save, jobs))
print(f'файлов {len(jobs)}, скачано {total/1e6:.1f} МБ')
credits = ['# Источники материалов', '', 'Всё скачанное распространяется по лицензии CC0 (общественное достояние).', '',
           '## Poly Haven, https://polyhaven.com/license', '']
credits += [f'- {k}: https://polyhaven.com/a/{k}' for k in sorted(list(cfg['textures']) + list(cfg['models']))]
old = open(ROOT + '/CREDITS.md').read(); mark = '## Сделано для этой игры'   # остальные источники в файле не трогаем
credits += ['', old[old.index(mark):]]
open(ROOT + '/CREDITS.md', 'w').write('\n'.join(credits))
