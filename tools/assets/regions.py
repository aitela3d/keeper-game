"""Средний цвет участков картинки: regions.py файл имя=x0,y0,x1,y1 ... (доли 0..1)"""
import sys
import numpy as np, OpenImageIO as oiio
b = oiio.ImageBuf(sys.argv[1]); a = b.get_pixels(oiio.FLOAT)[..., :3]; h, w = a.shape[:2]
for r in sys.argv[2:]:
    n, c = r.split('='); x0, y0, x1, y1 = [float(v) for v in c.split(',')]
    p = a[int(y0*h):max(int(y1*h), int(y0*h)+1), int(x0*w):max(int(x1*w), int(x0*w)+1)].reshape(-1, 3) * 255
    m = p.mean(0); s = p.mean(1).std()
    print(f'{n:14s} #{int(m[0]):02x}{int(m[1]):02x}{int(m[2]):02x}  {m.round().astype(int)}  разброс {s:.1f}')
