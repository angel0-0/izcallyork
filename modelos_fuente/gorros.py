# Gorros, máscaras y accesorios estilo Borderlands. Se arma con: ../tools/blender/blender.exe -b --factory-startup -P modelos_fuente/gorros.py
# Origen: centro de la cabeza; x derecha, y arriba, -z al frente. Un color con '!' queda fijo; sin '!' se multiplica por el color que elige cada quien (así que van en grises)
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from armas import *
sin, cos = math.sin, math.cos; ARR = (-PI / 2, 0, 0); N = '!#231f26'; CROMO = '!#aeb7be'; OROS = '!#f3b524'; OROO = '!#b87a14'
class Gorro(Arma):
    # torno parado: perfil [(alto, radio)], e = (ancho, fondo, alto)
    def giro(s, col, per, p=(0, 0, 0), n=16, b=.004, e=(1, 1, 1), r=(0, 0, 0), tinta=False):
        m = Matrix.Translation(p) @ Euler(r, 'YXZ').to_matrix().to_4x4() @ Euler(ARR, 'YXZ').to_matrix().to_4x4() @ Matrix.Diagonal((*e, 1))
        bm = bmesh.new(); A = [[bm.verts.new((sin(i * 2 * PI / n) * q, cos(i * 2 * PI / n) * q, z)) for i in range(n)] for z, q in per]
        for a, c in zip(A, A[1:]):
            for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], c[(i + 1) % n], c[i]))
        bm.faces.new(A[0]); bm.faces.new(A[-1]); return s.pon(malla(bm, b, tem=.0005), col, m, tinta)
    # superficie f(u, v) con grueso g; u se cierra si cu
    def tela(s, col, f, nu, nv, g=.01, cu=True, b=0, tinta=False, polo=False):
        bm = bmesh.new(); e = 1e-3; F = lambda u, v: Vector(f(u, v)); A = [[], []]; mu = nu if cu else nu + 1
        for j in range(nv + 1):
            fa, fb = [], []
            for i in range(mu):
                u, v = i / nu, j / nv; p = F(u, v); w = (F(u + e, v) - F(u - e, v)).cross(F(u, min(1, v + e)) - F(u, max(0, v - e))); w = w.normalized() if w.length > 1e-12 else Vector((0, 1, 0)); fa.append(bm.verts.new(p)); fb.append(bm.verts.new(p - w * g))
            A[0].append(fa); A[1].append(fb)
        c = lambda i: (i + 1) % mu; R = range(nu)
        for k in (0, 1):
            for j in range(nv):
                for i in R: q = (A[k][j][i], A[k][j][c(i)], A[k][j + 1][c(i)], A[k][j + 1][i]); bm.faces.new(q if k else q[::-1])
        for j in (0, nv):
            for i in R: bm.faces.new((A[0][j][i], A[0][j][c(i)], A[1][j][c(i)], A[1][j][i]))
        if not cu:
            for i in (0, nu):
                for j in range(nv): bm.faces.new((A[0][j][i], A[0][j + 1][i], A[1][j + 1][i], A[1][j][i]))
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); return s.pon(malla(bm, b, tem=0), col, Matrix(), tinta)
    def linea(s, P, q=.0022, col=N): return s.tubo(col, P, q, 4)
    # puntadas a lo largo de una curva
    def hilo(s, f, n, col='!#f4ead2', l=.009, q=.0018):
        for i in range(n):
            t = i / n; a, b = Vector(f(t)), Vector(f(t + .45 / n)); s.tubo(col, [a, b], q, 4)
        return s
    def cuerno(s, col, P, r0, r1, n=10, anillos=0, ca=N, k=9):
        Q = curva(P, k); R = [r0 + (r1 - r0) * (i / (len(Q) - 1)) ** .85 for i in range(len(Q))]; s.tubo(col, Q, R, n)
        for i in range(anillos): j = 1 + int(i * (len(Q) - 3) / max(1, anillos)); d = (Vector(Q[j + 1]) - Vector(Q[j])) * .16; s.tubo(ca, [Vector(Q[j]) - d * .5, Vector(Q[j]) + d], R[j] * 1.045, n)
        return s
def curva(P, k=8): # Catmull-Rom
    P = [Vector(p) for p in P]; Q = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]; R = []
    for i in range(1, len(Q) - 2):
        for j in range(k): t = j / k; a, b, c, d = Q[i - 1:i + 3]; R.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return R + [P[-1]]
RX, RZ, CZ = .163, .17, .014
def casco(y0=.045, alto=.165, rx=RX, rz=RZ, cz=CZ, m=.92, fn=None, ex=2.2):
    def f(u, v):
        a = u * 2 * PI; p = v * PI / 2; h = abs(sin(p)) ** (2 / ex) if p > 0 else 0; r = abs(cos(p)) ** (2 / ex); k = fn(a, v) if fn else 1
        return (sin(a) * rx * r * k, y0 + alto * h * (k if v < .4 else 1), cz - cos(a) * rz * r * k)
    return f
def rosca(f, v, n=24, q=1.0): return [f(i / n, v) for i in range(n + 1)]
# ---------- cabeza ----------
def gorra():
    a = Gorro(); f = casco(.052, .165, fn=lambda A, v: 1 + .012 * abs(cos(A * 3)) * v); a.tela('#ffffff', f, 24, 8, .012)
    for i in range(6): u = (i + .5) / 6; a.linea([Vector(f(u, v / 9)) * 1.004 for v in range(0, 10)], .0026, '#4a4a4a')
    a.giro('#d8d8d8', [(0, .02), (.007, .019), (.012, .01)], (0, .214, CZ), 10, .002)
    def vis(u, v): t = (u - .5) * 2.35; w = RX + .006; e = .135 * max(0, cos(t * .62)) ** .55 * v; return (sin(t) * w * (1 + .10 * v), .056 - .052 * v * v * .4 - .03 * (abs(t) / 1.17) ** 2 * (.35 + .65 * v) + .012, CZ - cos(t) * (RZ + .002) - e)
    a.tela('#c9c9c9', vis, 16, 5, .009, False)
    for w in (.45, .68, .9): a.hilo(lambda t, w=w: Vector(vis(.05 + t * .9, w)) + Vector((0, .0018, 0)), 20, '#6a6a6a', q=.0016)
    def banda(u, v): p = Vector(f(u, .02 + v * .13)); return (p.x * 1.012, p.y - .004, CZ + (p.z - CZ) * 1.012)
    a.tela('#a9a9a9', banda, 24, 2, .006)
    def par(u, v): t = (u - .5) * .92; p = Vector(f((t / (2 * PI)) % 1, .24 + v * .42)); return (p.x * 1.03, p.y, CZ + (p.z - CZ) * 1.03 - .002)
    a.tela('!#f4ead2', par, 8, 4, .012, False, .002)
    q = lambda x, y: (lambda p: Vector((p.x * 1.05, .1 + (p.y - .1) * 1.05, CZ + (p.z - CZ) * 1.05)))(Vector(par(.5 + x, y)))   # nopal bordado
    a.tubo('!#3f8a35', [q(0, .12), q(0, .5), q(0, .85)], [.012, .017, .01], 6); [a.tubo('!#3f8a35', [q(l * .04, .4), q(l * .19, .46), q(l * .21, .78)], [.007, .0095, .008], 6) for l in (-1, 1)]; a.bola('!#e2442f', q(0, .93), .009); return a
