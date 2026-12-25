"""Насколько голоса чудищ громче фона. bl.sh tools/audio/heard.py папка (запись делает auto=heard)."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voice import *
d = sys.argv[-1]; s = aud.Sound(d + '/heard.wav'); x = np.asarray(s.data(), float); r = s.specs[0]; x = x.mean(1); X = np.fft.rfft(x); y = np.fft.irfft(X * weigh(np.fft.rfftfreq(len(x), 1 / r)), len(x)) ** 2
lev = lambda a, b: 10 * np.log10(y[int(a * r):int(b * r)].mean() + 1e-12); out_ = []
for l in open(d + '/heard.txt'):
    n, t = l.split(); t = float(t); bed = lev(t - 1.0, t - .1); top = max(lev(t + k * .1, t + k * .1 + .5) for k in range(20)); out_.append(top - bed); print('%-14s фон %.1f  голос %.1f  выше на %.1f дБ' % (n, bed, top, top - bed))
print('наименьший запас %.1f дБ' % min(out_))
