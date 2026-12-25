"""Прибор у витрины, рама для карты на стене, выключатель. Запуск: tools/blender/bl.sh tools/blender/watch.py"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)); D = math.radians; rnd = random.Random(12)
def device():
    reset(); b = Part('stand'); b.use('blackpaint', .4)
    # чугунная тумба
    b.box((0, 0, .025), (.44, .36, .05), None, .012); b.box((0, 0, .075), (.34, .27, .05), None, .014)
    b.lathe([(.125, .10), (.098, .13), (.085, .20), (.078, .50), (.086, .60), (.12, .66), (.14, .69)], 28, edges={0: .7, 5: .6})
    for k in range(12): a = TAU * k / 12; b.box((.084 * math.cos(a), .084 * math.sin(a), .36), (.012, .016, .30), (0, 0, a), .005)
    for sx in (-1, 1):
        for sy in (-1, 1): b.bolt((sx * .185, sy * .145, .05), Z, .013, .012)
    # корпус: передняя панель наклонена к смотрителю (он стоит со стороны -Y)
    b.use('casepaint', .5); W = .50; prof = [(-.17, .69), (.17, .69), (.17, 1.10), (.08, 1.13), (-.19, .83)]
    for sx in (-1, 1):
        f = [b._v(Vector((sx * W / 2, y, z))) for y, z in prof]; b.face(f if sx > 0 else f[::-1], .2)
    for i in range(5):
        (y0, z0), (y1, z1) = prof[i], prof[(i + 1) % 5]; b.face([b._v(Vector((-W / 2, y0, z0))), b._v(Vector((W / 2, y0, z0))), b._v(Vector((W / 2, y1, z1))), b._v(Vector((-W / 2, y1, z1)))], .1)
    P0, P1 = Vector((0, -.19, .83)), Vector((0, .08, 1.13)); up = (P1 - P0).normalized(); n = X.cross(up).normalized(); L = (P1 - P0).length; R = Matrix((X, up, n)).transposed(); C = (P0 + P1) / 2; at = lambda u, v, d=0: C + X * u + up * v + n * d
    b.use('brass', .5)
    for v in (-L / 2 + .012, L / 2 - .012): b.box(at(0, v, .004), (W, .024, .014), R, .003)
    for u in (-W / 2 + .012, W / 2 - .012): b.box(at(u, 0, .004), (.024, L, .014), R, .003)
    for u in (-.238, 0, .238):
        for v in (-L / 2 + .012, L / 2 - .012): b.rivet(at(u, v, .011), n, .006)
    # гнездо кнопки
    bc = at(.115, -.055); b.lathe([(.078, 0), (.080, .010), (.068, .020), (.058, .020), (.056, .004)], 32, bc, n, edges={1: 1, 2: 1})
    for k in range(4): a = TAU * (k + .5) / 4; b.bolt(bc + (X * math.cos(a) + up * math.sin(a)) * .069 + n * .014, n, .005, .005)
    # стрелочный прибор слева
    gc = at(-.115, -.045); b.lathe([(.090, 0), (.094, .008), (.092, .022), (.080, .026), (.077, .012)], 36, gc, n, edges={1: 1, 2: 1}); b.use('dialface', .8); b.lathe([(.078, .010), (0, .010)], 36, gc, n); b.use('blackpaint', .2)
    for k in range(13):
        a = D(210 - k * 20); d = X * math.cos(a) + up * math.sin(a); b.box(gc + n * .0112 + d * .062, (.0026, .0012, .016 if k % 3 == 0 else .009), Matrix((n.cross(d), n, d)).transposed(), .0003)
    # окошко счётчика
    b.use('brass', .6); cc = at(0, .118)
    for v in (-.034, .034): b.box(cc + up * v + n * .006, (.246, .012, .016), R, .003)
    for u in (-.117, .117): b.box(cc + X * u + n * .006, (.012, .078, .016), R, .003)
    b.use('blackpaint', .15); b.box(cc + n * .001, (.226, .058, .004), R, .001); b.use('dialface', .6)
    for k in range(5): b.box(cc + X * (-.088 + k * .044) + n * .003, (.036, .050, .005), R, .002, tone=rnd.uniform(.4, .7))
    # патроны двух лампочек на крыше, звонок между ними
    b.use('brass', .5); tops = {}
    for id, u in (('a', -.17), ('b', .17)): c = Vector((u, .125, 1.115)); tops[id] = c; b.lathe([(.036, -.01), (.036, .012), (.028, .018), (.028, .030)], 20, c, Z, edges={1: 1, 2: 1})
    b.use('blackpaint', .5); b.cyl((0, .125, 1.10), (0, .125, 1.165), .009, seg=8); b.use('brass', .65); b.lathe([(.004, .072), (.03, .068), (.052, .048), (.060, .020), (.063, .008), (.058, .010), (.05, .038), (.0, .058)], 32, (0, .125, 1.10), Z, edges={4: 1}); b.lathe([(.009, 0), (.009, .008), (0, .011)], 10, (0, .125, 1.170), Z)
    # проволочная клетка над лампочками
    b.use('iron', .5)
    for id, c in tops.items():
        for k in range(4): a = TAU * k / 4 + .4; b.tube([c + polar(.032, a, .012), c + polar(.034, a, .05), c + polar(.024, a, .078), c + Vector((0, 0, .088))], .0022, 5)
        b.tube([c + polar(.0345, TAU * k / 16, .045) for k in range(16)], .002, 5, closed=True)
    # табличка-шильдик и кабели к витрине
    b.use('rubber', .3); b.tube([(-.10, .16, .74), (-.14, .26, .55), (-.22, .33, .20), (-.34, .34, .03), (-.55, .36, .025)], .016, 8); b.tube([(.06, .16, .74), (.05, .25, .5), (-.03, .32, .16), (-.18, .38, .025), (-.55, .43, .022)], .012, 8); b.build()
    B = Part('button'); B.recalc = True; B.origin = bc; B.use('buttonred', .5); B.lathe([(.040, .006), (.040, .030), (.052, .036), (.052, .044), (.044, .058), (.026, .066), (0, .069)], 32, bc, n, edges={2: .7, 3: .5}); B.build()
    N = Part('needle'); N.origin = gc + n * .016; N.use('blackpaint', .2); N.box(gc + n * .016 + up * .022, (.0030, .068, .0014), R, .0004); N.use('brass', .5); N.lathe([(.008, 0), (.008, .004), (0, .006)], 14, gc + n * .013, n); N.build()
    for id, c in tops.items(): q = Part('bulb_' + id); q.use('lampbulb'); q.lathe([(.018, .024), (.023, .036), (.024, .048), (.018, .062), (0, .070)], 18, c, Z); q.build()
    empty('digits', cc + n * .0062); empty('panel', at(0, 0, 0)); bake(rays=26, dist=.6); print('НАКЛОН', math.degrees(math.atan2(up.z, up.y))); export('assets/models/watch.glb')
def knife():
    """Рубильник: фарфоровая плита, медные губки, рычаг и проволочная петля поверх."""
    reset(); b = Part('knife_base'); b.use('enamel', .6); b.box((0, 0, 0), (.15, .030, .25), None, .008); b.use('brass', .6)
    for z in (-.075, .075):
        for sx in (-1, 1): b.box((sx * .011, -.030, z), (.004, .034, .030), None, .001)
        b.box((0, -.017, z), (.05, .006, .04), None, .002)
        for sx in (-1, 1): b.bolt((sx * .055, -.015, z * 1.35), -Y, .006, .005)
    b.use('iron', .5); b.tube([(-.066, -.016, .015), (-.066, -.085, .03), (-.03, -.108, .04), (.03, -.108, .04), (.066, -.085, .03), (.066, -.016, .015)], .0030, 6); b.build()
    a = Part('knife_arm'); a.origin = Vector((0, -.036, -.075)); a.use('brass', .7); a.box((0, -.036, .010), (.006, .016, .19), None, .002); a.use('blackpaint', .6); a.lathe([(0, 0), (.011, .002), (.013, .02), (.010, .05), (.013, .07), (0, .078)], 14, (0, -.036, .098), Z, edges={1: .6}); a.build(); bake(rays=20, dist=.3); export('assets/models/knife.glb')
def board():
    """Доска для карты: рама и пробка. Листы и булавки добавляет игра."""
    reset(); b = Part('board'); W, H = 1.36, .98; b.use('bench', .35)
    for sz in (-1, 1): b.box((0, 0, sz * (H / 2 - .02)), (W, .045, .055), None, .008, tone=rnd.uniform(.2, .5))
    for sx in (-1, 1): b.box((sx * (W / 2 - .02), .002, 0), (.055, .045, H - .06), None, .008, tone=rnd.uniform(.2, .5))
    b.use('cork', .5); b.box((0, .012, 0), (W - .06, .012, H - .06), None, .002); b.use('brass', .5)
    for sx in (-1, 1):
        for sz in (-1, 1): b.rivet((sx * (W / 2 - .02), -.022, sz * (H / 2 - .02)), -Y, .008)
    b.build(); p = Part('pin'); p.use('buttonred', .5); p.lathe([(.0, .0), (.0014, .001), (.0014, .010), (.006, .012), (.0065, .017), (.003, .021), (0, .022)], 12, (0, 0, 0), -Y); p.build(); bake(rays=20, dist=.4); export('assets/models/board.glb')
device(); knife(); board()
