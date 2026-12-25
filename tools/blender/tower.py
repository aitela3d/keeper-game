"""Размеры башни, проёмы и потёки. Общие для кладки (station.py) и сменной отделки (looks.py)."""
from kit import *
from mathutils import noise as mn
D = math.radians
SLAB_R, SLAB_Z0, SLAB_Z1 = 10.6, 6.35, 8.0
GAL_Z, GAL_R, DRUM_R = 24.0, 4.6, 2.3
LEGS = [(-7.19, -1.30), (-1.30, 7.19), (7.19, 1.30), (1.30, -7.19)]
LADDER_A = math.pi
DOOR_A, EXIT_A = math.pi, D(38)
WELL_R = 2.15
STAIR_A0, STAIR_TURN = D(196), D(900)
# Высота по повороту лестницы: у двери средней комнаты ровная площадка, рядом ступени чуть круче. Те же точки в station.gd (PROFILE).
PROFILE_ = [(0, 8.0), (460, 8.0 + 460 / 900 * 16), (680, 20.6), (732, 20.6), (900, 24.0)]
def stair_z(a): return 8.0 + (a - STAIR_A0) / STAIR_TURN * 16.0
def tower_r(z):
    t = (z - 8) / 15.6
    r = 3.12 - 0.42 * t - 0.06 * math.sin(t * math.pi)
    if z < 9.1: r += 0.16
    return r
def adist(a, b): return abs((a - b + math.pi) % TAU - math.pi)
# Окна башни: угол, низ, верх, полуширина. Стоят над ступенями винтовой лестницы.
def win(turn_deg, w=.30, h=1.0):
    a = STAIR_A0 + D(turn_deg); z = stair_z(a) + 1.15; return (a % TAU, z, z + h, w)
# Выше шестисот градусов окно уже попадает в толщу галереи: снаружи его не видно, а изнутри рама торчала из стены.
WINDOWS = [win(62), win(170), win(330), win(434), win(600)]
OPEN = [(DOOR_A, 8.0, 10.25, .62)] + WINDOWS
def opened(a, z, pad=0.0):
    r = tower_r(z)
    return any(adist(a, o[0]) * r < o[3] + pad and o[1] - pad < z < o[2] + pad for o in OPEN)
CRACKS = [(D(252), .5), (D(318), 2.1), (D(70), 4.0), (D(160), 7.0)]
def crack_d(a, z):
    d = 9
    for a0, s in CRACKS:
        c = a0 + .16 * math.sin(z * .55 + s) + .07 * math.sin(z * 1.9 + s * 3); d = min(d, adist(a, c) * tower_r(z))
    return d
LEAKS = [(D(296), 1.15, 1.0, 19), (D(318), .40, .95, 13), (D(272), .30, .85, 11), (D(246), .55, .9, 12), (D(222), .30, .8, 8), (D(198), .45, .85, 9), (D(160), .60, .95, 13), (D(126), .55, .95, 11), (D(96), .30, .8, 8), (D(66), .50, .9, 12), (D(34), .60, .95, 14), (D(8), .40, .9, 10), (D(345), .35, .85, 9)]
def tower_leak(p):
    a = math.atan2(p.y, p.x); s = 0
    for la, w, k, L in LEAKS:
        d = adist(a, la) * 2.8 / w; s = max(s, k * math.exp(-d * d) * max(0, 1 - max(0, 23.4 - p.z) / L))
    # сплошной ржавый воротник прямо под галереей, с рваным нижним краем
    s = max(s, .85 * max(0, 1 - max(0, 23.4 - p.z) / (2.6 + 2.4 * mn.noise(Vector((math.cos(a) * 3.1, math.sin(a) * 3.1, 4.2))))))
    for wa, z0, z1, w in WINDOWS:
        if p.z < z0 + .05: s = max(s, .75 * math.exp(-(adist(a, wa) * 2.9 / .24) ** 2) * max(0, 1 - (z0 - p.z) / 2.2))
    return min(1, s)
def axis(n, extra, tol):   # равномерная сетка, где края проёмов попадают точно на линии
    ex = []
    for e in sorted(extra):
        if 0 < e < 1 and (not ex or e - ex[-1] > 1e-5): ex.append(e)
    return sorted([i / n for i in range(n + 1) if i in (0, n) or all(abs(i / n - e) > tol for e in ex)] + ex)
