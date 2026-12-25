"""Лист снимков: contact.py out.png столбцов кадр1.png кадр2.png ..."""
import sys, numpy as np, OpenImageIO as o
out, cols, files = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
W = 1920 // cols
ims = []
for f in files:
    b = o.ImageBuf(f); s = b.spec(); h = int(W * s.height / s.width)
    ims.append(o.ImageBufAlgo.resize(b, roi=o.ROI(0, W, 0, h, 0, 1, 0, 3)).get_pixels(o.FLOAT)[..., :3])
h = max(i.shape[0] for i in ims); rows = (len(ims) + cols - 1) // cols
A = np.zeros((rows * h, W * cols, 3), np.float32)
for k, i in enumerate(ims): r, c = divmod(k, cols); A[r * h:r * h + i.shape[0], c * W:c * W + W] = i
b = o.ImageBuf(o.ImageSpec(A.shape[1], A.shape[0], 3, o.UINT8)); b.set_pixels(o.ROI(), A); b.write(out)
