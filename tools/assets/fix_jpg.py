"""Перекодирует картинки, которые не прочитал движок (valid=false), в обычный JPEG."""
import glob, os, sys
import OpenImageIO as oiio
for imp in glob.glob(sys.argv[1] + '/**/*.jpg.import', recursive=True):
    if 'valid=false' not in open(imp).read():
        continue
    f = imp[:-7]
    b = oiio.ImageBuf(f); w, h, n = b.spec().width, b.spec().height, b.spec().nchannels
    px = b.get_pixels(oiio.UINT8).copy(); del b
    if px.shape[2] < 3:
        px = px[:, :, [0, 0, 0]]
    o = oiio.ImageOutput.create('out.jpg')
    spec = oiio.ImageSpec(w, h, 3, oiio.UINT8); spec.attribute('Compression', 'jpeg:92')
    os.remove(f); assert o.open(f, spec), o.geterror(); o.write_image(px[:, :, :3]); o.close(); os.remove(imp)
    print('исправлен', os.path.basename(f), n, "каналов")
