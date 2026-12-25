"""Переводит цвета экрана с эталонов в цвета сцены: data/atmosphere.json."""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, tone
ROOT = tone.ROOT
src = json.load(open(ROOT + '/tools/assets/atmosphere_src.json'))
def lin(h): return [round(float(v), 5) for v in tone.inv(np.array([int(h.lstrip('#')[i:i + 2], 16) for i in (0, 2, 4)]) / 255)]
for k in src['keys']:
    for f in ('top', 'mid', 'fog', 'sea'): k[f] = lin(k[f])
json.dump(src, open(ROOT + '/data/atmosphere.json', 'w'), ensure_ascii=False, indent=1)
print('ключей', len(src['keys']))
