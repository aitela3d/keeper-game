"""Средний линейный цвет каждой поверхности: чтобы оттенок материала задавался напрямую."""
import glob, json, os
import numpy as np, OpenImageIO as oiio
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
out = {}
for f in sorted(glob.glob(ROOT + '/assets/textures/surf/*_d.jpg')):
    a = oiio.ImageBufAlgo.resize(oiio.ImageBuf(f), roi=oiio.ROI(0, 256, 0, 256)).get_pixels(oiio.FLOAT)[..., :3]
    l = np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4).mean((0, 1)); out[os.path.basename(f)[:-6]] = [round(float(x), 4) for x in l]
json.dump(out, open(ROOT + '/data/surfaces.json', 'w'), indent=1); print(out)
