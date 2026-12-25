"""Нажатия и покупка. Один вид кнопки = один звук, всегда одинаковый: раздел, обычная, переключатель, назад.
Правила (вкус пользователя): живая запись, 30–60 мс, без гула ниже 300 Гц, без звона, тихо. Немного комнаты в две стороны, чтобы звук не стоял внутри головы.
Покупка: «ка-чинг» кассы. Источники CC0 в CREDITS.md. Запуск: tools/blender/bl.sh tools/audio/taps.py"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dsp import *
TOUCH = ('button-click-sound-effect-cc0public-domain/x/qubodup-click/qubodup-hover2.wav', 1.0, .05, .014, 320, 3000)   # запись, высота, длина, затухание, низ, верх
CASH = 'freesound/184438.ogg'
KINDS = {'tab': 1.0, 'button': .94, 'switch': 1.07, 'back': .87}   # чуть выше или ниже, характер один
MW = '100-cc0-metal-and-wood-sfx/x/'

def norm(x): return x / np.abs(x).max()
def ear(x):
    """Вес частот как у слуха (кривая A)."""
    n = len(x) + 4096; f = np.fft.rfftfreq(n, 1 / SR); f2 = f ** 2
    a = 12194 ** 2 * f2 ** 2 / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194 ** 2) + 1e-9) * 1.2589
    return np.fft.irfft(np.fft.rfft(x, n) * a, n)[:len(x)]
def even(x, loud, win):
    """Одинаковая громкость на слух в самом громком окне."""
    q = ear(x.mean(1)); k = int(win * SR); return x * 10 ** (loud / 20) / np.sqrt(np.convolve(q ** 2, np.ones(k) / k, 'valid').max())
def hit(p, pitch, sec, tau, pre=.002, th=.25):
    w = load(p, pitch); w = w - w.mean(); e = np.abs(w); k = np.nonzero(e > th * e.max())[0][0]; w = w[max(0, k - int(pre * SR)):][:int(sec * SR)]
    return norm(fade(w * np.exp(-np.arange(len(w)) / SR / tau), .001, min(.03, sec * .3)))
def wide(x, wet, sec, hi, seed):
    r = room(sec, hi, seed, 2, .003); return x[:, None] * .9 + np.stack([conv(x, r[:, c])[:len(x)] for c in (0, 1)], 1) * wet

p, pitch, sec, tau, lo, hi = TOUCH
for kind, k in KINDS.items():
    b = empty(.20); put(b, hit(p, pitch * k, sec, tau / k), .001); b = filt(b, lo, hi * k, 2)
    save('ui_' + kind, even(fade(wide(b, .35, .10, 3000, 46), .0008, .08), -22, .02), 192000)

# Касса: трещотка сразу, без тишины перед ней; самый верх чуть приглушён.
c = load(CASH, 1.0, True); e = np.abs(c).max(1); a = np.nonzero(e > .04 * e.max())[0][0]; c = filt(c[max(0, a - 60):][:int(1.45 * SR)], 140, 7500, 1)
save('ui_cash', even(fade(c, .0015, .35), -20, .15), 192000)

# Деталь или отделка встала на место: тяжёлая вещь в мягкое гнездо, без лязга.
def body(f, tau, s):
    t = np.arange(int(s * SR)) / SR; return np.sin(2 * np.pi * np.cumsum(f * (1 + .1 * np.exp(-t / .012))) / SR) * np.exp(-t / tau) * (1 - np.exp(-t / .0016))
def grain(wood, pitch, s, lo, hi, tau):
    w = filt(load(wood, pitch), lo, hi, 2); e = np.abs(w); k = np.nonzero(e > .35 * e.max())[0][0]; w = w[max(0, k - int(.0012 * SR)):][:int(s * SR)]; t = np.arange(len(w)) / SR
    return norm(w * np.exp(-t / tau) * (1 - np.exp(-t / .0008)))
b = empty(.6); put(b, body(82, .030, .3), 0, 1.0); put(b, body(151, .018, .2), .001, .45); put(b, grain(MW + 'wood_close_01.ogg', .62, .3, 110, 1000, .05), .001, .62)
m = trim(load('mechanical-sounds/lightclunk1.wav', .62), .05)[:int(.3 * SR)]; m = filt(m, 120, 1100, 2) * np.exp(-np.arange(len(m)) / SR / .05); put(b, norm(m), .004, .34)
b = b + conv(b, room(.35, 1100, 31, 1, .006)[:, 0])[:len(b)] * .22
save('seat', level(fade(filt(b, 50, 1900, 2), .001, .2), .6), 160000)
