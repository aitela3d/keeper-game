"""Лист снимков: sheet.py out.png ширина_кадра столбцов файл..."""
import sys, numpy as np, OpenImageIO as oiio
out, w, cols = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); ims = []
for f in sys.argv[4:]:
    b = oiio.ImageBuf(f); s = b.spec(); h = round(w * s.height / s.width)
    ims.append(oiio.ImageBufAlgo.resize(b, roi=oiio.ROI(0, w, 0, h, 0, 1, 0, 3)).get_pixels(oiio.FLOAT)[..., :3])
H = max(i.shape[0] for i in ims); rows = (len(ims) + cols - 1) // cols; A = np.zeros((rows * H, cols * w, 3), np.float32)
for k, i in enumerate(ims): r, c = divmod(k, cols); A[r * H:r * H + i.shape[0], c * w:c * w + w] = i
o = oiio.ImageOutput.create(out); o.open(out, oiio.ImageSpec(A.shape[1], A.shape[0], 3, 'uint8')); o.write_image(A); o.close()
