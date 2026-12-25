"""Комната с видеокартой (эталоны 04, 12), мастерская (06, 08), рычаг лампы. interior.py card|shop|lever"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from mathutils import noise as mn
D = math.radians; X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
what = sys.argv[sys.argv.index('--') + 1]
rnd = random.Random(what); reset()

def masonry(p, fmap, L, z0, z1, hole, hs=(.30, .36, .42), ws=(.5, .7, .9, 1.1), closed=False, tone=.5, gap=.006, amp=.014, cuts=((), ())):
    """Кладка по развёртке: fmap(u, z, глубина) -> точка. hole(u, z, pad) -> проём."""
    z = z0
    while z < z1 - 1e-4:
        h = rnd.choice(hs); h = z1 - z if z1 - z - h < .18 else h
        a = rnd.uniform(0, .5) if closed else -rnd.uniform(0, .5); end = a + L if closed else L
        while a < end - 1e-4:
            w = rnd.choice(ws) * rnd.uniform(.88, 1.12); w = end - a if end - a - w < .28 else w
            u0, u1 = (a, a + w) if closed else (max(0, a), min(L, a + w)); a += w
            if u1 - u0 < .05: continue
            nu, nv = max(2, round((u1 - u0) / .2)), 2; t = min(1, max(0, rnd.gauss(tone, .16))); j = rnd.uniform(-.010, .012)
            gu = [0, .02 / (u1 - u0)] + [i / nu for i in range(1, nu)] + [1 - .02 / (u1 - u0), 1]; gv = [0, .02 / h, .5, 1 - .02 / h, 1]
            # Линии точно по краям проёма: камень режется ровно, без перекошенных кусков в углах.
            gu = sorted(gu + [f for f in (((c - u0 - gap) / (u1 - u0 - 2 * gap)) for c in cuts[0]) if .002 < f < .998 and all(abs(f - q) > 1e-4 for q in gu)])
            gv = sorted(gv + [f for f in (((c - z - gap) / (h - 2 * gap)) for c in cuts[1]) if .002 < f < .998 and all(abs(f - q) > 1e-4 for q in gv)])
            I = {}
            for i, gu_ in enumerate(gu):
                for k, gv_ in enumerate(gv):
                    u = u0 + gap + (u1 - u0 - 2 * gap) * gu_; zz = z + gap + (h - 2 * gap) * gv_; rim = i in (0, len(gu) - 1) or k in (0, len(gv) - 1)
                    n = mn.noise(Vector((u * 3, zz * 3, 1.3))) * amp + mn.noise(Vector((u * 9, zz * 9, 7))) * amp * .45
                    I[i, k] = (u, zz, (j + n) if not rim else -.028 + n * .4)
            V = {}
            for i in range(len(gu) - 1):
                for k in range(len(gv) - 1):
                    um = (I[i, k][0] + I[i + 1, k][0]) / 2; zm = (I[i, k][1] + I[i, k + 1][1]) / 2
                    if hole(um, zm, 0): continue
                    q = []
                    for c in ((i, k), (i + 1, k), (i + 1, k + 1), (i, k + 1)):
                        if c not in V: V[c] = p._v(fmap(*I[c]))
                        q.append(V[c])
                    rim = i in (0, len(gu) - 2) or k in (0, len(gv) - 2); p.face(q, 1.0 if rim else 0.0, t)
        z += h

def _coil_doc(): pass
def coil(p, c, r, wraps, layers, rr, mat='rope'):
    p.use(mat, .5); pts = []
    for l in range(layers):
        for i in range(wraps * 26):
            a = TAU * i / 26; f = i / 26; R = r + (f if l % 2 == 0 else wraps - f) * rr * 1.9 + rnd.uniform(-.004, .004)
            pts.append(Vector(c) + Vector((R * math.cos(a), R * math.sin(a), rr + l * rr * 1.75 + .006 * math.sin(a * 3 + l))))
    p.tube(pts, rr, 7, twist=.5)

def flags(p, fn_in, x0, x1, y0, y1, z=0.0):
    yy = y0
    while yy < y1:
        h = rnd.uniform(.55, .85); xx = x0 - rnd.uniform(0, .6)
        while xx < x1:
            w = rnd.uniform(.6, 1.15); cx, cy = xx + w / 2, yy + h / 2
            if fn_in(cx, cy): p.box((cx, cy, z - .04 + rnd.uniform(-.004, .004)), (w - .014, h - .014, .08), (rnd.uniform(-.004, .004), rnd.uniform(-.004, .004), 0), .012, tone=min(1, max(0, rnd.gauss(.5, .2))))
            xx += w
        yy += h

def card():
    R, H = 3.4, 3.0; WA = [D(90 + 47), D(90 - 47)]; HW, SILL, SPR = .74, 1.08, 1.98; DOOR = D(270)
    ad = lambda a, b: abs((a - b + math.pi) % TAU - math.pi)
    def in_win(a, z, pad=0):
        for w in WA:
            u = ad(a, w) * R
            if SILL - pad < z < SPR and u < HW + pad: return True
            if z >= SPR and math.hypot(u, z - SPR) < HW + pad: return True
        return False
    door = lambda a, z, pad=0: ad(a, DOOR) * R < .55 + pad and z < 2.12 + pad
    w = Part('room'); w.recalc = False; w.use('roomstone', .5)
    def fit(a, z):
        # Кладка не заходит в арочные окна: углы камней сдвигаются на край дуги, ниже дуги линии стоят точно по проёму.
        for w0 in WA:
            u = (a - w0 + math.pi) % TAU - math.pi; u *= R
            r = math.hypot(u, z - SPR)
            if z >= SPR and 1e-4 < r < HW: return w0 + u * HW / r / R, SPR + (z - SPR) * HW / r
        return a, z
    def fm(u, z, d):
        a, z = fit(-u / R, z); return polar(R - d, a, z)
    LC = TAU * R; US = [(-w0 * R + sg * HW) % LC + k * LC for w0 in WA for sg in (-1, 1) for k in (0, 1)]; ZS = (SILL, SPR)
    gone = lambda a, z, pad: in_win(a, z, 0 if z < SPR else pad)
    masonry(w, fm, LC, 1.0, H, lambda u, z, pad: gone(-u / R, z, -.05) or door(-u / R, z), closed=True, cuts=(US, ZS))
    w.use('mortar', .3); N = 150
    GU = sorted([i / N for i in range(N + 1)] + [c / LC for c in US if c < LC]); GZ = sorted([j / 44 * H for j in range(45)] + list(ZS))
    w.grid(lambda u, v: polar(R + .022, *fit(-GU[round(u * (len(GU) - 1))] * TAU, GZ[round(v * (len(GZ) - 1))])), len(GU) - 1, len(GZ) - 1,
           skip=lambda i, j: gone(-(GU[i] + GU[i + 1]) / 2 * TAU, (GZ[j] + GZ[j + 1]) / 2, -.08) or door(-(GU[i] + GU[i + 1]) / 2 * TAU, (GZ[j] + GZ[j + 1]) / 2))
    w.build()
    t = Part('trim'); t.use('wainscot', .5)
    nb = 118
    for k in range(nb):
        a = TAU * (k + .5) / nb
        if ad(a, DOOR) * R < .62: continue
        t.box(polar(R - .02 - rnd.uniform(0, .006), a, .52), (.024, TAU * R / nb - .006, .92), (0, 0, a), .004, tone=rnd.random())
    for z0, dz, dr in ((1.0, .05, .055), (.93, .07, .036), (.06, .12, .04)):
        for k in range(60):
            a = TAU * (k + .5) / 60
            if ad(a, DOOR) * R < .70: continue
            t.box(polar(R - .02 - dr / 2, a, z0), (dr, TAU * R / 60 + .004, dz), (0, 0, a), .008, tone=.5 + .3 * math.sin(k))
    for wa in WA:       # окна: откос, рама, переплёт
        q = polar(1, wa); s = Vector((-q.y, q.x, 0)); R3 = Matrix((s, q, Z)).transposed(); RW = R + .20
        t.use('roomstone', .4)
        out = [(-HW, SILL), (HW, SILL)] + [(HW * math.cos(D(i * 15)), SPR + HW * math.sin(D(i * 15))) for i in range(13)]
        for i in range(len(out)):
            (u0, a0), (u1, a1) = out[i], out[(i + 1) % len(out)]
            F = [q * math.sqrt(R * R - u0 * u0) + s * u0 + Z * a0, q * math.sqrt(R * R - u1 * u1) + s * u1 + Z * a1, q * (RW + .1) + s * u1 + Z * a1, q * (RW + .1) + s * u0 + Z * a0]
            t.face([t._v(x) for x in F], 0, .4)
        for i in range(9):   # клинчатая арка
            a = D(10 + i * 20); rr = HW + .13; c = q * (math.sqrt(R * R - (rr * math.cos(a)) ** 2) - .015) + s * rr * math.cos(a) + Z * (SPR + rr * math.sin(a))
            rot = R3 @ Matrix.Rotation(-(a - D(90)), 3, 'Y'); t.box(c, (.235, .10, .25), rot, .014, tone=rnd.uniform(.35, .65))
        t.box(q * (R - .04) + Z * (SILL - .044), (HW * 2 + .3, .30, .10), R3, .015)
        t.use('blackpaint', .5); fr = lambda u, z: q * RW + s * u + Z * z
        t.tube([fr(-HW + .02, SILL + .03), fr(-HW + .02, SPR)] + [fr(-(HW - .02) * math.cos(D(i * 12)), SPR + (HW - .02) * math.sin(D(i * 12))) for i in range(16)] + [fr(HW - .02, SPR), fr(HW - .02, SILL + .03)], .030, 6)
        t.box(fr(0, SILL + .03), (HW * 2, .05, .05), R3, .008)
        for z0 in (SPR, (SPR + SILL) / 2 + .02): t.box(fr(0, z0), (HW * 2, .04, .034), R3, .006)
        for u in (-.25, .25): t.box(fr(u, (SILL + SPR) / 2), (.030, .038, SPR - SILL), R3, .005)
        t.tube([fr(-.25 * math.cos(D(i * 18)), SPR + .25 * math.sin(D(i * 18))) for i in range(11)], .014, 6)
        for a in (45, 90, 135): c0, c1 = fr(.25 * math.cos(D(a)), SPR + .25 * math.sin(D(a))), fr((HW - .03) * math.cos(D(a)), SPR + (HW - .03) * math.sin(D(a))); t.tube([c0, c1], .013, 6)
    t.use('planks', .5)        # потолок шатром
    NB = 16; top = Vector((0, 0, 4.35)); t.use('caseback', .2); t.lathe([(R + .3, H + .16), (.0, 4.62)], 48); t.use('planks', .5)
    for k in range(NB):
        a = TAU * k / NB; p0, p1 = polar(R + .05, a, H + .02), polar(.22, a, 4.26); d = (p1 - p0).normalized(); s = Z.cross(polar(1, a)); R3 = Matrix((d, s, d.cross(s))).transposed()
        t.box((p0 + p1) / 2, ((p1 - p0).length, .10, .17), R3, .012, tone=rnd.uniform(.3, .7))
        for j in range(9):
            f0, f1 = j / 9, (j + 1) / 9 - .012; b0 = a + TAU / NB
            P = [polar(R + .08, a, H + .11).lerp(polar(.1, a, 4.42), f) for f in (f0, f1)]; Q = [polar(R + .08, b0, H + .11).lerp(polar(.1, b0, 4.42), f) for f in (f0, f1)]
            t.face([t._v(P[0]), t._v(Q[0]), t._v(Q[1]), t._v(P[1])], 0, rnd.uniform(.2, .8))
    t.lathe([(0, 4.18), (.26, 4.2), (.28, 4.34), (0, 4.4)], 16); t.lathe([(R - .10, H - .10), (R + .06, H - .10), (R + .06, H + .06), (R - .12, H + .06)], 60, close=True, edges={0: .5, 2: .3, 3: .6})
    t.use('iron', .4)         # кольца на стенах
    for a in (D(90 + 88), D(90 - 88)):
        c = polar(R - .05, a, 1.50); q = polar(1, a); s = Z.cross(q); t.box(c, (.03, .16, .26), (0, 0, a), .01); t.tube([c - q * .05 + s * .085 * math.cos(b) + Z * (.085 * math.sin(b) - .10) for b in [TAU * i / 22 for i in range(22)]], .015, 8, closed=True)
    for sx in (-1, 1): t.use('roomstone', .4); t.box((sx * .66, -R + .02, 1.06), (.22, .42, 2.12), None, .02)
    t.box((0, -R + .02, 2.24), (1.54, .42, .24), None, .02)
    t.build()
    gl = Part('window_glass'); gl.recalc = False; gl.use('foggyglass')
    for wa in WA:
        q = polar(1, wa); s = Vector((-q.y, q.x, 0)); RW = R + .205; gl.face([gl._v(q * RW + s * u + Z * z) for u, z in [(-HW, SILL), (HW, SILL)] + [(HW * math.cos(D(i * 15)), SPR + HW * math.sin(D(i * 15))) for i in range(13)]])
    gl.build()
    f = Part('floor'); f.use('roomflag', .5); flags(f, lambda x, y: math.hypot(x, y) < R + .35, -R - .2, R + .2, -R - .2, R + .2); f.use('mortar', .2); f.lathe([(0, -.03), (R + .1, -.03)], 40); f.build()
    # Барометр слева
    c = Part('dial'); bc = polar(R - .05, D(90 + 72), 1.92); q = -polar(1, D(90 + 72)); c.use('brass', .5)
    c.lathe([(0, -.06), (.16, -.06), (.17, -.02), (.19, -.005), (.19, .035), (.17, .05), (.158, .045), (.155, .02), (0, .02)], 36, bc, q, edges={2: 1, 4: 1, 5: 1}); c.lathe([(0, 0), (.05, .01), (.05, .05), (.02, .09), (0, .1)], 16, bc + Z * .19, Z); c.use('dialface', .8); c.lathe([(.154, .024), (0, .024)], 36, bc, q)
    c.use('blackpaint', .2); s = Z.cross(q); 
    for k in range(24): a = TAU * k / 24; d = s * math.cos(a) + Z * math.sin(a); c.box(bc + q * .026 + d * .135, (.004, .002, .02 if k % 2 else .032), Matrix((q.cross(d), q, d)).transposed(), .0005)
    d = s * math.cos(1.1) + Z * math.sin(1.1); c.box(bc + q * .03 + d * .05, (.007, .003, .16), Matrix((q.cross(d), q, d)).transposed(), .001); c.build()
    # --- Витрина: восьмигранник, клёпаная рама
    V = [(-.54, -.42), (.54, -.42), (.84, -.10), (.84, .34), (.54, .62), (-.54, .62), (-.84, .34), (-.84, -.10)]; c0 = Vector((0, .35, 0)); P2 = lambda i, z, k=1.0: c0 + Vector((V[i % 8][0] * k, V[i % 8][1] * k, z)); BZ, TZ = .74, 2.92
    cs = Part('case'); cs.use('casepaint', .5)
    for i in range(8):
        a, b = P2(i, 0), P2(i + 1, 0); d = (b - a).normalized(); n = Vector((d.y, -d.x, 0)); L = (b - a).length; R3 = Matrix((d, n, Z)).transposed(); m = (a + b) / 2
        cs.box(m + Z * BZ / 2 - n * .02, (L, .04, BZ - .1), R3, .004)
        for zz, hh, dep in ((.05, .10, .10), (BZ - .02, .10, .11), (TZ, .13, .10)): cs.box(m + Z * zz, (L + .05, dep, hh), R3, .012, tone=rnd.random())
        cs.box(m + Z * (BZ + .055), (L + .02, .07, .05), R3, .008)
        np_ = max(1, round(L / .52))
        for k in range(np_ + 1):
            cs.box(a + d * (L * k / np_) + Z * BZ / 2 + n * .008, (.085, .05, BZ - .12), R3, .008)
        nr = max(3, round(L / .115))
        for k in range(nr):
            u = a + d * (L * (k + .5) / nr)
            for zz, dep in ((.05, .05), (BZ - .02, .055), (TZ, .05)): cs.rivet(u + Z * zz + n * dep, n, .014)
        post = P2(i, (BZ + TZ) / 2); on = Vector((V[i][0], V[i][1] - .1, 0)).normalized(); s = Z.cross(on); R4 = Matrix((s, on, Z)).transposed()
        cs.box(post, (.10, .055, TZ - BZ), R4, .010, tone=rnd.random())
        for k in range(11):
            cs.bolt(post + Z * (-(TZ - BZ) / 2 + .10 + k * (TZ - BZ - .2) / 10) + on * .027, on, .017, .017)
    top = [cs._v(P2(i, TZ + .065)) for i in range(8)]; cs.face(top, 0); cs.face([cs._v(P2(i, TZ - .06)) for i in range(8)][::-1], 0)
    cs.use('casefloor', .5); cs.face([cs._v(P2(i, BZ + .02, .98)) for i in range(8)], 0)
    cs.use('caseback', .4)
    a, b = P2(4, 0), P2(5, 0); cs.box((a + b) / 2 + Vector((0, -.02, (BZ + TZ) / 2)), (1.0, .025, TZ - BZ - .1), None, .004)
    cs.use('brass', .5)      # лампа внутри
    L0 = c0 + Vector((-.36, .28, TZ - .06)); cs.tube([L0, L0 + Vector((0, 0, -.10)), L0 + Vector((.05, -.03, -.16)), L0 + Vector((.10, -.06, -.17))], .011, 8)
    ld = Vector((.62, -.28, -.73)).normalized(); lc = L0 + Vector((.11, -.065, -.175)); cs.lathe([(.022, -.05), (.03, -.02), (.05, .02), (.095, .085), (.100, .09), (.094, .088), (.046, .018)], 24, lc, ld, edges={3: 1})
    cs.build()
    bl = Part('case_bulb'); bl.use('casebulb'); bl.lathe([(0, .02), (.024, .035), (.030, .055), (.022, .078), (0, .086)], 14, lc, ld); bl.build()
    cg = Part('case_glass'); cg.recalc = False; cg.use('caseglass')
    for i in range(8):
        if i == 4: continue
        cg.face([cg._v(P2(i, BZ + .07)), cg._v(P2(i + 1, BZ + .07)), cg._v(P2(i + 1, TZ - .06)), cg._v(P2(i, TZ - .06))])
    cg.build()
    # Табличка
    pl = Part('plaque'); pc = c0 + Vector((0, -.42 - .062, .40)); pl.use('enamel', .62); pl.box(pc, (.66, .012, .27), None, .005)
    for sx in (-1, 1):
        for sz in (-1, 1): pl.bolt(pc + Vector((sx * .30, -.006, sz * .105)), -Y, .009, .007)
    pl.build()
    for lang, txt, zz, sz in (('ru', '96 ГБ.', .046, .098), ('ru', 'Не выключать', -.056, .072), ('en', '96 GB.', .046, .098), ('en', 'Do not switch off', -.056, .064)):
        cu = bpy.data.curves.new(txt, 'FONT'); cu.body = txt; cu.size = sz; cu.align_x = 'CENTER'; cu.align_y = 'CENTER'; cu.extrude = .0012; cu.space_character = 1.12; o = bpy.data.objects.new('text' + str(int(sz * 1000)), cu); bpy.context.scene.collection.objects.link(o)
        o.rotation_euler = (D(90), 0, 0); o.location = pc + Vector((0, -.0068, zz)); bpy.context.view_layer.update()
        me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); me.materials.clear(); me.materials.append(bpy.data.materials.get('engrave') or bpy.data.materials.new('engrave')); m2 = bpy.data.objects.new('t_%s_%d' % (lang, sz * 1000), me); bpy.context.scene.collection.objects.link(m2); m2.matrix_world = o.matrix_world.copy(); bpy.data.objects.remove(o)
        print('TEXT', txt, 'граней', len(me.polygons))
    # --- Видеокарта: стоит вертикально
    g = Part('gpu'); W2, H2, D2 = .52, 1.36, .20; gc = c0 + Vector((.04, .10, BZ + .16 + H2 / 2))
    B = lambda x, y, z: gc + Vector((x, y, z))
    g.use('gpudark', .45); g.box(B(0, .10, 0), (W2, .025, H2), None, .006); 
    for sx in (-1, 1): g.box(B(sx * (W2 / 2 - .012), 0, 0), (.024, D2, H2 - .02), None, .007, tone=.6)
    g.box(B(0, -.02, H2 / 2 - .012), (W2, D2 - .02, .024), None, .006); g.box(B(0, -.02, -H2 / 2 + .012), (W2, D2 - .02, .024), None, .006)
    P = [(W2 / 2 - .0, .60), (W2 / 2 + .055, .52), (W2 / 2 + .055, -.34), (W2 / 2 - .0, -.44)]; A = [g._v(B(x, -.085, z)) for x, z in P]; Bb = [g._v(B(x, .10, z)) for x, z in P]; g.face(A); g.face(Bb[::-1]); [g.face((A[i], Bb[i], Bb[(i + 1) % 4], A[(i + 1) % 4]), .7) for i in range(4)]
    g.use('gpufin', .5); nf = 92
    for k in range(nf): g.box(B(0, .0, -H2 / 2 + .035 + k * (H2 - .07) / (nf - 1)), (W2 - .05, .165, .0042), None, .0008, tone=rnd.uniform(.3, .7))
    g.use('copperpipe', .5)
    for x in (-.115, 0, .115):
        for zz0, zz1 in ((-H2 / 2 + .03, -.17), (.42, H2 / 2 - .03)): g.box(B(x, -.088, (zz0 + zz1) / 2), (.026, .022, zz1 - zz0), None, .006); 
        for zz in (-H2 / 2 + .10, -.30, .50): g.bolt(B(x, -.099, zz), -Y, .009, .006)
    for zz in (-H2 / 2 + .055, H2 / 2 - .055): g.box(B(0, -.092, zz), (W2 - .09, .02, .034), None, .005)
    g.use('gpudark', .4)      # кожух вентилятора
    fc = B(0, -.100, .125); g.lathe([(.232, .02), (.246, .02), (.252, .012), (.252, -.045), (.244, -.052), (.228, -.052), (.225, -.045), (.225, .02)], 56, fc, -Y, close=True, edges={1: 1, 3: 1, 4: 1, 5: .6})
    for k in range(4): a = D(45 + 90 * k); q = Vector((math.cos(a), 0, math.sin(a))); g.box(fc + q * .262 + Y * .02, (.05, .03, .05), (0, -a, 0), .006); g.bolt(fc + q * .268 - Y * -.004, -Y, .008, .008)
    g.use('gpufin', .3); g.lathe([(.222, .002), (0, .002)], 40, fc + Y * .03, -Y)
    g.use('goldpins', .5)     # боковая гребёнка контактов
    g.box(B(-W2 / 2 - .042, -.01, -.30), (.012, .05, .52), None, .002)
    g.use('pcb', .4); g.box(B(-W2 / 2 - .03, .03, -.02), (.055, .012, H2 - .16), None, .002)
    for k in range(26):
        zz = -.56 + k * .045
        if rnd.random() < .7: g.use(rnd.choice(('gpudark', 'iron', 'copperpipe')), rnd.random()); g.box(B(-W2 / 2 - .036, .012, zz), (.034, .024, rnd.uniform(.012, .034)), None, .002)
    g.use('steel', .5); g.box(B(-W2 / 2 - .075, .0, .43), (.012, .17, .46), None, .003)
    g.use('gpudark', .2)
    for k in range(4): g.box(B(-W2 / 2 - .09, -.01, .58 - k * .095), (.028, .10, .062), None, .004); 
    g.use('iron', .5)
    for k in range(4): g.box(B(-W2 / 2 - .106, -.01, .58 - k * .095), (.006, .075, .036), None, .002)
    g.box(B(-W2 / 2 - .075, -.02, .70), (.10, .035, .02), None, .004)
    g.use('steel', .4); g.tube([B(-.26, -.02, H2 / 2 + .0), B(-.20, -.02, H2 / 2 + .03), B(.16, -.02, H2 / 2 + .035), B(.21, -.02, H2 / 2 + .02), B(.22, -.02, H2 / 2 - .01)], .008, 8)
    g.use('casefloor', .5)    # ножки
    for x in (-.17, .15): g.box(B(x, .0, -H2 / 2 - .05), (.05, .16, .10), None, .006); g.lathe([(.0, 0), (.085, 0), (.085, .010), (.06, .022), (0, .022)], 20, B(x, -.03, -H2 / 2 - .138), edges={1: 1})
    g.build()
    cb = Part('gpu_cables'); 
    for k in range(12):
        cb.use('rubber', rnd.uniform(.1, .5)); x = -.20 + k * .034; e = Vector((x * 1.5 + rnd.uniform(-.05, .05), .32 + rnd.uniform(-.05, .05), BZ + .025)) + Vector((0, .1, 0)) * 0 + c0 * 0
        a = B(x, .03, -H2 / 2 + .01); cb.tube([a, a - Z * .05, a + Vector((rnd.uniform(-.03, .03), -.05, -.10)), c0 + Vector((x * 1.4, -.12 + rnd.uniform(-.06, .05), BZ + .03))], .0085, 6)
    cb.build()
    fn = Part('fan', fc + Y * -.008); fn.use('fanblade', .4); hub = .078; NBL = 9
    fn.lathe([(0, .052), (.05, .052), (hub - .008, .046), (hub, .036), (hub, -.004)], 32, fc + Y * -.0, -Y, edges={2: 1})
    for k in range(NBL):
        a0 = TAU * k / NBL; I = []
        for i in range(8):
            f = i / 7; r = hub - .004 + (.214 - hub + .004) * f; sw = .62 * f ** 1.15; ch = .52 + .24 * f - .10 * f * f; row = []
            for j in range(6):
                u = j / 5 - .5; a = a0 + sw + u * ch * (1.0 if f > 0 else 1); dep = .022 - u * .044 * (1 - .35 * f) + .010 * (1 - 4 * u * u); row.append(fn._v(fc + Vector((r * math.cos(a), -dep, r * math.sin(a)))))
            I.append(row)
        for i in range(7):
            for j in range(5): fn.face((I[i][j], I[i + 1][j], I[i + 1][j + 1], I[i][j + 1]), .6 if i == 6 or j in (0, 4) else 0, .4)
    fn.recalc = False; fn.build()
    # Кабели по полу и бухты каната
    ca = Part('floor_cables'); ca.use('rubber', .4)
    for sx, pts in ((-1, [(-.8, .1), (-1.25, -.25), (-1.9, .05), (-2.5, -.35), (-3.3, -.15)]), (-1, [(-.7, -.05), (-1.1, -.75), (-1.8, -.95), (-2.3, -1.5), (-2.75, -1.9)]), (1, [(.8, .1), (1.4, -.2), (2.0, .25), (2.6, -.1), (3.3, .1)]), (1, [(.7, -.1), (1.0, -.85), (1.7, -.75), (1.9, -1.45), (2.6, -2.0)]), (1, [(.8, 0), (1.2, -.45), (1.7, -.15), (2.4, -.6), (3.15, -.9)])):
        P = [Vector((x, y + .35, .022)) for x, y in pts]; e = Vector((P[-1].x, P[-1].y, 0)).normalized() * (R - .02); P.append(Vector((e.x, e.y, .022))); sm = []     # кабель уходит под плинтус
        for i in range(len(P) - 1):
            a, b, c1, d1 = P[max(0, i - 1)], P[i], P[i + 1], P[min(len(P) - 1, i + 2)]
            for k in range(8):
                u = k / 8; sm.append(.5 * ((2 * b) + (c1 - a) * u + (2 * a - 5 * b + 4 * c1 - d1) * u * u + (3 * b - a - 3 * c1 + d1) * u ** 3))
        ca.tube(sm + [P[-1]], .021, 8)
    ca.build()
    rp = Part('coils'); coil(rp, (-2.62, .95, 0), .17, 5, 5, .024); coil(rp, (2.62, 1.0, 0), .17, 5, 4, .024); rp.build()
    bake(rays=22, dist=.8); export('assets/models/card_room.glb')

def shop():
    WX, WY, H = 5.6, 5.4, 3.0; x1, y1 = WX / 2, WY / 2; RW = .74
    PORT = [('y', 1.35, 1.80), ('x', -.45, 1.74)]
    w = Part('room'); w.recalc = False; w.use('roomstone', .45)
    walls = [((-x1, y1), (1, 0), (0, -1), WX), ((x1, y1), (0, -1), (-1, 0), WY), ((x1, -y1), (-1, 0), (0, 1), WX), ((-x1, -y1), (0, 1), (1, 0), WY)]
    for wi, (o, d, n, L) in enumerate(walls):
        def hole(u, z, pad=0, wi=wi):
            px, py = o[0] + d[0] * u, o[1] + d[1] * u
            if wi == 0: return math.hypot(px - PORT[0][1], z - PORT[0][2]) < RW + .03
            if wi == 1: return math.hypot(py - PORT[1][1], z - PORT[1][2]) < RW + .03
            if wi == 2: return abs(px) < .5 and z < 2.1
            return False
        def fit(u, z, dd, wi=wi):
            # Край кладки у круглого окна не заходит под оправу: углы камней сдвигаются наружу по кругу.
            if wi < 2:
                cu = (PORT[wi][1] - o[1 - (wi == 0)]) * d[1 - (wi == 0)]; du, dz = u - cu, z - PORT[wi][2]; r = math.hypot(du, dz); R = RW + .05
                if 1e-4 < r < R: u, z = cu + du * R / r, PORT[wi][2] + dz * R / r
            return (o[0] + d[0] * u + n[0] * dd, o[1] + d[1] * u + n[1] * dd, z)
        masonry(w, fit, L, 0, H, hole, hs=(.22, .28, .34, .40), ws=(.34, .5, .66, .85), amp=.030, gap=.004)
        w.use('mortar', .3); w.grid(lambda u, v: fit(u * L, v * H, -.022), 56, 30, skip=lambda i, j: hole((i + .5) / 56 * L, (j + .5) / 30 * H)); w.use('roomstone', .45)
    w.build()
    t = Part('trim'); t.use('roomstone', .4)
    for sx in (-1, 1):
        for sy in (-1, 1): t.box((sx * (x1 + .03), sy * (y1 + .03), H / 2), (.16, .16, H + .3), None, .02)
    t.use('caseback', .2); t.box((0, 0, H + .14), (WX + .6, WY + .6, .06), None, .004)
    for ax, c, zc in PORT:
        ctr = Vector((c, y1, zc)) if ax == 'y' else Vector((x1, c, zc)); q = Y if ax == 'y' else X
        t.use('limewash', .6); t.lathe([(RW + .26, -.030), (RW + .24, -.055), (RW + .02, -.030), (RW - .02, .16), (RW - .02, .34)], 48, ctr, q, edges={0: .6, 1: .4})
        t.use('bronze', .4); t.lathe([(RW + .00, .13), (RW + .00, .09), (RW - .11, .07), (RW - .13, .09), (RW - .13, .16)], 48, ctr, q, edges={0: .7, 1: .6, 2: 1})
        for k in range(8): a = TAU * (k + .5) / 8; e = (X if ax == 'y' else Y) * math.cos(a) + Z * math.sin(a); t.bolt(ctr + e * (RW - .055) + q * .078, -q, .022, .026)
    t.use('planks', .4)
    for k in range(6): t.box((-x1 + .5 + k * .92, 0, H - .07), (.16, WY, .20), None, .015, tone=rnd.uniform(.3, .6))
    for k in range(26): t.box((0, -y1 + .105 + k * .208, H + .06), (WX, .20, .03), None, .004, tone=rnd.uniform(.2, .7))
    for sx in (-1, 1): t.box((sx * (x1 - .03), 0, H - .02), (.12, WY + .2, .26), None, .015, tone=.4); t.box((0, sx * (y1 - .03), H - .02), (WX + .2, .12, .26), None, .015, tone=.45)   # обвязка закрывает стык стены и потолка
    # полки на дальней стене, как на эталоне
    for zz in (1.40, 1.98):
        t.box((-1.32, y1 - .18, zz), (2.85, .34, .05), None, .010, tone=rnd.uniform(.3, .5))
        for xx in (-2.55, -1.3, -.1): t.use('iron', .4); t.box((xx, y1 - .16, zz - .045), (.03, .30, .03), None, .004); t.box((xx, y1 - .025, zz - .15), (.03, .03, .24), None, .004); t.use('planks', .4)
    # верстак
    B0 = Vector((-.25, 1.10, 0)); t.use('bench', .5)
    for k in range(4): t.box(B0 + Vector((0, -.36 + k * .24, .86)), (2.5, .232, .09), None, .012, tone=rnd.uniform(.35, .65))
    for sx in (-1, 1):
        for sy in (-1, 1): t.box(B0 + Vector((sx * 1.08, sy * .36, .41)), (.13, .13, .82), None, .012)
        t.box(B0 + Vector((sx * 1.08, 0, .22)), (.09, .62, .10), None, .01)
    t.box(B0 + Vector((0, .36, .74)), (2.06, .05, .14), None, .008); t.box(B0 + Vector((0, 0, .27)), (2.1, .6, .035), None, .006)
    t.build()
    gl = Part('window_glass'); gl.recalc = False; gl.use('foggyglass')
    for ax, c, zc in PORT:
        ctr = Vector((c, y1 + .15, zc)) if ax == 'y' else Vector((x1 + .15, c, zc)); e = X if ax == 'y' else -Y
        gl.face([gl._v(ctr + e * RW * math.cos(TAU * i / 40) + Z * RW * math.sin(TAU * i / 40)) for i in range(40)])
    gl.build()
    f = Part('floor'); f.use('roomflag', .45); flags(f, lambda x, y: True, -x1 - .05, x1, -y1 - .05, y1); f.use('mortar', .2); f.face([f._v(p) for p in ((-x1, -y1, -.03), (x1, -y1, -.03), (x1, y1, -.03), (-x1, y1, -.03))]); f.build()
    # лампа над верстаком
    lm = Part('lamp'); lc = Vector((.12, 1.30, 1.86)); lm.use('bronze', .6); lm.lathe([(.03, .26), (.05, .22), (.06, .16), (.12, .11), (.26, .04), (.30, .0), (.302, -.012), (.292, -.006), (.25, .03), (.11, .10), (.045, .14)], 40, lc, edges={5: 1, 6: 1})
    lm.use('iron', .4); lm.cyl(lc + Z * .25, Vector((lc.x, lc.y, H + .05)), .010, seg=8); lm.cyl(lc + Z * .085, lc + Z * .17, .024, seg=14); lm.lathe([(0, 0), (.055, 0), (.050, -.018), (.022, -.034), (0, -.034)], 20, Vector((lc.x, lc.y, H + .047)), edges={1: 1, 2: .6}); lm.build()
    lb = Part('lamp_bulb'); lb.use('lampbulb'); lb.lathe([(0, -.012), (.03, .0), (.042, .03), (.03, .07), (0, .10)], 14, lc); lb.build()
    # детали на верстаке и постель
    it = Part('things'); it.xf = Matrix.Translation((-.10, -.45, 0)); it.use('brass', .5); top = .905
    for (x, y, r, a) in ((.05, 1.35, .10, 0), (.24, 1.45, .085, .3), (.42, 1.33, .11, 0), (.36, 1.62, .06, .2)):
        for k in range(18): b = TAU * k / 18; it.box(Vector((x, 1.55 + (y - 1.55), top + .012)) + polar(r, b), (.014, .013, .02), (0, 0, b), .002)
        it.lathe([(r * .55, 0), (r * .97, 0), (r * .97, .022), (r * .55, .022)], 28, (x, y, top), close=True, edges={1: 1, 2: .4}); it.lathe([(0, 0), (.02, 0), (.02, .03), (0, .03)], 14, (x, y, top), edges={1: 1})
        for k in range(4): b = TAU * k / 4 + a; it.box(Vector((x, y, top + .011)) + polar(r * .32, b), (r * .6, .012, .012), (0, 0, b), .002)
    it.use('iron', .6)
    for k, (x, y, L) in enumerate(((.62, 1.42, .26), (.74, 1.50, .22), (.86, 1.40, .28), (.95, 1.58, .2))): it.cyl((x, y - L / 2, top + .014), (x + .05, y + L / 2, top + .014), .011, seg=10); it.box((x + .055, y + L / 2 + .02, top + .012), (.045, .06, .02), (0, 0, -.2), .004)
    it.xf = Matrix.Identity(4); bx, by = x1 - .60, -1.62
    # старые бутылки на нижней полке
    for k, (x, r, h) in enumerate(((-.98, .036, .25), (-.88, .030, .19), (-.77, .040, .27), (-.66, .034, .22), (-.55, .028, .17), (-.45, .038, .24), (-.33, .032, .20))):
        it.use('bottle', .5); it.lathe([(0, .004), (r * .9, 0), (r, .012), (r, h * .56), (r * .86, h * .66), (r * .36, h * .78), (r * .33, h * .94), (r * .42, h * .95), (r * .42, h), (0, h)], 18, (x, y1 - .17 + rnd.uniform(-.03, .04), 1.427))
        if k % 3 == 0: it.use('planks', .4); it.cyl((x, y1 - .17, 1.42 + h), (x, y1 - .17, 1.44 + h), r * .3, seg=8)
    def puff(c, a, b, h, e1, e2, rot=0.0, wr=.0, seed=0):
        sp = lambda t, e: math.copysign(abs(t) ** e, t)
        def fn(u, v):
            th, ph = u * TAU, (v - .5) * math.pi; x = a * sp(math.cos(ph), e1) * sp(math.cos(th), e2); y = b * sp(math.cos(ph), e1) * sp(math.sin(th), e2); z = h * sp(math.sin(ph), .9)
            n = mn.noise(Vector((x * 7, y * 7, z * 9 + seed))) * wr; k = 1 - .22 * (abs(x / a) ** 6 + abs(y / b) ** 6) * .5; return Vector(c) + Vector((x * math.cos(rot) - y * math.sin(rot), x * math.sin(rot) + y * math.cos(rot), z * k + n))
        it.grid(fn, 48, 20)
    it.use('mattress', .5); puff((bx, by, .52), .45, .95, .10, .35, .22, wr=.006)
    def cushion(c, a, b, h, rot, seed):
        """Подушка: углы вытянуты, к краям тоньше, посередине примята. Сомкнута по кругу, шва нет."""
        def fn(u, v):
            t = 2 * v - 1; w = (u * 2) % 2; top = w < 1; s = 2 * w - 1 if top else 3 - 2 * w; s, t = math.sin(s * math.pi / 2), math.sin(t * math.pi / 2)
            full = max(0, (1 - s * s) * (1 - t * t)) ** .42; x, y = a * s * (1 - .10 * (1 - t * t)), b * t * (1 - .13 * (1 - s * s))
            fold = mn.noise(Vector((s * 2.3, t * 1.9, seed))) * .016 + mn.noise(Vector((s * 6 + t * 3, t * 5, seed + 3))) * .006
            z = full * (h * (1 - .30 * math.exp(-((s + .1) ** 2 * 2.6 + t * t * 3.4))) + fold) if top else -full * h * .42
            return Vector(c) + Vector((x * math.cos(rot) - y * math.sin(rot), x * math.sin(rot) + y * math.cos(rot), z + .012 * abs(s * t) ** 3))
        f0 = len(it.f); vs = it.grid(fn, 72, 26); first = {}; to = {i: first.setdefault(tuple(round(k, 5) for k in it.v[i]), i) for i in vs}   # верх и низ сшиты по торцам
        for i in range(f0, len(it.f)): q = tuple(dict.fromkeys(to[k] for k in it.f[i])); it.f[i] = q
        assert all(len(q) > 2 for q in it.f[f0:])
    it.use('pillow', .6); cushion((bx, by + .66, .645), .385, .265, .125, .05, 4)
    # кружка и журнал на табурете
    sx0, sy0, sz0 = 1.62, -.62, .52
    it.use('enamel', .6); it.lathe([(0, 0), (.040, 0), (.043, .006), (.043, .088), (.046, .092), (.040, .092), (.038, .010), (0, .008)], 28, (sx0 + .06, sy0 - .10, sz0), edges={1: .5}); it.tube([(sx0 + .10, sy0 - .10, sz0 + .074), (sx0 + .128, sy0 - .10, sz0 + .07), (sx0 + .134, sy0 - .10, sz0 + .045), (sx0 + .120, sy0 - .10, sz0 + .022), (sx0 + .10, sy0 - .10, sz0 + .018)], .006, 8)
    it.use('rubber', .3); it.tube([(sx0 + .06 + .045 * math.cos(a), sy0 - .10 + .045 * math.sin(a), sz0 + .092) for a in [TAU * i / 24 for i in range(24)]], .0032, 6, closed=True)
    it.use('leather', .5); it.box((sx0 - .02, sy0 - .19, sz0 + .017), (.21, .145, .034), (0, 0, .35), .005); it.use('dialface', .4); it.box((sx0 - .017, sy0 - .19, sz0 + .017), (.206, .139, .024), (0, 0, .35), .002)
    it.use('blanket', .4)
    def bl(u, v):
        x = (u - .5) * 1.10; s = abs(u - .5) * 2; drop = max(0, s - .80) / .20; n = mn.noise(Vector((u * 5, v * 7, 2))) * .022
        return (bx + max(-.475, min(.475, x)) * (1 + .05 * drop), by - .97 + v * 1.30, .664 + n + .010 * math.sin(v * 21 + u * 4) - drop * (.34 + .05 * math.sin(v * 9)))
    it.grid(bl, 30, 30, flip=False); it.build()
    rp = Part('coil'); coil(rp, (-2.02, 2.28, 0), .15, 5, 4, .024); rp.build()
    bake(rays=20, dist=1.0); export('assets/models/workshop.glb')

def lever():
    b = Part('lever_base'); b.use('blackpaint', .5); b.box((0, .02, 0), (.30, .04, .62), None, .012)
    for sx in (-1, 1):
        for sz in (-1, 1): b.bolt((sx * .115, 0, sz * .27), -Y, .016, .018)
    # сектор с тремя зарубками
    b.use('iron', .5)
    for sx in (-1, 1):
        def arc(u, v, sx=sx): a = D(-52) + D(104) * u; r = .16 + .16 * v; return (sx * .045, -.02 - r * math.cos(a), r * math.sin(a))
        for off in (-.007, .007): b.grid(lambda u, v: Vector(arc(u, v)) + X * off, 20, 2)
        for v in (0, 1): b.grid(lambda u, w: Vector(arc(u, v)) + X * (-.007 + .014 * w), 20, 1, edge=1)
        b.cyl((sx * .045, 0, 0), (sx * .045, -.30, 0), .012, seg=8)
    b.use('brass', .6)
    for a in (-42, 0, 42): c = Vector((.054, -.02 - .325 * math.cos(D(a)), .325 * math.sin(D(a)))); b.box(c, (.015, .035, .03), (D(-a), 0, 0), .004); b.box(c - X * .108, (.015, .035, .03), (D(-a), 0, 0), .004)
    b.cyl((-.075, -.02, 0), (.075, -.02, 0), .030, seg=18)
    b.use('blackpaint', .4); b.tube([(-.1, .01, -.28), (-.1, -.03, -.36), (-.1, .0, -.52), (-.1, .03, -.9)], .018, 8); b.build()
    r = Part('lever_arm', (0, -.02, 0)); r.use('iron', .55); O = Vector((0, -.02, 0))
    r.lathe([(0, -.032), (.045, -.032), (.05, -.026), (.05, .026), (.045, .032), (0, .032)], 20, O, X, edges={1: 1, 3: 1}); r.box(O + Vector((0, -.23, 0)), (.028, .42, .045), None, .010); r.box(O + Vector((0, -.325, .0)), (.05, .05, .062), None, .008)
    r.use('planks', .35); r.lathe([(.013, .42), (.022, .43), (.026, .50), (.022, .58), (.024, .60), (.018, .62), (0, .625)], 18, O, -Y, edges={0: .7, 4: .6}); r.use('brass', .6); r.lathe([(.013, .405), (.026, .408), (.026, .425), (.013, .43)], 18, O, -Y, edges={0: 1, 1: .5, 2: 1}); r.build()
    bake(rays=24, dist=.25); export('assets/models/lever.glb')

def raft():
    r = Part('raft'); r.use('planks', .4)
    for k in range(6): r.box((-.56 + k * .225, rnd.uniform(-.08, .08), rnd.uniform(-.012, .012)), (.20, rnd.uniform(1.0, 1.55), .05), (0, 0, rnd.uniform(-.05, .05)), .008, tone=rnd.random())
    for y in (-.42, .40): r.box((0, y, -.055), (1.45, .13, .06), (0, 0, rnd.uniform(-.04, .04)), .01)
    r.use('rope', .5); r.tube([(-.62, -.42, .03), (-.3, -.40, .05), (.1, -.43, .035), (.5, -.40, .05), (.66, -.42, .0), (.6, -.42, -.10), (-.6, -.42, -.10), (-.66, -.42, 0)], .016, 7, closed=True); r.build()
    bake(rays=20, dist=.4); export('assets/models/raft.glb')
globals()[what]()
