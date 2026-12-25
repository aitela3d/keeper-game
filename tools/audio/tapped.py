"""Касания кнопок в записи игры: насколько громче моря рядом и нет ли среди них резких. python3 нужен с numpy: tools/blender/bl.sh tools/audio/tapped.py папка"""
import sys, wave, numpy as np
d = sys.argv[-1]; marks = {}
for l in open(d + '/taps.txt'):
    p, t = l.split(); marks.setdefault(p, []).append(float(t))
for p, ts in marks.items():
    w = wave.open(f'{d}/taps_{p}.wav'); r, c = w.getframerate(), w.getnchannels(); x = np.frombuffer(w.readframes(w.getnframes()), np.int16).reshape(-1, c).mean(1) / 32768
    f = np.fft.rfftfreq(len(x), 1 / r)
    def band(a, b): X = np.fft.rfft(x); X[(f < a) | (f > b)] = 0; return np.fft.irfft(X, len(x))
    db = lambda v: 20 * np.log10(np.sqrt((v ** 2).mean()) + 1e-9); k = int(.03 * r); out = []
    y, hi = band(450, 3500), band(4000, 14000); e = np.array([db(y[i:i + k]) for i in range(0, len(y) - k, k // 6)]); h = np.array([db(hi[i:i + k]) for i in range(0, len(y) - k, k // 6)]); st = k // 6 / r
    for t in ts:
        a = int((t + .0) / st); near = e[max(0, a - 2):a + int(.22 / st)]; bg = np.median(e[max(0, a - int(.2 / st)):a + int(.4 / st)]); hb = np.median(h[max(0, a - int(.2 / st)):a + int(.4 / st)]); out.append((near.max() - bg, near.max(), h[max(0, a - 2):a + int(.22 / st)].max() - hb))
    o = np.array(out); print(f'{p:8} касаний {len(ts)}, громче моря на {o[:, 0].min():.0f}…{o[:, 0].max():.0f} дБ (в среднем {o[:, 0].mean():.0f}), сам звук {o[:, 1].mean():.0f} дБ, наверху добавляет {o[:, 2].mean():.1f} дБ, пик записи {np.abs(x).max():.2f}')
# Одна и та же кнопка подряд: насколько записи отличаются друг от друга.
if 'same' in marks:
    w = wave.open(d + '/taps_same.wav'); r, c = w.getframerate(), w.getnchannels(); x = np.frombuffer(w.readframes(w.getnframes()), np.int16).reshape(-1, c).mean(1) / 32768
    n = int(.12 * r); e = np.abs(x); on = []; i = 0
    while i < len(x) - n:
        if e[i] > .2 * e.max(): on.append(i); i += int(.2 * r)
        else: i += 1
    s = [x[max(0, i - 200):i - 200 + n] for i in on if i > 200]; a = s[0]; diff = []
    for b in s[1:]:
        z = np.fft.irfft(np.fft.rfft(a, 2 * n) * np.conj(np.fft.rfft(b, 2 * n))); k = int(z.argmax()); b2 = np.roll(b, k if k < n else k - 2 * n); diff.append(10 * np.log10(((a[300:-300] - b2[300:-300]) ** 2).sum() / (a ** 2).sum() + 1e-9))
    print(f'одна кнопка {len(s)} раз: громкость {min(20 * np.log10(np.abs(q).max()) for q in s):.1f}…{max(20 * np.log10(np.abs(q).max()) for q in s):.1f} дБ, самое большое отличие {max(diff):.0f} дБ')
