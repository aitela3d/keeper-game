"""Лёгкий гарпун на причале: труба-тренога, деревянная ложа, пружинный ствол, малый барабан. Узлы те же, что у большого."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
reset(); D = math.radians; X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)); FL = -1.05
b = Part('base'); b.use('blackpaint', .5); b.lathe([(0, FL), (.17, FL), (.17, FL + .025), (.09, FL + .045), (.062, FL + .10), (.055, FL + .78), (.072, FL + .80), (.072, FL + .87), (0, FL + .87)], 28, edges={1: 1, 6: 1, 7: 1}); b.use('iron', .4)
for k in range(6): b.bolt(polar(.135, TAU * k / 6, FL + .030), Z, .014, .014)
for k in range(3): a = TAU * k / 3 + .5; b.use('rust', .5); b.tube([polar(.05, a, FL + .52), polar(.20, a, FL + .16), polar(.27, a, FL + .01)], .017, 9); b.use('iron', .4); b.lathe([(0, 0), (.045, 0), (.045, .012), (.02, .02)], 14, polar(.27, a, FL), edges={1: 1})
b.build(); y = empty('yaw', (0, 0, 0)); t = Part('yoke'); t.use('brass', .5); t.lathe([(0, FL + .87), (.078, FL + .87), (.082, FL + .875), (.082, FL + .90), (.05, FL + .915), (0, FL + .915)], 28, edges={1: 1, 3: 1}); t.use('blackpaint', .5)
for sx in (-1, 1): t.tube([(0, 0, FL + .91), (sx * .05, 0, FL + .93), (sx * .082, 0, FL + .97), (sx * .082, 0, .02)], [.026, .024, .020, .018], 10); t.lathe([(0, -.014), (.030, -.014), (.032, 0), (.030, .014), (0, .014)], 18, (sx * .086, 0, 0), X, edges={1: 1, 2: 1})
t.build(y); p = empty('pitch', (0, 0, 0), y); c = Part('cradle')
def loft(p, rows, seg=22, pw=2.6):
    R = [[p._v((math.copysign(abs(math.cos(TAU * k / seg)) ** (2 / pw), math.cos(TAU * k / seg)) * hx, yy, zc + math.copysign(abs(math.sin(TAU * k / seg)) ** (2 / pw), math.sin(TAU * k / seg)) * hz)) for k in range(seg)] for yy, zc, hz, hx in rows]
    for A, B in zip(R, R[1:]):
        for k in range(seg): j = (k + 1) % seg; p.face((A[k], A[j], B[j], B[k]))
    p.face(R[0], .6); p.face(R[-1][::-1], .6)
c.use('bench', .6); loft(c, [(.40, -.030, .018, .026), (.38, -.032, .028, .034), (.10, -.036, .038, .042), (-.12, -.040, .042, .044), (-.26, -.052, .034, .034), (-.36, -.070, .034, .028), (-.46, -.092, .050, .028), (-.58, -.112, .066, .028), (-.60, -.114, .062, .024)]); c.use('brass', .6)
for yy in (.30, -.02): c.lathe([(.030, -.012), (.052, -.012), (.054, -.008), (.054, .008), (.052, .012), (.030, .012)], 26, (0, yy, -.012), Y, close=True, edges={1: 1, 3: 1})
c.use('iron', .5); c.cyl((-.09, 0, 0), (.09, 0, 0), .016, seg=14)
for sx in (-1, 1): c.box((sx * .050, -.27, -.075), (.010, .16, .12), None, .004)
c.tube([(0, -.22, -.09), (0, -.225, -.135), (0, -.27, -.15), (0, -.32, -.135), (0, -.33, -.10)], .0045, 7); c.use('steel', .5); c.tube([(0, -.265, -.09), (0, -.258, -.115), (0, -.268, -.135)], .004, 7); c.build(p)
n = Part('needle', (.05, -.10, .03)); n.use('blackpaint', .3); n.box((.05, -.10, .04), (.002, .002, .012), None, .0005); n.build(p)
r = Part('barrel'); r.use('blackpaint', .5); r.lathe([(.020, -.20), (.032, -.195), (.034, -.18), (.034, .34), (.030, .35), (.026, .88), (.031, .885), (.033, .90), (.033, .925), (.026, .93), (.014, .925)], 30, (0, 0, .018), Y, edges={1: 1, 3: .8, 6: 1, 8: 1}); r.use('brass', .5)
for yy in (.36, .62): r.lathe([(.026, -.010), (.0345, -.010), (.036, -.006), (.036, .006), (.0345, .010), (.026, .010)], 26, (0, yy, .018), Y, close=True, edges={1: 1, 3: 1})
r.use('steel', .5); r.tube([Vector((.044 * math.cos(a), .02 + .28 * a / (TAU * 16), .018 + .044 * math.sin(a))) for a in [TAU * i / 14 for i in range(14 * 16)]], .0042, 6)     # боевая пружина снаружи
r.use('blackpaint', .5); r.box((0, .90, .060), (.006, .020, .022), None, .001); r.box((0, -.15, .062), (.026, .020, .018), None, .002); r.use('brass', .8); r.lathe([(0, 0), (.0035, .002), (0, .006)], 8, (0, .90, .071)); r.build(p)
k = Part('breech', (0, -.20, .018)); k.use('brass', .5); k.lathe([(0, 0), (.030, 0), (.034, -.006), (.034, -.040), (.024, -.052), (0, -.056)], 24, (0, -.20, .018), Y, edges={1: 1, 3: 1}); k.use('steel', .6); k.tube([(.03, -.225, .018), (.075, -.235, .030)], .006, 8); k.lathe([(0, -.011), (.009, -.006), (.010, 0), (.007, .008), (0, .010)], 12, (.080, -.236, .032), X); k.build(p)
dc = Vector((0, -.27, -.155)); dm = Part('drum', dc); dm.use('drumrust', .5)
for sx in (-1, 1): dm.lathe([(a, zz * sx) for a, zz in [(0, -.004), (.080, -.004), (.088, -.008), (.095, -.004), (.095, .006), (.088, .010), (.035, .010), (0, .008)]], 34, dc + X * sx * .038, X, edges={2: 1, 4: 1})
dm.use('ropewire', .5); dm.tube([dc + Vector((-.028 + .056 * abs((i / 14 / 7) % 2 - 1), (.050 + .006 * (i // 98)) * math.cos(TAU * i / 14), (.050 + .006 * (i // 98)) * math.sin(TAU * i / 14))) for i in range(14 * 21)], .0055, 5); dm.build(p)
w = Part('wheel', (-.075, -.27, -.155)); w.use('steel', .5); w.box((-.066, -.235, -.155), (.008, .09, .018), None, .003); w.use('planks', .5); w.lathe([(0, 0), (.009, .002), (.013, .02), (.011, .05), (0, .056)], 14, (-.070, -.200, -.155), -X); w.build(p)
for nm, pos, rr in (('gear_a', (.066, -.27, -.155), .040), ('gear_b', (.066, -.205, -.155), .024)): g = Part(nm, pos); g.use('iron', .5); gear(g, pos, X, rr, .010, 20 if rr > .03 else 12, .008); g.build(p)
sp = Part('spear', (0, .87, .018)); o = Vector((0, .87, .018)); sp.use('steel', .5); sp.cyl(o - Y * .85, o + Y * .10, .0085, seg=14); sp.use('brass', .5); sp.lathe([(.008, 0), (.015, .002), (.015, .028), (.008, .030)], 16, o + Y * .075, Y, edges={0: 1, 1: 1, 2: 1}); sp.use('steel', .7)
sp.lathe([(.010, .10), (.013, .11), (.012, .16), (.006, .235), (0, .27)], 4, o, Y, edges={0: 1, 1: 1, 2: 1, 3: 1})
for sx in (-1, 1): sp.box(o + Vector((sx * .022, .125, 0)), (.006, .075, .010), (0, 0, D(28) * sx), .002)
sp.build(p); bake(rays=22, dist=.4); export('assets/models/lightgun.glb')
