import sys, numpy as np, aud, OpenImageIO as o
A = sys.argv[sys.argv.index('--') + 1:]; rows = []
for f in A[1:]:
    s = aud.Sound(f); d = np.asarray(s.data()).mean(1); r = s.specs[0]; hop = max(256, len(d) // 1500); nf = 4096; w = np.hanning(nf)
    S = np.array([np.abs(np.fft.rfft(d[i:i + nf] * w)) for i in range(0, len(d) - nf, hop)]).T; fr = np.fft.rfftfreq(nf, 1 / r); y = np.geomspace(40, 8000, 200); S = S[np.searchsorted(fr, y)][::-1]
    im = np.clip((20 * np.log10(S + 1e-6) + 45) / 90, 0, 1); im = im[:, np.linspace(0, im.shape[1] - 1, 1500).astype(int)]; e = np.array([np.abs(d[int(i * len(d) / 1500):int((i + 1) * len(d) / 1500)]).max() for i in range(1500)]); g = (np.linspace(1, 0, 50)[:, None] < e[None]).astype(float) * .8
    rows += [im, g, np.ones((3, 1500))]
I = np.concatenate(rows)[..., None].repeat(3, 2).astype(np.float32); b = o.ImageBuf(o.ImageSpec(I.shape[1], I.shape[0], 3, o.UINT8)); b.set_pixels(o.ROI(), np.ascontiguousarray(I)); b.write(A[0])
