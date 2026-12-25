"""Обстановка мастерской за монеты: дощатый пол, половик, печка с чайником. Координаты комнаты: x вправо, y от двери вглубь."""
reset(); rnd = random.Random(12)
# --- Дощатый пол вместо плит
f = Part('floor_boards'); f.use('floorwood', .5); w = .172; x = -2.85; k = 0
while x < 2.85:
    ys = [-2.90]; y = -2.90 + rnd.uniform(.7, 2.2)
    while y < 2.5: ys.append(y); y += rnd.uniform(1.4, 2.6)
    ys.append(2.85)
    for a, b in zip(ys, ys[1:]):
        f.box((x + w / 2, (a + b) / 2, -.016 + rnd.uniform(-.0015, .0015)), (w - .004, b - a - .003, .034), None, .003, tone=min(1, max(0, rnd.gauss(.5, .2))))
        for yy in (a + .03, b - .03):
            for xx in (.035, w - .035): f.lathe([(.0045, 0), (.004, .0012), (0, .0014)], 6, (x + xx, yy, .001), tone=.1)
    x += w; k += 1
f.build()
# --- Половик: ткань со складкой и бахромой
r = Part('rug'); r.use('rugwool', .5); L, W = 1.05, .68
def lift(px, py): return .0125 + .004 * mn.noise(Vector((px * 3, py * 3, 1))) + .016 * math.exp(-((px - .62 + .12 * py) / .055) ** 2) * (.5 + .5 * math.sin(py * 3 + 1)) + .010 * max(0, (px / L)) ** 8 * (py / W + 1) / 2
def bend(px, py): return (px + .012 * mn.noise(Vector((py * 3, px * 2, 3))), py + .014 * mn.noise(Vector((px * 2, py * 2, 5))))
r.grid(lambda u, v: (*bend((u * 2 - 1) * L, (v * 2 - 1) * W), lift((u * 2 - 1) * L, (v * 2 - 1) * W)), 72, 44)
for sy in (-1, 1): r.tube([(*bend((i / 40 * 2 - 1) * L, sy * W), lift((i / 40 * 2 - 1) * L, sy * W) - .005) for i in range(41)], .0075, 6, tone=.3)
r.use('rugfringe', .5)
for sx in (-1, 1):
    for i in range(86):
        py = (i + .5) / 86 * 2 * W - W; a = rnd.uniform(-.018, .018); p0 = Vector((*bend(sx * L, py), lift(sx * L, py) - .003)); r.tube([p0, p0 + Vector((sx * .035, a * .4, -.002)), p0 + Vector((sx * .075, a, -p0.z + .004))], [.0045, .0035, .0025], 5, tone=rnd.uniform(.3, .7))
r.build()
# --- Печка-буржуйка с трубой до потолка
s = Part('stove'); C = Vector((0, 0, 0)); s.use('stoveiron', .5)
s.lathe([(0, .17), (.17, .17), (.19, .185), (.19, .205), (.165, .215), (.158, .24), (.176, .30), (.196, .38), (.198, .45), (.182, .52), (.158, .565), (.150, .58), (.205, .588), (.212, .594), (.212, .610), (.206, .616), (.0, .616)], 40, edges={2: .9, 11: .9, 12: .9, 13: .9})
for z in (.30, .52): s.lathe([(.180 if z < .4 else .186, z - .012), (.196 if z < .4 else .194, z - .008), (.198 if z < .4 else .194, z + .008), (.182 if z < .4 else .182, z + .012)], 40)
for i in range(4):   # гнутые ножки
    a = D(45 + 90 * i); q = polar(1, a); s.tube([q * .15 + Z * .18, q * .20 + Z * .15, q * .215 + Z * .09, q * .20 + Z * .035, q * .225 + Z * .012], [.022, .020, .016, .013, .018], 8)
for rr in (.055, .098): s.lathe([(rr, .616), (rr, .6185), (rr + .004, .6185), (rr + .004, .616)], 32)
F = Vector((0, -1, 0))   # дверца смотрит в комнату
def on(u, v, d=0.0):   # точка на пузатом боку: u вбок, v высота
    a = -math.pi / 2 + u / .19; z = v; rr = .196 - .9 * (z - .41) ** 2 * 1.4 + d; return Vector((rr * math.cos(a), rr * math.sin(a), z))
