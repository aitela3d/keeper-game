"""Ищет мерцание на снимках: тройки кадров со сдвигом камеры на миллиметры. flicker.py out.png a b c [a b c ...]"""
import sys, numpy as np
import OpenImageIO as oiio
rows = []
f = sys.argv[2:]
for i in range(0, len(f), 3):
    A = [oiio.ImageBuf(q).get_pixels(oiio.UINT8)[..., :3].astype(np.float32) for q in f[i:i + 3]]; best = np.full(A[0].shape[:2], 1e9)
    # Сдвиг в пару точек картинке прощается: сравнивается лучшее совпадение рядом.
    for B in A[1:]:
        m = np.full(A[0].shape[:2], 1e9)
        for dy in range(-3, 4):
            for dx in range(-3, 4): m = np.minimum(m, np.abs(A[0] - np.roll(B, (dy, dx), (0, 1))).max(2))
        best = m if B is A[1] else np.maximum(best, m)
    print(f[i].split('/')[-1], 'точек с миганием: %d' % (best > 28).sum()); d = np.clip(best * 5, 0, 255).astype(np.uint8)
    rows.append(np.hstack([A[0].astype(np.uint8), np.repeat(d[..., None], 3, 2)]))
o = np.vstack(rows)[::2, ::2].copy(); b = oiio.ImageBuf(oiio.ImageSpec(o.shape[1], o.shape[0], 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), o); b.write(sys.argv[1])
