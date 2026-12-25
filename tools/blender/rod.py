"""Удочка по эталону 05. Ось Z вдоль удилища, 10 колен по 0.27 м: игра сгибает их по цепочке. rod_L_K колено K уровня L, reel_L катушка, reel_L_crank рукоять."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
reset(); D = math.radians; X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)); SEG, N = .27, 10; rnd = random.Random(4)
rad = lambda L, t: (.0125, .0130, .0135, .0165)[L] * (1 - t) ** .75 + (.0026, .0028, .0030, .0040)[L]
for L in range(4):
    for k in range(N):
        p = Part(f'rod_{L}_{k}'); t0, t1 = k / N, (k + 1) / N; r = lambda t: rad(L, t)
        p.use(('planks', 'planks', 'gpudark', 'blackpaint')[L], (.3, .7, .5, .5)[L]); q = [(r(t0 + (t1 - t0) * i / 4), SEG * i / 4) for i in range(5)]
        if L < 2 and k > 0:     # бамбук: утолщения на узлах
            q = [(q[0][0], 0), (q[1][0], SEG * .3), (q[1][0] * 1.16, SEG * .335), (q[1][0] * 1.16, SEG * .35), (q[2][0], SEG * .385), (q[3][0], SEG * .75), (q[4][0], SEG)]
        p.lathe(q, 12, edges={2: .8})
        if k == 0:              # рукоять
            hr = .0185 + .002 * L; p.use(('rope', 'rope', 'bench', 'leather')[L], .5)
            if L < 2: p.tube([Vector((hr * math.cos(a) * .9, hr * math.sin(a) * .9, .015 + .24 * a / (TAU * 34))) for a in [TAU * i / 12 for i in range(12 * 34)]], .0042, 5)
            else: p.lathe([(0, .0), (hr * .9, .0), (hr, .01), (hr * .92, .09), (hr * 1.06, .17), (hr * .8, .25), (r(0), .26)], 22)
            p.use('brass', .6); p.lathe([(0, -.012), (hr * .8, -.012), (hr * 1.04, -.004), (hr * 1.04, .012), (hr * .9, .016)], 22, edges={1: 1, 3: 1})
        elif k == 1 and L: p.use(('', 'rope', 'brass', 'brass')[L], .6); p.lathe([(r(t0) + .001, .0), (r(t0) + .0035, .003), (r(t0) + .0035, .05), (r(t0) + .001, .054)], 18, edges={1: 1, 2: 1})
        if k >= 2:              # проводочное кольцо на обмотке
            R = .017 * (1 - t1) + .0075 + .002 * L; z = SEG * .93; rr = r(t1); c = Vector((0, rr + R + .003, z)); p.use(('iron', 'iron', 'steel', 'brass')[L], .5); p.tube([c + Vector((R * math.cos(a), 0, 0)) + Vector((0, R * math.sin(a), 0)) for a in [TAU * i / 18 for i in range(18)]], .0014 + .0003 * L, 6, closed=True)
            p.tube([Vector((0, rr, z - .030)), Vector((0, rr + .003, z - .012)), Vector((0, rr + .004, z))], .0013, 5); p.use('rope', .3); p.lathe([(rr, z - .032), (rr + .0016, z - .030), (rr + .0016, z - .008), (rr, z - .006)], 12, edges={0: .5, 2: .5})
        p.build()
# Катушка под удилищем: ось X, начало в центре
for L in range(4):
    R = (.034, .040, .046, .058)[L]; W = (.024, .028, .034, .044)[L]; m = ('iron', 'brass', 'brass', 'bronze')[L]; p = Part(f'reel_{L}'); p.use('blackpaint', .5); p.box((0, R + .010, 0), (.016, .010, .10), None, .003); p.tube([(0, R + .008, .0), (0, R * .5, .0)], .006, 8)
    for sx in (-1, 1):
        p.use(m, .6); p.lathe([(0, -.0025), (R * .96, -.0025), (R, 0), (R, .0025), (R * .9, .004), (R * .3, .004), (0, .006)], 32, (sx * W * .5, 0, 0), X * sx, edges={1: 1, 2: 1, 3: 1})
        for k in range(6 + L): a = TAU * k / (6 + L); p.use('gpudark', .2); p.lathe([(.0045, .0), (0, .0002)], 10, (sx * (W * .5 + .0043), math.cos(a) * R * .62, math.sin(a) * R * .62), X * sx)
    p.use('ropewire', .5); p.lathe([(R * .72, -W * .46), (R * .76, -W * .2), (R * .76, W * .2), (R * .72, W * .46)], 26, (0, 0, 0), X)
    for k in range(9): p.lathe([(R * .758, 0), (R * .775, W * .03), (R * .758, W * .06)], 26, (-W * .4 + k * W * .09, 0, 0), X)
    if L == 3: p.use('steel', .5); gear(p, (-W * .5 - .012, 0, 0), X, R * .7, .008, 26, .008); gear(p, (-W * .5 - .012, R * .92, 0), X, R * .34, .008, 13, .006)
    p.build(); c = Part(f'reel_{L}_crank'); c.use('steel', .6); x = W * .5 + .010; c.lathe([(0, -.004), (.008, -.004), (.009, .0), (.007, .006), (0, .007)], 14, (x, 0, 0), X)
    for sg in ((1,) if L < 2 else (1, -1)):
        c.box((x + .003, sg * R * .5, 0), (.0035, R * 1.05, .009), None, .0012); c.use(('planks', 'planks', 'bench', 'gpudark')[L], .5); c.lathe([(0, 0), (.0055, .001), (.0075, .008), (.0060, .020), (.0035, .023), (0, .023)], 12, (x + .004, sg * R * .98, 0), X); c.use('steel', .6)
    c.build()
b = Part('rod_bell'); b.use('brass', .8); b.lathe([(0, .020), (.004, .020), (.007, .016), (.0115, .010), (.0135, -.002), (.0155, -.012), (.0165, -.015), (.0150, -.015), (.0125, -.002), (.0100, .009), (0, .014)], 22, edges={6: 1}); b.lathe([(0, -.006), (.004, -.002), (.004, .002), (0, .006)], 10, (0, 0, -.014)); b.tube([(0, 0, .020), (0, .004, .026), (0, 0, .031), (0, -.004, .026), (0, 0, .020)], .0010, 5); b.build()
f = Part('float'); f.use('floatred', .5); f.lathe([(0, -.055), (.010, -.045), (.028, -.010), (.032, .010), (.026, .034), (.012, .050), (.006, .054)], 22); f.use('pillow', .6); f.lathe([(.0315, .006), (.0325, .008), (.0325, .016), (.0305, .018)], 22); f.use('blackpaint', .4); f.cyl((0, 0, .05), (0, 0, .14), .0035, seg=8); f.use('floatred', .7); f.lathe([(0, .135), (.007, .137), (.008, .150), (0, .158)], 10); f.build()
bake(rays=16, dist=.08); export('assets/models/rod.glb')