n = 10
for (u0, u1, v0, v1, d) in ((-.085, .085, .335, .485, .012),):
    P = [[s._v(on(u0 + (u1 - u0) * i / n, v0 + (v1 - v0) * j / 6, d + (.004 if 0 < i < n and 0 < j < 6 else 0))) for j in range(7)] for i in range(n + 1)]
    holes = {(i, j) for i in range(2, n - 2) if i % 2 == 0 for j in (2, 3)}
    for i in range(n):
        for j in range(6):
            if (i, j) not in holes: s.face((P[i][j], P[i + 1][j], P[i + 1][j + 1], P[i][j + 1]), .4 if i in (0, n - 1) or j in (0, 5) else 0)
    rim = [P[i][0] for i in range(n + 1)] + [P[n][j] for j in range(1, 7)] + [P[i][6] for i in range(n - 1, -1, -1)] + [P[0][j] for j in range(5, 0, -1)]
    back = [s._v(Vector(s.v[i]) * 1.0 + Vector((-s.v[i].x, -s.v[i].y, 0)).normalized() * .02) for i in rim]
    for i in range(len(rim)): j = (i + 1) % len(rim); s.face((rim[j], rim[i], back[i], back[j]), .8)
s.box(on(0, .26, .012), (.12, .014, .035), None, .003)   # зольник
s.use('steel', .5); s.tube([on(.07, .41, .015), on(.075, .41, .045), on(.072, .385, .055), on(.07, .345, .05)], [.006, .006, .007, .009], 8)
s.lathe([(.010, 0), (.012, .006), (.006, .014), (.010, .020), (0, .026)], 10, on(0, .26, .018), F)
s.use('stoveiron', .5)
for z in (.36, .46): s.cyl(on(-.088, z - .014, .016), on(-.088, z + .014, .016), .008, seg=8)
s.cyl((0, .10, .600), (0, .10, .66), .062, .058, 24); s.lathe([(.055, .62), (.055, 2.93)], 24, (0, .10, 0))
for z in (1.02, 1.62, 2.22): s.lathe([(.0555, z), (.0595, z + .004), (.0595, z + .036), (.0555, z + .04)], 24, (0, .10, 0))
s.lathe([(.056, 2.865), (.115, 2.872), (.115, 2.880), (.056, 2.90)], 28, (0, .10, 0)); s.box((.075, .10, 1.32), (.05, .006, .022), None, .002)
s.build()
g = Part('stove_glow'); g.use('forgecoal', .5); g.grid(lambda u, v: on((u * 2 - 1) * .072, .36 + v * .09, -.022), 8, 4); g.build()
b = Part('stove_plate'); b.use('sheetzinc', .5); b.box((0, -.05, .004), (.58, .62, .006), None, .002); b.build()   # лист под печкой
# --- Чайник
t = Part('kettle'); kc = Vector((-.045, -.055, .619)); t.use('kettlepaint', .5)
t.lathe([(0, 0), (.080, 0), (.092, .006), (.098, .022), (.096, .050), (.084, .078), (.060, .098), (.052, .102), (.052, .106), (.050, .110), (.030, .120), (0, .123)], 32, kc, edges={1: .7, 6: .8, 7: .8})
t.tube([kc + Vector((-.082, 0, .035)), kc + Vector((-.115, 0, .050)), kc + Vector((-.135, 0, .085)), kc + Vector((-.158, 0, .108))], [.020, .016, .012, .010], 12)
t.use('blackpaint', .5); t.lathe([(.004, 0), (.004, .006), (.011, .012), (.011, .020), (0, .025)], 12, kc + Vector((0, 0, .121)))
t.use('steel', .5); t.tube([kc + Vector((math.cos(a) * .078, 0, .075 + math.sin(a) * .105)) for a in [math.pi * i / 14 for i in range(15)]], .0035, 6)
t.use('bench', .6); t.tube([kc + Vector((math.cos(a) * .078, 0, .075 + math.sin(a) * .105)) for a in [math.pi * i / 14 for i in range(5, 10)]], .0085, 8); t.build()
bpy.context.view_layer.update()
for name, at in (('rug', (.25, -1.05, 0)), ('stove', (-1.99, 2.10, 0)), ('stove_glow', (-1.99, 2.10, 0)), ('stove_plate', (-1.99, 2.10, 0)), ('kettle', (-1.99, 2.10, 0))): bpy.data.objects[name].location = at
bpy.context.view_layer.update()
bake(rays=24, dist=.5); export('assets/models/home.glb')