def tejido():
    a = Gorro(); f = casco(.07, .185, .172, .18, .018, fn=lambda A, v: 1 + .022 * abs(cos(A * 15)) * (1 - v * .6), ex=2.15); a.tela('#e4e4e4', f, 60, 9, .012)
    def dob(u, v): A = u * 2 * PI; k = 1.04 + .03 * abs(cos(A * 15)) + .05 * sin(v * PI); return (sin(A) * .17 * k, .028 + v * .075, .018 - cos(A) * .178 * k)
    a.tela('#ffffff', dob, 60, 4, .016)
    for h, c in ((.36, '!#f4ead2'), (.46, '!#e2442f'), (.56, '!#f4ead2')):
        a.tubo(c, [Vector((p[0] * 1.07, p[1] + .006, .018 + (p[2] - .018) * 1.07)) for p in rosca(f, h, 30)], .0075, 6)
    random.seed(3)
    for i in range(46):
        z = 1 - 2 * (i + .5) / 46; t = i * 2.39996; r = math.sqrt(1 - z * z); d = Vector((r * cos(t), z, r * sin(t))); c = Vector((0, .285, .024)); a.tubo('!#f4ead2' if i % 3 else '!#d9c9a4', [c + d * .012, c + d * .052], [.017, .010], 5)
    a.caja('!#8a5a34', (.1, .066, -.137), (.05, .03, .008), .003, (0, -.68, 0)); a.linea([(.085, .066, -.152), (.114, .066, -.131)], .0025, '!#f4ead2'); return a
def ala(r0, r1, y, f, cz=CZ, e0=(1, 1.04), e1=(1, 1.06)):
    def g(u, v): A = u * 2 * PI; r = r0 + (r1 - r0) * v; return (sin(A) * r * (e0[0] + (e1[0] - e0[0]) * v), y + f(A, v), cz - cos(A) * r * (e0[1] + (e1[1] - e0[1]) * v))
    return g
def sombrero():
    a = Gorro(); W = ala(.15, .34, .055, lambda A, v: .125 * v ** 2 * abs(sin(A)) ** 2.4 - .035 * v ** 2 * abs(cos(A)) ** 3, e1=(.92, 1.14)); a.tela('#ffffff', W, 36, 6, .012)
    a.hilo(lambda t: Vector(W(t, .92)) + Vector((0, .002, 0)), 54, '#5a5a5a', q=.002); a.tubo('#8a8a8a', rosca(W, .995, 36), .008, 6)
    def copa(u, v):
        A = u * 2 * PI; k = 1 - .16 * v ** 1.5 - .1 * v * max(0, cos(A)) ** 2; h = .06 + v * .2
        if v > .8: q = (v - .8) / .2; k *= 1 - q ** 1.8 * .985; h = .22 + .022 * sin(min(1, q * 1.6) * PI / 2) - .05 * q * (.6 + .4 * cos(A))
        pz = .03 * math.exp(-((abs(A if A < PI else 2 * PI - A) - .75) / .3) ** 2) * v; x = sin(A) * (.163 - pz) * k; return (x, h + .016 * cos(A * 2) * v * (1 if v < .8 else 0) * -1, CZ - cos(A) * (.176 - pz * .4) * k)
    a.tela('#f2f2f2', copa, 36, 14, .008)
    a.tela('!#4a2a18', lambda u, v: (lambda p: (p[0] * 1.035, p[1], CZ + (p[2] - CZ) * 1.035))(copa(u, .02 + v * .17)), 30, 2, .01)
    a.caja(CROMO, (.166, .083, .02), (.012, .048, .06), .006); a.caja(N, (.174, .083, .02), (.003, .028, .036), 0, tinta=True); a.bola('!#2b86c5', (.175, .083, .02), .011, (.5, 1, 1))
    for i, (c, l) in enumerate((('!#e2442f', .13), ('!#f4ead2', .16), ('!#2f6b8a', .115))): pluma(a, c, (-.165, .075, .03 + i * .018), (-.32 + i * .06, 0, .22 + i * .05), l, .018)
    return a
