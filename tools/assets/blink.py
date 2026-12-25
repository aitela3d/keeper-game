"""Мигание при неподвижной камере: снимки shots=… burst=6 с одной точки. blink.py лист.png имя1 имя2 …  (имя без _b0.png)
Слева кадр, справа места, где точка меняется от кадра к кадру. Печатает самые заметные пятна."""
import sys, glob, numpy as np, OpenImageIO as oiio
rows = []
for n in sys.argv[2:]:
    A = np.stack([oiio.ImageBuf(q).get_pixels(oiio.UINT8)[..., :3].astype(np.float32) for q in sorted(glob.glob(f'docs/shots/tmp/{n}_b?.png'))])
    d = (A.max(0) - A.min(0)).max(2); h, w = d.shape; q = 24; c = (d[:h // q * q, :w // q * q] > 22).reshape(h // q, q, w // q, q).sum((1, 3))
    top = np.argsort(-c.ravel())[:5]; print('%-14s мигает точек %6d, сильнее всего: %s' % (n, (d > 22).sum(), ', '.join('(%d,%d) %d' % (t % c.shape[1] * q + q // 2, t // c.shape[1] * q + q // 2, c.ravel()[t]) for t in top if c.ravel()[t] > 3)))
    rows.append(np.hstack([A[0].astype(np.uint8), np.repeat(np.clip(d * 5, 0, 255).astype(np.uint8)[..., None], 3, 2)]))
o = np.vstack(rows)[::2, ::2].copy(); b = oiio.ImageBuf(oiio.ImageSpec(o.shape[1], o.shape[0], 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), o); b.write(sys.argv[1])
