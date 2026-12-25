"""Причал в работе: подъёмник с ящиком, сети, держатель удочки, наживка, кран на плите. Координаты мира Blender (y = -z игры).
Подвижное: lift_platform, crane_arm, crane_hook. Имена с номером показываются по уровню улучшения."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
reset(); D = math.radians; X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)); rnd = random.Random(21); DZ, SL = 1.5, 8.0
def beam(p, a, b, w=.10, h=.12, t=.012):
    """Двутавр от a до b."""
    a, b = Vector(a), Vector(b); d = (b - a).normalized(); u = X if abs(d.x) < .9 else Y; v = d.cross(u).normalized(); u = v.cross(d); R3 = Matrix((u, v, d)).transposed(); m = (a + b) / 2; L = (b - a).length
    p.box(m, (t, h, L), R3, .002); p.box(m + v * h / 2, (w, t, L), R3, .003); p.box(m - v * h / 2, (w, t, L), R3, .003)
def net(p, fn, nu, nv, r=.0045):
    """Сеть: нити по двум диагоналям сетки fn(u, v)."""
    g = [[Vector(fn(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
    for s in range(-nv, nu + 1, 2):
        a = [g[s + j][j] for j in range(nv + 1) if 0 <= s + j <= nu]; b = [g[s + j][nv - j] for j in range(nv + 1) if 0 <= s + j <= nu]
        for q in (a, b):
            if len(q) > 1: p.tube(q, r, 3, caps=False, tone=rnd.uniform(.3, .8))

# --- Держатель удочки: стальная труба на бортике, наклон в море
H = Vector((-16.72, -1.35, DZ + .06)); d = Vector((-.60, -.08, .80)).normalized(); h = Part('holder'); h.use('steel', .4); q = Z.rotation_difference(d)
h.lathe([(.038, 0), (.048, 0), (.050, .004), (.050, .46), (.048, .464), (.039, .464), (.039, .02)], 26, H, d, edges={1: 1, 3: 1, 4: 1}); h.use('rust', .5); h.box(H + Vector((-.06, 0, .10)), (.05, .15, .30), None, .006); h.box(H + Vector((.02, 0, -.04)), (.24, .20, .025), None, .005)
for z in (.10, .30): h.lathe([(.050, 0), (.059, .002), (.059, .032), (.050, .034)], 24, H + d * z, d, edges={0: 1, 1: 1, 2: 1}); h.bolt(H + d * (z + .017) + q @ X * .058, q @ X, .012, .016)
for y in (-.06, .06): h.bolt(H + Vector((.10, y, -.028)), Z, .011, .010)
h.build()
# --- Куча сети и каната у борта
n = Part('net_pile'); n.use('netting', .5); C = Vector((-12.9, 1.58, DZ))
for k in range(4):
    f1, f2, rr, hh = rnd.uniform(0, 6), rnd.uniform(0, 6), .56 - k * .09, .10 + k * .085
    def fold(u, v, f1=f1, f2=f2, rr=rr, hh=hh):
        a = TAU * u; r = rr * (.25 + .75 * v) * (1 + .16 * math.sin(3 * a + f1) + .09 * math.sin(7 * a + f2)); return C + Vector((math.cos(a) * r * 1.15, math.sin(a) * r * .74, .02 + hh * (1 - v ** 2.2) * (1 + .3 * math.sin(4 * a + f2)) + .028 * math.sin(9 * a + f1) * v))
    net(n, fold, 30, 12, .0085)
n.use('rope', .5)
for k in range(5): a0 = rnd.uniform(0, 6); n.tube([C + Vector((math.cos(a) * (.50 - .05 * k) * 1.1, math.sin(a) * (.34 - .03 * k), .10 + .055 * k + .03 * math.sin(3 * a + a0))) for a in [TAU * i / 40 + a0 for i in range(38)]], .021, 9)
n.tube([C + Vector((.5, .2, .06)), C + Vector((.8, .28, .02)), C + Vector((1.1, .12, .015)), C + Vector((1.3, .26, .02))], .021, 9)
for k in range(5): a = TAU * k / 5 + .4; n.use('pile', .6); n.lathe([(.012, -.028), (.034, -.024), (.040, 0), (.034, .024), (.012, .028)], 14, C + Vector((math.cos(a) * .5, math.sin(a) * .36, .10)), (math.sin(a), math.cos(a), .4), edges={0: .6, 3: .6})
n.build()

# --- Подъёмник: две стойки у борта, лебёдка наверху, клеть с ящиком
PX, PY = -11.85, -1.40; m = Part('lift_mast'); m.use('rust', .5); TOP = 10.7
for x in (PX - .84, PX + .84): beam(m, (x, -2.14, DZ - .1), (x, -2.14, TOP), .11, .12); m.box((x, -2.14, DZ + .012), (.26, .24, .024), None, .004)
beam(m, (PX - .95, -2.14, TOP + .05), (PX + .95, -2.14, TOP + .05), .11, .14); beam(m, (PX, -2.14, TOP + .14), (PX, -1.30, TOP + .14), .09, .12)
for z in (3.4, 5.6): m.box((PX, -2.16, z), (1.6, .05, .08), None, .006)
for a, b in (((PX - .8, 3.45), (PX + .8, 5.55)), ((PX + .8, 3.45), (PX - .8, 5.55)), ((PX - .8, 5.65), (PX + .8, 7.8)), ((PX + .8, 5.65), (PX - .8, 7.8))): m.tube([(a[0], -2.19, a[1]), (b[0], -2.19, b[1])], .014, 7)
for z in (6.9,): m.tube([(PX + .84, -2.10, z), (PX + 1.25, -1.9, z + .3)], .03, 8)      # раскос к плите
w = Vector((PX - .30, -2.02, TOP + .30)); [m.box((w.x + dx, -2.05, TOP + .16), (.05, .22, .13), None, .006) for dx in (-.20, .04)]; m.use('blackpaint', .5); m.lathe([(0, -.26), (.11, -.26), (.125, -.245), (.125, .10), (.11, .115), (0, .12)], 26, w, X, edges={1: 1, 3: 1})
for k in range(8): m.lathe([(.125, 0), (.137, .003), (.137, .011), (.125, .014)], 26, w + X * (-.20 + k * .034), X, edges={0: 1, 1: .5, 2: 1})
m.use('drumrust', .5); m.lathe([(0, 0), (.15, 0), (.155, .006), (.155, .018), (.09, .024), (.09, .22), (.155, .226), (.155, .238), (.15, .244), (0, .244)], 28, w + X * .16, X, edges={1: 1, 3: 1, 6: 1, 8: 1}); m.use('ropewire', .5); m.tube([w + Vector((.19 + .19 * a / (TAU * 12), .097 * math.cos(a), .097 * math.sin(a))) for a in [TAU * i / 12 for i in range(12 * 12)]], .0085, 5)
m.use('iron', .5); m.lathe([(.02, -.018), (.10, -.018), (.105, -.012), (.085, 0), (.105, .012), (.10, .018), (.02, .018)], 26, (PX, -1.34, TOP + .02), X, close=True, edges={1: 1, 4: 1}); m.box((PX, -1.34, TOP + .10), (.07, .05, .14), None, .006); m.build()
# пульт на стойке: две кнопки и лампочка
b = Part('lift_panel'); c = Vector((PX - .84, -2.02, DZ + 1.12)); b.use('casepaint', .5); b.box(c, (.15, .09, .24), None, .010); b.use('blackpaint', .4); b.box(c + Y * .047, (.115, .006, .20), None, .003); b.use('brass', .6); b.lathe([(.016, 0), (.024, 0), (.025, .004), (.025, .010), (.018, .012)], 22, c + Vector((0, .050, .035)), Y, close=True, edges={1: 1, 2: 1})
b.use('floatred', .5); b.lathe([(.0165, 0), (.0165, .013), (.012, .018), (0, .0195)], 20, c + Vector((0, .050, .035)), Y); b.use('nightbulb'); b.lathe([(.009, 0), (.008, .008), (0, .012)], 12, c + Vector((0, .050, .083)), Y); b.use('dialface', .6); b.box(c + Vector((0, .051, -.045)), (.08, .003, .028), None, .001)
b.use('rubber', .3); b.tube([c - Z * .12, c + Vector((0, -.02, -.30)), c + Vector((0, -.08, -.62)), c + Vector((-.06, -.10, -1.08))], .010, 7); b.build()
br = Part('lift_bridge'); br.use('rust', .5); br.box((-10.80, PY, SL - .06), (.62, 1.36, .08), None, .008); br.use('grate', .5); br.box((-10.80, PY, SL - .012), (.60, 1.30, .022), None, .004, tone=.6)
for k in range(14): br.box((-10.80, PY - .62 + k * .0954, SL + .002), (.58, .012, .012), None, .002)
br.build()
pf = empty('lift_platform', (PX, PY, DZ + .06)); g = Part('lift_cage'); g.use('rust', .5); o = Vector((PX, PY, DZ + .06))
for y in (-.64, .64): g.box(o + Vector((0, y, -.05)), (1.54, .06, .10), None, .006)
for x in (-.74, .74): g.box(o + Vector((x, 0, -.05)), (.06, 1.30, .10), None, .006)
g.use('grate', .5)
for k in range(20): g.box(o + Vector((-.70 + k * .0737, 0, -.014)), (.012, 1.26, .030), None, .002, tone=rnd.uniform(.3, .7))
g.use('rust', .4)
for x in (-.74, .74):   # дуга с тросом, направляющие башмаки
    g.tube([o + Vector((x, -.60, 0)), o + Vector((x, -.60, 1.05)), o + Vector((x * .96, -.48, 1.75)), o + Vector((x * .5, -.12, 2.02)), o + Vector((0, .06, 2.08))], .026, 9); g.box(o + Vector((x * 1.1, -.69, .20)), (.09, .10, .16), None, .008); g.box(o + Vector((x * 1.1, -.69, .95)), (.09, .10, .16), None, .008)
    g.tube([o + Vector((x, -.60, 1.0)), o + Vector((x, .58, 1.0)), o + Vector((x, .62, .5)), o + Vector((x, .62, 0))], .019, 8) if x < 0 else None
g.use('iron', .4); g.lathe([(.014, -.02), (.05, -.02), (.052, 0), (.05, .02), (.014, .02)], 18, o + Vector((0, .06, 2.12)), X, close=True, edges={0: .6, 1: 1}); g.build(pf)
def crate(name, c, sx, sy, h, tone, rows=3):
    p = Part(name); bh = h / rows
    for k in range(rows):
        for sg in (-1, 1): p.use('planks', tone); p.box(c + Vector((0, sg * (sy / 2 - .012), bh * (k + .5))), (sx, .022, bh - .012), (rnd.uniform(-.01, .01), 0, 0), .004, tone=rnd.uniform(tone - .2, tone + .2)); p.box(c + Vector((sg * (sx / 2 - .012), 0, bh * (k + .5))), (.022, sy - .046, bh - .012), None, .004, tone=rnd.uniform(tone - .2, tone + .2))
    for k in range(4 if name[5] == "0" else 0): p.box(c + Vector((0, -sy / 2 + sy * (k + .5) / 4, .012)), (sx - .04, sy / 4 - .008, .020), None, .003, tone=rnd.uniform(tone - .2, tone + .2))
    p.use('iron', .4)
    for x in (-1, 1):
        for y in (-1, 1):
            p.box(c + Vector((x * (sx / 2 - .035), y * (sy / 2 + .002), h / 2)), (.085, .006, h + .01), None, .002); p.box(c + Vector((x * (sx / 2 + .002), y * (sy / 2 - .035), h / 2)), (.006, .085, h + .01), None, .002)
            for k in range(rows): p.bolt(c + Vector((x * (sx / 2 - .035), y * (sy / 2 + .005), bh * (k + .5))), Y * y, .007, .006)
    p.build(pf)
crate('dock_0_crate', o + Vector((0, -.32, 0)), 1.16, .54, .34, .45, 2)
crate('dock_1_crate', o + Vector((0, -.32, .345)), 1.16, .54, .17, .7, 1); crate('dock_2_crate', o + Vector((0, -.32, .52)), 1.17, .55, .17, .7, 1)
crate('dock_3_crate', o + Vector((0, -.32, .695)), 1.18, .56, .17, .75, 1); crate('dock_4_crate', o + Vector((0, -.32, .87)), 1.19, .57, .19, .8, 1)

# --- Сети: стрелы над водой у борта, мешок в воде
for i, x in enumerate((-15.95, -14.95, -13.95)):
    p = Part(f'nets_{i + 1}'); p.use(('pile', 'blackpaint', 'steel')[i], .5); b0, tip = Vector((x, -2.05, DZ + .10)), Vector((x, -3.75, DZ + 1.15)); p.tube([b0, b0.lerp(tip, .5) + Z * .03, tip], [.045, .040, .030], 12); p.use('iron', .4); p.box((x, -2.10, DZ + .16), (.16, .30, .10), (D(32), 0, 0), .008); p.box((x, -2.32, DZ + .42), (.14, .06, .12), None, .008)
    p.lathe([(.015, -.014), (.045, -.014), (.048, 0), (.045, .014), (.015, .014)], 18, tip + Vector((0, -.03, -.05)), X, close=True, edges={0: .6, 1: 1}); p.use('rope', .5); p.tube([tip + Vector((0, -.07, -.05)), (x, -3.82, 1.15)], .009, 6); p.tube([tip + Vector((0, .01, -.04)), (x + .02, -2.9, DZ + .95), (x + .04, -2.18, DZ + .5)], .009, 6)
    c = Vector((x, -3.82, 1.15)); hoop = [c + Vector((.40 * math.cos(a), .40 * math.sin(a), -.42)) for a in [TAU * k / 28 for k in range(28)]]; p.use('iron', .5); p.tube(hoop, .011, 6, closed=True); p.use('rope', .5)
    for k in (3, 12, 21): p.tube([c, hoop[k]], .006, 5)
    p.use('netting', .5); net(p, lambda u, v: c + Vector((math.cos(TAU * u) * .40 * (1 - v ** 3 * .75) * (1 + .10 * math.sin(math.pi * v)), math.sin(TAU * u) * .40 * (1 - v ** 3 * .75) * (1 + .10 * math.sin(math.pi * v)), -.42 - 1.35 * v)), 24, 18, .0045)
    p.use('pile', .6)
    for k in range(0, 28, 7): p.lathe([(.010, -.026), (.030, -.022), (.036, 0), (.030, .022), (.010, .026)], 12, hoop[k], hoop[(k + 1) % 28] - hoop[k], edges={0: .6, 3: .6})
    p.build()

# --- Наживка на полочке у держателя
B = Vector((-16.70, -.62, DZ + .43)); p = Part('bait_0'); p.use('planks', .5); p.box(B + Vector((-.04, 0, -.012)), (.30, .52, .022), None, .004); p.use('iron', .4); [p.tube([B + Vector((.09, y, -.02)), B + Vector((-.185, y, -.15))], .007, 6) for y in (-.18, .18)]; [p.box(B + Vector((-.178, y, -.10)), (.012, .035, .16), None, .002) for y in (-.18, .18)]; p.build()
p = Part('bait_1'); c = B + Vector((0, -.16, 0)); p.use('steel', .4); p.lathe([(0, 0), (.048, 0), (.050, .003), (.049, .094), (.051, .096), (.051, .100), (.046, .100), (.046, .060), (0, .058)], 28, c, edges={1: 1, 4: 1, 5: 1, 6: .6}); p.use('copperpipe', .3)
for k in range(9): a = rnd.uniform(0, TAU); p.tube([c + polar(.034 * rnd.random(), a, .060), c + polar(.030, a + .8, .070 + .02 * rnd.random()), c + polar(.022, a + 2, .062)], .0035, 5)
p.build(); p = Part('bait_2'); c = B; p.use('bench', .5); p.box(c + Z * .006, (.15, .15, .012), None, .003)
for k in range(5): x = -.055 + .0275 * k; p.use(('steel', 'brass', 'copperpipe', 'steel', 'brass')[k], .7); p.lathe([(0, 0), (.0085, .0015), (.0095, .003), (0, .0045)], 16, c + Vector((x, .012 * (k % 2), .013))); p.box(c + Vector((x, .034 + .012 * (k % 2), .015)), (.008, .030, .002), None, .0008); p.use('floatred', .5); p.lathe([(0, 0), (.0035, .003), (.0035, .010), (0, .014)], 8, c + Vector((x, -.022, .014)), -Y); p.use('steel', .5); p.tube([c + Vector((x, -.030, .015)), c + Vector((x, -.046, .013)), c + Vector((x + .006, -.048, .019)), c + Vector((x + .006, -.040, .022))], .0011, 5)
p.build(); p = Part('bait_3'); c = B + Vector((0, .17, 0)); p.use('bottle'); p.lathe([(0, 0), (.040, 0), (.044, .006), (.044, .085), (.034, .098), (.032, .110)], 26, c); p.use('brass', .6); p.lathe([(0, .128), (.034, .128), (.036, .125), (.036, .108), (.033, .106)], 24, c, edges={1: 1, 2: 1, 3: 1}); p.use('nightbulb')
for k in range(7): a = rnd.uniform(0, TAU); p.lathe([(0, -.007), (.006, -.002), (.005, .005), (0, .008)], 8, c + polar(.026 * rnd.random(), a, .018 + .010 * k))
p.build()

# --- Кран на плите: колонна, поворотная стрела, крюк. Позже мотор, потом магнит
CR = Vector((-9.39, 2.0, SL)); AR = 4.46; p = Part('crane_1'); p.use('blackpaint', .5); p.lathe([(0, 0), (.36, 0), (.36, .035), (.20, .05), (.15, .09), (.13, .20), (.12, 2.95), (.16, 2.97), (.16, 3.06), (0, 3.08)], 28, CR, edges={1: 1, 7: 1, 8: 1}); p.use('iron', .5); [p.bolt(CR + polar(.29, TAU * k / 8, .042), Z, .02, .02) for k in range(8)]
for k in range(3): a = TAU * k / 3 + .4; R3 = Matrix.Rotation(a, 3, 'Z'); p.use('blackpaint', .5); p.box(CR + polar(.21, a, .22), (.16, .022, .34), R3, .004)
p.build(); arm = empty('crane_arm', CR + Z * 3.1); q = Part('crane_1_boom'); a0 = CR + Z * 3.1; q.use('rust', .5); q.lathe([(0, 0), (.17, 0), (.17, .10), (.10, .13), (.09, .62), (0, .64)], 24, a0, edges={1: 1, 2: 1}); beam(q, a0 + Vector((-.55, 0, .20)), a0 + Vector((AR + .15, 0, .20)), .12, .17); q.use('iron', .5); q.tube([a0 + Vector((0, 0, .60)), a0 + Vector((AR * .62, 0, .29))], .016, 7); q.tube([a0 + Vector((0, 0, .60)), a0 + Vector((-.50, 0, .29))], .016, 7)
q.lathe([(.02, -.018), (.095, -.018), (.10, -.012), (.082, 0), (.10, .012), (.095, .018), (.02, .018)], 24, a0 + Vector((AR, 0, .05)), Y, close=True, edges={1: 1, 4: 1}); q.box(a0 + Vector((AR, 0, .12)), (.05, .07, .12), None, .006); q.use('drumrust', .5); q.lathe([(0, -.15), (.13, -.15), (.135, -.14), (.135, -.13), (.08, -.125), (.08, .125), (.135, .13), (.135, .14), (.13, .15), (0, .15)], 26, a0 + Vector((-.38, 0, .42)), Y, edges={1: 1, 3: 1, 6: 1, 8: 1}); q.use('ropewire', .5); q.tube([a0 + Vector((-.38, 0, .42)) + Vector((.088 * math.cos(a), -.11 + .22 * a / (TAU * 11), .088 * math.sin(a))) for a in [TAU * i / 10 for i in range(110)]], .009, 5)
q.tube([a0 + Vector((-.33, 0, .50)), a0 + Vector((AR - .02, 0, .15))], .007, 5); q.use('steel', .5); q.tube([a0 + Vector((-.38, .15, .42)), a0 + Vector((-.38, .22, .42)), a0 + Vector((-.38, .22, .20)), a0 + Vector((-.38, .32, .20))], .012, 7); q.build(arm)
q = Part('crane_2_motor'); c = a0 + Vector((-.62, 0, .12)); q.use('casepaint', .6); q.lathe([(0, -.20), (.12, -.20), (.135, -.185), (.135, .15), (.12, .165), (0, .17)], 26, c + Z * .30, Y, edges={1: 1, 3: 1}); [q.lathe([(.135, 0), (.147, .003), (.147, .010), (.135, .013)], 26, c + Vector((0, -.15 + k * .035, .30)), Y, edges={0: 1, 1: .5, 2: 1}) for k in range(8)]; q.use('iron', .5); gear(q, a0 + Vector((-.38, -.20, .42)), Y, .13, .03, 26, .02); gear(q, a0 + Vector((-.57, -.20, .42)), Y, .065, .03, 13, .014); q.use('casepaint', .5); q.box(a0 + Vector((-.55, 0, .008)), (.30, .32, .22), None, .015); q.use('iron', .5); q.box(a0 + Vector((-.61, 0, .285)), (.20, .22, .05), None, .006); q.use('casepaint', .5); q.build(arm)
hk = empty('crane_hook', a0 + Vector((AR + .10, 0, -.45))); h0 = a0 + Vector((AR + .10, 0, -.45)); q = Part('crane_1_hook'); q.use('blackpaint', .4); q.lathe([(0, .10), (.05, .10), (.075, .06), (.075, -.02), (.04, -.07), (0, -.07)], 20, h0, edges={1: 1, 2: .6}); q.use('steel', .4); q.tube([h0 + Vector((0, 0, -.06)), h0 + Vector((0, 0, -.13)), h0 + Vector((.05, 0, -.18)), h0 + Vector((.055, 0, -.24)), h0 + Vector((0, 0, -.285)), h0 + Vector((-.055, 0, -.25)), h0 + Vector((-.06, 0, -.205))], [.013, .015, .018, .020, .019, .014, .006], 10); q.build(hk)
q = Part('crane_3_magnet'); q.use('casepaint', .6); q.lathe([(0, -.30), (.30, -.30), (.33, -.32), (.34, -.34), (.34, -.42), (.33, -.435), (0, -.435)][::-1], 36, h0, edges={1: 1, 2: 1, 3: 1, 4: 1}); q.use('steel', .5); q.lathe([(0, -.437), (.31, -.437), (.31, -.45), (.24, -.45), (.24, -.438), (.17, -.438), (.17, -.45), (0, -.45)][::-1], 36, h0, edges={k: 1 for k in range(7)}); q.use('iron', .5); [q.tube([h0 + Vector((0, 0, -.25)), h0 + polar(.27, TAU * k / 3, -.31)], .010, 6) for k in range(3)]; q.build(hk)
bake(rays=16, dist=.5); export('assets/models/dock_gear.glb')