def pluma(a, col, p, r, l, w, punta=None):
    M = Matrix.Translation(p) @ Euler(r, 'YXZ').to_matrix().to_4x4()
    S = [(0, .15), (.12, .7), (.35, 1), (.62, 1), (.82, .78), (.95, .4), (1, .05)]; P = [(h * l, k * w) for h, k in S] + [(h * l, -k * w) for h, k in S[::-1]]
    bm = bmesh.new(); V = [[bm.verts.new((x, y, (h * .004 - (y / l) ** 2 * l * .16))) for y, x in P] for h in (-1, 1)]; n = len(P)
    for i in range(n): bm.faces.new((V[0][i], V[0][(i + 1) % n], V[1][(i + 1) % n], V[1][i]))
    for i in range(n // 2 - 1):
        for k in (0, 1): q = (V[k][i], V[k][i + 1], V[k][n - 2 - i], V[k][n - 1 - i]); bm.faces.new(q)
    a.pon(malla(bm, .0025, tem=0), col, M.copy()); z = lambda y: -(y / l) ** 2 * l * .16
    a.tubo('!#f4ead2', [M @ Vector((0, y * l, z(y * l) - .004)) for y in (-.08, .3, .6, .93)], [.0045, .0035, .0028, .001], 5)
    for y in (.42, .66): [a.linea([M @ Vector((s * .15 * w, y * l, z(y * l) - .0055)), M @ Vector((s * .85 * w, (y + .1) * l, z((y + .1) * l) - .0055))], .0014) for s in (-1, 1)]
    if punta: a.bola(punta, M @ Vector((0, l * .8, z(l * .8) - .003)), w * .62, (1, 1.15, .35)); a.bola(N, M @ Vector((0, l * .8, z(l * .8) - .006)), w * .28, (1, 1.15, .4))
def corona():
    a = Gorro(); R = lambda A, y, k=1: (sin(A) * (.158 + .02 * (y - .08) / .07) * k, y, CZ - cos(A) * (.164 + .02 * (y - .08) / .07) * k)
    def aro(u, v): return R(u * 2 * PI, .06 + v * .058)
    a.tela(OROS, aro, 32, 2, .014, b=.002)
    for y in (.058, .12): a.tubo(OROO, [R(i / 32 * 2 * PI, y, 1.0) for i in range(33)], .0085, 6)
    def terc(u, v): A = u * 2 * PI; r = 1 - v ** 2.4; return (sin(A) * .148 * max(.02, r), .085 + .105 * sin(v * PI / 2), CZ - cos(A) * .154 * max(.02, r))
    a.tela('!#8c1f3a', terc, 24, 6, .008)
    for i in range(8):
        A = i * PI / 4; g = i % 2 == 0; h = .105 if g else .07; w = .034 if g else .024; M = Matrix.Translation(R(A, .118)) @ Euler((0, -A, 0)).to_matrix().to_4x4() @ Euler((.12, 0, 0)).to_matrix().to_4x4()
        P = [(-w, 0), (-w * .55, h * .35), (-w * .95, h * .5), (-w * .35, h * .62), (0, h), (w * .35, h * .62), (w * .95, h * .5), (w * .55, h * .35), (w, 0)]; bm = bmesh.new(); V = [[bm.verts.new((x, y, z)) for x, y in P] for z in (-.006, .006)]; n = len(P)
        for j in range(n): bm.faces.new((V[0][j], V[0][(j + 1) % n], V[1][(j + 1) % n], V[1][j]))
        bm.faces.new(V[0]); bm.faces.new(V[1]); a.pon(malla(bm, .0025, tem=.0006), OROS, M.copy()); a.bola('!#fff2c0' if g else OROO, M @ Vector((0, h + .008, 0)), .0125 if g else .009, n=8)
        c = ('!#e2442f', '!#2b86c5', '!#3fae5a', '!#2b86c5')[i // 2 % 4] if g else '!#fff2c0'; q = Vector(R(A, .089, 1.055)); a.caja(c, q, (.034, .034, .02) if g else (.012, .012, .012), .005, (0, -A, PI / 4))
    return a
def orejas():
    a = Gorro(); a.tubo(N, [(sin(t) * .166, cos(t) * .166 + .02, .0) for t in [(-1.6 + i * .2) for i in range(17)]], .0105, 6)
    for l in (-1, 1):
        M = Matrix.Translation((l * .092, .15, 0)) @ Euler((0, 0, -l * .42)).to_matrix().to_4x4()
        for col, w, h, z, g in (('#ffffff', .062, .125, .006, .034), ('!#f0a0a8', .038, .082, -.013, .014)):
            bm = bmesh.new(); P = [(-w, 0), (-w * .86, h * .34), (-w * .5, h * .7), (0, h), (w * .5, h * .7), (w * .86, h * .34), (w, 0)]; V = [[bm.verts.new((x * (k if z > 0 else 1), y, z + s * g / 2 + (y / h) * .012)) for x, y in P] for s, k in ((-1, 1), (1, .72))]; n = len(P)
            for j in range(n): bm.faces.new((V[0][j], V[0][(j + 1) % n], V[1][(j + 1) % n], V[1][j]))
            bm.faces.new(V[0]); bm.faces.new(V[1]); a.pon(malla(bm, .004, tem=.001), col, M.copy())
        for i, x in enumerate((-.03, -.012, .008, .026)): a.tubo('!#f4ead2', [M @ Vector((x, .002, -.018)), M @ Vector((x * .7, .04, -.032)), M @ Vector((x * .4, .066 + .008 * (i % 2), -.024))], [.0075, .006, .001], 5)
    a.bola('!#f7c531', (.0, .186, -.004), .0135); a.tubo('!#e2442f', [(-.035, .2, -.004), (0, .186, -.004), (.035, .2, -.004)], [.014, .006, .014], 6); return a
def audif():
    a = Gorro(); A = lambda t, r=.176: (sin(t) * r, cos(t) * r + .012, .0); T = [-1.35 + i * .18 for i in range(16)]
    a.tubo(N, [A(t) for t in T], .0125, 8); a.tubo('!#e2442f', [A(t, .19) for t in T[3:13]], [.012] + [.019] * 8 + [.012], 8)
    for l in (-1, 1):
        a.caja(CROMO, (l * .178, .035, 0), (.016, .07, .024), .004); r = (0, -l * PI / 2, 0); c = (l * .15, -.005, .004)
        a.torno('!#3a3542', [(0, .052), (-.012, .06), (-.028, .06), (-.034, .05)], c, 16, .004, r, (1, 1.18, 1)); a.torno('!#e2442f', [(-.03, .056), (-.05, .056), (-.062, .044)], c, 16, .004, r, (1, 1.18, 1)); a.torno(CROMO, [(-.058, .036), (-.066, .034)], c, 14, .002, r, (1, 1.18, 1)); a.torno('!!#5fe0ff', [(-.064, .022), (-.07, .018)], c, 12, .002, r, (1, 1.18, 1)); [a.torno(N, [(-.036, .0575), (-.040, .0575)], c, 16, 0, r, (1, 1.18, 1), tinta=True)]
    a.tubo(N, curva([(-.19, -.03, -.02), (-.18, -.075, -.08), (-.12, -.1, -.15), (-.07, -.095, -.175)], 4), .0055, 6); a.bola('!#3a3542', (-.06, -.094, -.178), .0165, (1.3, .9, .9)); a.bola('!!#ff5a3c', (-.195, -.045, -.018), .007); return a
def vikingo():
    a = Gorro(); f = casco(.045, .18, .17, .178, ex=1.9); a.tela(CROMO, f, 26, 8, .012)
    B = lambda u, v, k: (lambda p: (p[0] * k, p[1], CZ + (p[2] - CZ) * k))(f(u, v)); a.tela(OROO, lambda u, v: B(u, .0 + v * .2, 1.045), 26, 2, .014, b=.002)
    for d in (0, .25, .5, .75):
        def tira(u, v, d=d): p = Vector(f((d + (u - .5) * .075) % 1, .14 + v * .84)); s = Vector((p.x, p.y - .06, p.z - CZ)).normalized(); return p + s * .008
        a.tela(OROO, tira, 2, 7, .012, False); [a.bola('!#ffe08a', Vector(tira(.5, w)) * 1.01, .0085, n=6) for w in (.15, .5, .85)]
    for i in range(12): a.bola('!#ffe08a', B((i + .5) / 12, .1, 1.06), .009, n=6)
    a.caja(OROO, (0, .012, -.176), (.03, .12, .016), .006, (.05, 0, 0)); a.bola('!#ffe08a', (0, .05, -.189), .008, n=6); a.giro(OROS, [(0, .03), (.012, .03), (.024, .014), (.05, .003)], (0, .218, CZ), 10, .003)
    for l in (-1, 1): a.torno(OROO, [(0, .047), (-.02, .047), (-.028, .04)], (l * .15, .1, CZ), 12, .004, (0, -l * PI / 2, .3 * -l * 0)); a.cuerno('!#efe2c2', [(l * .16, .1, CZ), (l * .235, .108, CZ), (l * .285, .165, CZ - .01), (l * .285, .25, CZ - .03), (l * .25, .315, CZ - .045)], .039, .003, 10, 4, '!#a88a5a')
    return a
def charro():
    a = Gorro(); W = ala(.15, .45, .068, lambda A, v: .15 * v ** 2.1 + .03 * v * cos(A) + .02 * v * cos(2 * A), e1=(1, 1.02)); a.tela('#ffffff', W, 44, 8, .014); a.tubo(OROS, rosca(W, .995, 44), .013, 6)
    for k in (.86, .5): a.tubo(OROS, [Vector(p) + Vector((0, .004, 0)) for p in rosca(W, k, 44)], .0045, 5)
    for i in range(10):  # grecas bordadas en el ala
        u = i / 10; Q = lambda t, w: Vector(W(u + t, w)) + Vector((0, .005, 0)); a.tubo(OROS, curva([Q(-.035, .6), Q(-.03, .77), Q(0, .8), Q(.022, .72), Q(.005, .64), Q(-.01, .7)], 4), .0052, 5); a.bola('!#fff2c0', Q(.043, .7), .009, (1, .6, 1), 6)
    def copa(u, v):
        A = u * 2 * PI; k = 1 - .52 * v ** 1.25; h = .06 + v * .31
        if v > .86: q = (v - .86) / .14; k *= math.sqrt(max(0, 1 - q * q * .998)); h = .06 + .31 * (.86 + .1 * sin(q * PI / 2))
        d = .028 * v * (1 - v * .5) * sum(math.exp(-(((A - c + PI) % (2 * PI) - PI) / .38) ** 2) for c in (.8, -.8, 2.35, -2.35)); return (sin(A) * (.166 - d) * k, h, CZ - cos(A) * (.176 - d) * k)
    a.tela('#f4f4f4', copa, 36, 14, .008)
    for w, q in ((.05, .011), (.12, .006), (.17, .011)): a.tubo(OROS, [Vector((p[0] * 1.02, p[1], CZ + (p[2] - CZ) * 1.02)) for p in rosca(copa, w, 32)], q, 6)
    for i in range(4): u = i / 4; P = [(lambda p: Vector((p[0] * 1.03, p[1], CZ + (p[2] - CZ) * 1.03)))(copa(u + t, w)) for t, w in ((-.03, .26), (-.05, .4), (0, .62), (.05, .4), (.03, .26), (0, .36), (-.03, .26))]; a.tubo(OROS, curva(P, 4), .0058, 5); a.bola('!#e2442f', (P[0] + P[2] + P[4]) / 3, .013, (1, 1, 1), 6)
    [a.tubo('!#4a2a18', [(l * .15, .06, -.02), (l * .152, -.05, -.05), (l * .1, -.135, -.09), (0, -.165, -.11)], .0065, 6) for l in (-1, 1)]; a.bola(OROS, (0, -.17, -.112), .014); return a
def diablo():
    a = Gorro()
    for l in (-1, 1):
        a.torno('!#3a1016', [(0, .043), (.014, .046), (.026, .036)], (l * .083, .118, -.055), 10, .004, (-PI / 2 + .1, 0, -l * .5)); a.cuerno('!#d0291c', [(l * .083, .115, -.055), (l * .125, .17, -.075), (l * .175, .205, -.06), (l * .185, .265, -.02), (l * .15, .325, -.01)], .036, .002, 10, 5, '!#6a0f12')
    for i, (x, h) in enumerate(((-.03, .06), (0, .085), (.03, .055))): a.tubo('!!#ff8a1f', curva([(x, .175, -.03), (x * 1.5, .175 + h * .5, -.045), (x * .6, .175 + h, -.03), (x * 1.2, .18 + h * 1.35, -.035)], 3), [.017, .02, .02, .017, .014, .011, .008, .005, .003, .001], 6)
    return a
def orbita():
    a = Gorro(); R = Euler((.3, 0, .16)).to_matrix(); P = lambda t, r=.27, y=0: R @ Vector((sin(t) * r, y, -cos(t) * r)) + Vector((0, .13, .01)); T = [i * PI / 16 for i in range(33)]
    a.tubo('!!#b79bff', [P(t) for t in T], .0085, 6); a.tubo('!!#5fd0ff', [P(t, .315) for t in T], .0065, 6)
    c = P(.9); a.bola('!#e0913a', c, .05, n=14); [a.torno(k, [(-.004, r0), (.004, r0), (.004, r1), (-.004, r1)], c, 20, .001, (1.2, .3, 0)) for k, r0, r1 in (('!#f4e2b0', .092, .066),)]; [a.torno('!#b0662a', [(-z, q), (z * .2, q)], c, 14, 0, (1.2, .3, 0), tinta=False) for z, q in ((.006, .0508),)]
    c = P(3.1); a.bola('!#3f8fe0', c, .037, n=12); [a.bola('!#5fae3e', c + Vector(d) * .021, .023, n=7) for d in ((.8, .5, -.6), (-.7, .2, -.7), (.1, -.8, .5), (-.3, .6, .8))]
    c = P(5.0, .315); a.bola('!#cfd4da', c, .024, n=10); [a.bola('!#8d949c', c + Vector(d) * .0195, .0075, n=6) for d in ((.5, .6, -.6), (-.6, .1, -.7), (.1, -.3, -.95))]
    for t, k in ((0, .024), (2.0, .017), (4.1, .02), (5.7, .014)):
        c = P(t); S = [Vector((sin(i * PI / 5) * (k if i % 2 == 0 else k * .45), cos(i * PI / 5) * (k if i % 2 == 0 else k * .45), 0)) for i in range(10)]; bm = bmesh.new(); V = [bm.verts.new(c + v) for v in S]; q = [bm.verts.new(c + Vector((0, 0, z))) for z in (-k * .45, k * .45)]
        for i in range(10): [bm.faces.new((V[i], V[(i + 1) % 10], w)) for w in q]
        a.pon(malla(bm, 0, tem=0), '!!#fff0a0', Matrix())
    return a
def aureola():
    a = Gorro(); y = .29; C = lambda t, r, h=0: (sin(t) * r, y + h * .9 + cos(t) * r * .5, .05 - cos(t) * r * .87 - h * .4); T = [i * PI / 16 for i in range(33)]
    a.tubo('!!#ffe27a', [C(t, .135) for t in T], .017, 8); a.tubo('!!#fffbe6', [C(t, .135, .012) for t in T], .008, 6); a.tubo('!#e0a020', [C(t, .1555) for t in T], .0045, 5)
    for i in range(12): t = i * PI / 6; g = i % 2; a.tubo('!!#ffe27a', [C(t, .168), C(t, .205 + .025 * g)], [.0085, .001], 4)
    return a
def cono():
    a = Gorro(); a.placa('!#e8601c', [(-.19, -.17), (.17, -.19), (.19, -.17), (.19, .17), (.17, .19), (-.17, .19), (-.19, .17)], .022, (0, .062, CZ), 'y', .007); a.giro('!#f2702a', [(.0, .168), (.02, .166), (.04, .152), (.30, .056), (.315, .044), (.315, .03), (.29, .03)], (0, .068, CZ), 18, .005)
    for z, h in ((.095, .06), (.2, .045)): r = lambda y: .152 - (y - .04) * .369 + .0035; a.giro('!#f8f3e6', [(z, r(z)), (z + h, r(z + h))], (0, .068, CZ), 18, .002)
    [a.caja(N, (sin(t) * r, y, CZ - cos(t) * r), (.05, .006, .004), 0, (.3, -t, k), tinta=True) for t, y, r, k in ((.5, .16, .137, .5), (.62, .15, .139, .2), (-.9, .3, .087, -.6), (2.4, .14, .147, .3))]; a.caja('!#5a3a24', (.13, .076, -.12), (.07, .004, .04), .002, (0, .4, 0)); return a
def cubeta():
    a = Gorro(); e = (1, 1.03, 1); a.giro('!#9fb0b8', [(0, .182), (.02, .178), (.21, .146), (.222, .138), (.222, .12), (.215, .02)], (0, .045, CZ), 20, .005, e); a.giro('!#d6dfe3', [(-.008, .184), (.0, .191), (.012, .191), (.02, .182)], (0, .045, CZ), 20, .003, e)
    [a.giro('!#7f929c', [(z, .1795 - (z - .02) * .168), (z + .012, .1775 - (z - .02) * .168)], (0, .045, CZ), 20, .002, e) for z in (.075, .15)]
    a.tubo('!#6f7c84', curva([(-.19, .12, CZ), (-.2, .05, -.06), (-.13, -.03, -.16), (0, -.055, -.195), (.13, -.03, -.16), (.2, .05, -.06), (.19, .12, CZ)], 5), .005, 6); a.tubo('!#e2442f', [(-.06, -.048, -.187), (0, -.055, -.195), (.06, -.048, -.187)], .012, 8); [a.torno('!#6f7c84', [(0, .018), (-.014, .018)], (l * .172, .12, CZ), 8, .002, (0, -l * PI / 2, 0)) for l in (-1, 1)]
    # chorro de pintura
    a.giro('!#f7c531', [(.214, .139), (.2215, .143), (.232, .13), (.234, .02)], (0, .045, CZ), 20, .003, e)
    for t, l in ((-.5, .09), (-.25, .15), (0, .06), (.3, .12), (.5, .04), (1.7, .1), (2.6, .13), (-2, .07)): p = lambda h, k=1: (sin(t) * (.178 - h * .168 + .004), .065 + h, CZ - cos(t) * (.182 - h * .168 + .004)); a.tubo('!#f7c531', [p(.2), p(.2 - l * .5), p(.2 - l + .02), p(.2 - l)], [.014, .011, .014, .006], 7)
    return a
def obra():
    a = Gorro(); f = casco(.05, .18, .176, .186, fn=lambda A, v: 1); a.tela('#ffffff', f, 28, 9, .01); W = ala(.172, .2, .052, lambda A, v: -.01 * v, e0=(1, 1.05), e1=(1, 1.06)); a.tela('#e6e6e6', W, 28, 2, .012, b=.002)
    def vis(u, v): t = (u - .5) * 1.9; return (sin(t) * (.18 + .02 * v), .056 - .022 * v - .012 * (abs(t)) ** 2 * v, CZ - cos(t) * .19 - .075 * v * max(0, cos(t * .8)) ** .6)
    a.tela('#f2f2f2', vis, 12, 3, .01, False, .002)
    for x in (-.045, 0, .045): a.tubo('#ffffff', [(x, y, z) for x_, y, z in [f(0, v / 10) if v < 10 else f(0, .999) for v in range(1, 10)]] + [(x, y, z) for x_, y, z in [f(.5, v / 10) for v in range(9, 0, -1)]], .0135, 6)
    a.caja('!#3a3542', (0, .13, -.195), (.07, .05, .03), .008, (.25, 0, 0)); a.torno('!#8d949c', [(0, .034), (-.03, .04), (-.038, .036), (-.032, .028)], (0, .132, -.2), 14, .003, (.12, 0, 0)); a.torno('!!#fff3b0', [(-.02, .031), (-.034, .02)], (0, .132, -.2), 12, .002, (.12, 0, 0))
    a.tubo(N, curva([(.03, .14, -.19), (.12, .13, -.15), (.182, .1, -.03), (.17, .09, .1)], 4), .0055, 5)
    M = (-.181, .105, .0); a.caja('!#f4ead2', M, (.006, .055, .075), .002, (0, 0, -.16)); a.caja('!#2b86c5', (-.186, .118, .0), (.004, .012, .06), 0, (0, 0, -.16)); [a.caja(N, (-.186 , .102 - i * .012, 0), (.004, .003, .055), 0, (0, 0, -.16)) for i in range(2)]; return a
def gogles(y=.105, ab=True):
    a = Gorro(); S = lambda t, h: (sin(t) * .164, y - .012 * cos(t) + h + .02, CZ - cos(t) * .172)
    def cinta(u, v): return S(u * 2 * PI, (v - .5) * .034)
    a.tela('!#5a3a24', cinta, 28, 2, .008); a.hilo(lambda t: Vector(S(t * 2 * PI, .011)) * 1.004, 40, '!#c79a5a', q=.0016)
    for l in (-1, 1):
        r = (.24 if ab else 0, -l * .28, 0); c = Vector((l * .056, y + .012, -.143)); a.torno('!#4a3226', [(.022, .052), (-.004, .05), (-.012, .044)], c, 16, .004, r); a.torno('!#c98a2a', [(-.008, .045), (-.034, .043), (-.044, .037), (-.044, .03), (-.03, .029)], c, 16, .003, r); a.torno('!!#46c8c0', [(-.03, .031), (-.038, .022)], c, 14, .002, r)
        E = Euler(r, 'YXZ').to_matrix(); [a.bola('!#ffe08a', c + E @ Vector((sin(t) * .0405, cos(t) * .0405, -.043)), .0055, n=6) for t in [i * PI / 3 + .3 for i in range(6)]]; a.caja('!#f6fffb', c + E @ Vector((-.008, .009, -.0385)), (.006, .02, .002), 0, (r[0], r[1], -.6))
    a.caja('!#8d949c', (0, y + .012, -.17), (.026, .014, .014), .003); a.caja('!#c98a2a', (.163, y + .015, .02), (.012, .042, .03), .003); return a
def alebrije():
    a = Gorro(); f = casco(.05, .15, .168, .176); C = ['!#e2442f', '!#f7c531', '!#1fae9a', '!#ef7f2e', '!#7d4bb0', '!#3f8fe0', '!#e0559a']; a.tela('!#1fae9a', f, 26, 8, .012)
    B = lambda u, v, k=1.02: (lambda p: Vector((p[0] * k, p[1] + .001, CZ + (p[2] - CZ) * k)))(f(u % 1, v))
    for j, v in enumerate((.06, .2, .34, .5, .68)):
        n = (22, 20, 16, 12, 8)[j]; [a.bola(C[(i + j * 2) % 7], B((i + j % 2 * .5) / n, v), .0115 - j * .0008, (1, 1, 1), 6) for i in range(n)]
    for l in (-1, 1):
        a.cuerno('!#f7c531', [(l * .085, .15, -.02), (l * .15, .22, -.05), (l * .15, .3, -.1), (l * .2, .37, -.09)], .034, .004, 9, 6, '!#e0559a'); a.cuerno('!#ef7f2e', [(l * .145, .235, -.06), (l * .215, .265, -.075), (l * .25, .325, -.06)], .018, .002, 7, 3, '!#7d4bb0')
        M = Matrix.Translation((l * .155, .09, .03)) @ Euler((0, l * .3, -l * 1.15)).to_matrix().to_4x4(); bm = bmesh.new(); P = [(-.034, 0), (-.05, .05), (-.03, .11), (0, .165), (.03, .11), (.05, .05), (.034, 0)]; V = [[bm.verts.new((x, y, z)) for x, y in P] for z in (-.012, .012)]
        for j in range(7): bm.faces.new((V[0][j], V[0][(j + 1) % 7], V[1][(j + 1) % 7], V[1][j]))
        bm.faces.new(V[0]); bm.faces.new(V[1]); a.pon(malla(bm, .004), '!#e0559a', M.copy()); [a.bola(C[(i * 2 + 1) % 7], M @ Vector((x, h, -.011)), .009 - i * .0008, (1, 1, .5), 6) for i, (x, h) in enumerate(((0, .03), (-.022, .058), (.022, .058), (0, .085), (0, .12)))]
    for i in range(6): t = i / 5; a.tubo(C[i], [B(0 if t < .5 else .5, .25 + (1 - abs(t - .5) * 2) * .7, .98), B(0 if t < .5 else .5, .25 + (1 - abs(t - .5) * 2) * .7, 1) + Vector((0, .05 + .02 * (1 - abs(t - .5) * 2), (t - .4) * .09))], [.021, .002], 6)
    return a
def plumas():
    a = Gorro(); R = lambda t, y: (sin(t) * .17, y, CZ - cos(t) * .178); a.tela(OROS, lambda u, v: R(u * 2 * PI, .062 + v * .05), 30, 2, .014, b=.002); [a.tubo('!#b3201c', [R(i * PI / 15, y) for i in range(31)], .007, 6) for y in (.06, .114)]
    for i in range(14): t = i * PI / 7; a.caja(('!#1fae9a', '!#e2442f')[i % 2], Vector(R(t, .087)) * 1.0 + Vector((sin(t) * .006, 0, -cos(t) * .006)), (.02, .02, .014), .004, (0, -t, PI / 4))
    for L, n, l, w, z, c in ((0, 13, .33, .03, .02, ('!#12806f', '!#1fae9a')), (1, 11, .23, .026, -.012, ('!#b3201c', '!#e2442f')), (2, 9, .135, .022, -.04, ('!#f4ead2', '!#f7c531'))):
        for i in range(n): t = (i / (n - 1) - .5) * 2.7; pluma(a, c[i % 2], (sin(t) * .135, .098 + cos(t) * .03, z - .02), (-.12, 0, -t * .92), l * (1 - .16 * abs(t) / 1.35), w, '!#2b5fc5' if L == 0 else None)
    a.torno(OROS, [(0, .042), (-.016, .042), (-.024, .03)], (0, .1, -.168), 14, .004); a.torno('!#1fae9a', [(-.02, .024), (-.03, .016)], (0, .1, -.168), 12, .003); return a
def astro():
    a = Gorro(); f = lambda u, v: (sin(u * 2 * PI) * .205 * sin(.62 + v * 2.52), -.005 + .205 * -cos(.62 + v * 2.52), .012 - cos(u * 2 * PI) * .212 * sin(.62 + v * 2.52)); a.giro('!#e8ecee', [(-.03, .15), (-.02, .168), (.0, .168), (.012, .15), (.012, .125), (-.03, .125)], (0, -.165, .012), 22, .005)
    def con(u, v): t = .30 + u * .40 if False else u; A = PI + (t - .5) * 3.9; p = .45 + v * 2.0; return (sin(A) * .21 * sin(p), .0 + .21 * cos(p), .012 - cos(A) * .216 * sin(p))
    a.tela('!#f4f6f6', con, 22, 12, .014, False, .002)
    def marco(t): A = PI + (.5 if t < .5 else -.5) * 3.9 ; return 0
    G = [];
    for i in range(13): p = .45 + i / 12 * 2.0; A = PI - 1.95; G.append((sin(A) * .213 * sin(p), .213 * cos(p), .012 - cos(A) * .219 * sin(p)))
    H = [(-x, y, z) for x, y, z in G]; T = [(sin(A) * .213 * sin(.45), .213 * cos(.45), .012 - cos(A) * .219 * sin(.45)) for A in [(-1.19 + i * .238) for i in range(11)]]; B = [(sin(A) * .213 * sin(2.45), .213 * cos(2.45), .012 - cos(A) * .219 * sin(2.45)) for A in [(-1.19 + i * .238) for i in range(11)]]
    [a.tubo(OROS, Q, .0105, 6) for Q in (G, H, T, B)]
    for l in (-1, 1): a.torno('!#e2442f', [(0, .042), (-.022, .042), (-.03, .032)], (l * .196, .0, .03), 14, .004, (0, -l * PI / 2, 0)); a.torno(CROMO, [(-.026, .02), (-.036, .018)], (l * .196, .0, .03), 10, .002, (0, -l * PI / 2, 0))
    a.tubo(CROMO, [(.2, .03, .03), (.215, .12, .04), (.215, .21, .045)], .005, 6); a.bola('!!#ff5a3c', (.215, .217, .045), .014); [a.caja(c, (0, .207 - (0 if i else 0), .03 + i * .03), (.09, .006, .022), .002, (.14 * i, 0, 0)) for i, c in enumerate(('!#2b86c5', '!#e2442f'))]; return a
# ---------- cara ----------
PIEL = -.155
def lentes():
    a = Gorro()
    for l in (-1, 1):
        S = [(-.041, .022), (-.02, .032), (.022, .032), (.045, .024), (.046, .0), (.034, -.026), (.008, -.034), (-.022, -.03), (-.04, -.008)]; M = Matrix.Translation((l * .055, .02, -.17)) @ Euler((0, -l * .16, 0)).to_matrix().to_4x4() @ Matrix.Diagonal((l, 1, 1, 1))
        def pl(k, g, z, col, b): 
            bm = bmesh.new(); V = [[bm.verts.new((x * k, y * k, z + h)) for x, y in S] for h in (-g / 2, g / 2)]; n = len(S)
            for i in range(n): bm.faces.new((V[0][i], V[0][(i + 1) % n], V[1][(i + 1) % n], V[1][i]))
            bm.faces.new(V[0]); bm.faces.new(V[1]); a.pon(malla(bm, b, tem=0), col, M.copy())
        pl(1.12, .015, 0, '#ffffff', .004); pl(.86, .017, -.001, '!#1d2433', .002); a.caja('!#7fb8d8', M @ Vector((-.012, .006, -.0105)), (.009, .042, .0015), 0, (0, -l * .16, -.6)); a.caja('!#7fb8d8', M @ Vector((.006, .004, -.0105)), (.004, .034, .0015), 0, (0, -l * .16, -.6))
        a.tubo('#dddddd', [(l * .103, .035, -.158), (l * .142, .036, -.12), (l * .155, .034, -.02), (l * .158, .015, .03)], [.008, .008, .006, .006], 6); a.bola(CROMO, (l * .105, .036, -.168), .005, n=6)
    a.tubo('#ffffff', [(-.016, .03, -.174), (0, .037, -.177), (.016, .03, -.174)], .0065, 6); return a
def pali():
    a = Gorro(); random.seed(5)
    def f(u, v):
        t = u * 2 * PI; c = max(0, cos(t)); r = .138 + .018 * sin(v * PI) + .006 * sin(t * 9 + v * 7) * v; top = -.012 + .012 * c - .02 * (1 - c); y = top - v * (.13 + .075 * c ** 3); k = 1 - .30 * v ** 2 * (1 - c * .45); z = -cos(t) * (.15 + .052 * c ** 8 * (1 - v) + .022 * c ** 3 * v); return (sin(t) * (r + .012) * k, y, .004 + z * k)
    a.tela('#ffffff', f, 40, 7, .007); Q = lambda u, v: (lambda p: Vector((p[0] * 1.018, p[1], p[2] * 1.018 - .001)))(f(u % 1, v))
    for v in (.1, .16): a.tubo('!#f4ead2', [Q(i / 40, v) for i in range(41)], .0022, 4)
    for i in range(16):
        u = i / 16
        for v, k in ((.36, 1), (.62, .9), (.86, .75)):
            w = u + (v == .62) / 32; a.bola('!#f4ead2', Q(w, v), .0078 * k, (1, 1, .5), 6); [a.bola('!#f4ead2', Q(w + x * .011, v + y * .07), .0032, (1, 1, .6), 5) for x, y in ((1, 0), (-1, 0), (0, 1), (0, -1))]
    a.bola('#e0e0e0', (0, -.045, .16), .026, (1.1, .9, .8), 8); [a.tela('#f0f0f0', lambda u, v, l=l: (l * (.008 + v * .06) + (u - .5) * .045 * (.4 + v), -.05 - v * .1, .165 + .025 * sin(v * 3) + (u - .5) ** 2 * .05), 3, 4, .006, False) for l in (-1, 1)]; return a
def nariz():
    a = Gorro(); a.bola('!#e0241c', (0, -.016, -.172), .037, (1, .95, .92), 14); a.bola('!#ff8a78', (-.011, -.002, -.2), .0095, (1.3, .8, .5), 7); a.bola('!#ffffff', (-.013, .0, -.2035), .004, (1.2, .8, .6), 6)
    a.tubo(N, [(l * .0, 0, 0) for l in ()] or [(-.036, -.014, -.16), (-.1, -.006, -.13), (-.152, .004, -.02)], .0018, 4); a.tubo(N, [(.036, -.014, -.16), (.1, -.006, -.13), (.152, .004, -.02)], .0018, 4); return a
def parche():
    a = Gorro(); c = Vector((.052, .018, -.156)); S = [(-.044, .024), (-.03, .034), (.03, .034), (.046, .022), (.04, -.012), (.02, -.038), (.002, -.044), (-.02, -.034), (-.04, -.008)]; M = Matrix.Translation(c) @ Euler((0, -.26, 0)).to_matrix().to_4x4()
    for k, z, col, b in ((1.1, 0, '!#2a2329', .004), (.86, -.006, '!#4a3a36', .004)):
        bm = bmesh.new(); V = [[bm.verts.new((x * k, y * k, z + h + (x * x + y * y) * 3 * (1 if k > 1 else .6))) for x, y in S] for h in (-.008, .008)]; n = len(S)
        for i in range(n): bm.faces.new((V[0][i], V[0][(i + 1) % n], V[1][(i + 1) % n], V[1][i]))
        bm.faces.new(V[0]); bm.faces.new(V[1]); a.pon(malla(bm, b, tem=0), col, M.copy())
    D = lambda x, y, z=-.017: M @ Vector((x, y, z)); a.bola('!#f4ead2', D(0, .004), .0145, (1, .95, .4), 9); a.caja('!#f4ead2', D(0, -.011), (.015, .012, .008), .002, (0, -.26, 0)); [a.bola(N, D(x, .003, -.0225), .0042, (1, 1, .5), 6) for x in (-.0058, .0058)]
    [a.tubo('!#f4ead2', [D(-s * .022, -.024, -.014), D(s * .022, -.008 - .004, -.0135)], .0028, 5) for s in (-1, 1)]
    P = lambda t: (sin(t) * .151, .055 + .035 * sin(t + .3) * -1 * (1 if True else 0) + .012, .012 - cos(t) * .162); a.tubo('!#2a2329', curva([(.09, .042, -.142), (.138, .035, -.07), (.158, .02, .02), (.11, .03, .135), (0, .06, .17), (-.11, .1, .13), (-.156, .115, .02), (-.12, .11, -.085), (-.04, .078, -.145), (.02, .05, -.158)], 4), .0065, 5); return a
def monoc():
    a = Gorro(); c = (.052, .02, -.17); a.torno(OROS, [(.012, .036), (.0, .042), (-.01, .038), (-.01, .031), (.012, .031)], c, 20, .002, (0, -.22, 0)); a.torno('!#cfeaf2', [(.004, .0315), (.001, .0315)], (.052, .02, -.152), 16, 0, (0, -.22, 0)) if False else None
    a.caja('!#f6fffb', (.044, .032, -.178), (.005, .02, .002), 0, (0, -.22, -.7)); a.caja('!#f6fffb', (.053, .034, -.177), (.003, .013, .002), 0, (0, -.22, -.7)); a.bola(OROS, (.093, .008, -.16), .007, n=6)
    P = curva([(.095, .004, -.16), (.125, -.06, -.125), (.13, -.14, -.09), (.1, -.2, -.1)], 6); [a.bola(OROO if i % 2 else OROS, p, .0052, n=5) for i, p in enumerate(P)]; return a
def cubreb():
    a = Gorro()
    def f(u, v): x = (u - .5) * 2; c = math.sqrt(max(0, 1 - x * x * .82)); return (x * .105, .004 - v * .125 - .012 * x * x * (1 - 2 * v), -.036 - .13 * c - .05 * max(0, 1 - x * x) ** 4 * (1 - v) ** .6 - .02 * (1 - x * x) * sin(v * PI) ** .8 + .035 * v * v)
    a.tela('#ffffff', f, 14, 8, .006, False); F = lambda u, v: Vector(f(u, v)) + Vector((0, 0, -.0035))
    for v in (.27, .47, .67): a.linea([F(.06 + i * .088, v) for i in range(11)], .0021, '#7a7a7a')
    [a.tubo('#d0d0d0', [F(i / 14, v) for i in range(15)], .004, 5) for v in (.02, .98)]; [a.tubo('!#f4ead2', curva([Vector(f(.5 + l * .5, v)), (l * .145, -.02 - v * .03, -.03), (l * .162, .02 - v * .05, .015)], 5), .0032, 5) for l in (-1, 1) for v in (.04, .94)]
    [a.linea([F(.5 + l * .06, .4), F(.5 + l * .13, .3), F(.5 + l * .22, .42)], .0025) for l in ()]; return a
def facha():
    a = Gorro(); u = .0135; R = ['#################', '.#wb####.#wb####.', '..#wb##...#wb##..', '...####...####...']; y0 = .05
    for j, F in enumerate(R):
        for i, c in enumerate(F):
            if c != '.': x = (i - 8) * u; a.caja({'#': '!#17141a', 'w': '!#ffffff', 'b': '!#8fd0ff'}[c], (x, y0 - j * u, -.182 + abs(x) ** 2 * 1.1), (u * 1.02, u * 1.02, .016), 0)
    for l in (-1, 1): [a.caja('!#17141a', (l * (.1215 + i * .0085), y0, -.158 + i * u), (u, u, u * 1.1), 0) for i in range(3)]; a.caja('!#17141a', (l * .152, y0 - .0, -.05), (.012, u, .15), 0)
    return a
if __name__ == '__main__': guarda('gorros.json', dict(gorra=gorra, tejido=tejido, sombrero=sombrero, corona=corona, orejas=orejas, audif=audif, vikingo=vikingo, charro=charro, diablo=diablo, orbita=orbita, aureola=aureola, cono=cono, cubeta=cubeta, obra=obra, gogles=gogles, alebrije=alebrije, plumas=plumas, astro=astro, lentes=lentes, pali=pali, nariz=nariz, parche=parche, monoc=monoc, cubreb=cubreb, facha=facha))
