# Armas de juguete estilo Borderlands. Se arma con: ../tools/blender/blender.exe -b --factory-startup -P modelos_fuente/armas.py
# Ejes iguales a los del juego: x derecha, y arriba, -z al frente; el puño queda en el origen. Cada arista biselada lleva brillo pintado (tz = -1) y cada ranura, tinta (tz = 1)
import bpy, bmesh, json, base64, math, random, struct, os
from mathutils import Matrix, Vector, Euler
random.seed(7); PI = math.pi
def malla(bm, bis, seg=1, ang=32, tem=.0012):
    for v in bm.verts: v.co += Vector([random.uniform(-tem, tem) for _ in range(3)])
    me = bpy.data.meshes.new('m'); bm.normal_update(); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new('o', me); bpy.context.collection.objects.link(o)
    for n in ('a', 'b'): me.materials.append(bpy.data.materials.get(n) or bpy.data.materials.new(n))
    if bis:
        m = o.modifiers.new('b', 'BEVEL'); m.width = bis; m.segments = seg; m.limit_method = 'ANGLE'; m.angle_limit = math.radians(ang); m.material = 1; m.use_clamp_overlap = True
    d = bpy.context.evaluated_depsgraph_get(); e = bpy.data.meshes.new_from_object(o.evaluated_get(d)); e.set_sharp_from_angle(angle=math.radians(38)); return e
class Arma:
    def __init__(s): s.g = {}
    def pon(s, me, col, mt, tinta=False):
        q = s.g.setdefault(col, [[], [], []]); me.transform(mt); 
        if mt.determinant() < 0: me.flip_normals()
        me.calc_loop_triangles(); N = me.corner_normals
        for t in me.loop_triangles:
            for l in t.loops: q[0] += me.vertices[me.loops[l].vertex_index].co[:]; q[1] += N[l].vector[:]; q[2].append(1 if tinta else -1 if t.material_index else 0)
        return s
    def mt(s, p, r, e=(1, 1, 1)): return Matrix.Translation(p) @ Euler(r, 'YXZ').to_matrix().to_4x4() @ Matrix.Diagonal((*e, 1))
    # caja con conicidad: k encoge la cara de enfrente (-z)
    def caja(s, col, p, d, b=.008, r=(0, 0, 0), k=(1, 1), tinta=False):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            f = v.co.z < 0; v.co = Vector((v.co.x * d[0] * (k[0] if f else 1), v.co.y * d[1] * (k[1] if f else 1), v.co.z * d[2]))
        return s.pon(malla(bm, b), col, s.mt(p, r), tinta)
    # torno alrededor de z: perfil [(z, radio)]
    def torno(s, col, per, p=(0, 0, 0), n=14, b=.005, r=(0, 0, 0), e=(1, 1, 1), tinta=False):
        bm = bmesh.new(); A = [[bm.verts.new((math.sin(i * 2 * PI / n) * q, math.cos(i * 2 * PI / n) * q, z)) for i in range(n)] for z, q in per]
        for a, c in zip(A, A[1:]):
            for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], c[(i + 1) % n], c[i]))
        bm.faces.new(A[0]); bm.faces.new(A[-1]); return s.pon(malla(bm, b, tem=.0006), col, s.mt(p, r, e), tinta)
    # silueta [(a, b)] con grueso g; plano 'x' (perfil lateral: z, y) o 'y' (vista de arriba: x, z)
    def placa(s, col, S, g, p=(0, 0, 0), pl='x', b=.006, r=(0, 0, 0), tinta=False):
        bm = bmesh.new(); V = [[bm.verts.new((h, y, z) if pl == 'x' else (y, h, z)) for z, y in S] for h in (-g / 2, g / 2)]; n = len(S)
        for i in range(n): bm.faces.new((V[0][i], V[0][(i + 1) % n], V[1][(i + 1) % n], V[1][i]))
        bm.faces.new(V[0]); bm.faces.new(V[1]); return s.pon(malla(bm, b), col, s.mt(p, r), tinta)
    # tubo por puntos
    def tubo(s, col, P, q, n=8, b=0):
        P = [Vector(v) for v in P]; bm = bmesh.new(); A = []
        for i, c in enumerate(P):
            t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); u = t.orthogonal().normalized() if not A else (u - t * u.dot(t)).normalized(); w = t.cross(u); R = q[i] if isinstance(q, (list, tuple)) else q
            A.append([bm.verts.new(c + (u * math.cos(j * 2 * PI / n) + w * math.sin(j * 2 * PI / n)) * R) for j in range(n)])
        for a, c in zip(A, A[1:]):
            for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], c[(i + 1) % n], c[i]))
        bm.faces.new(A[0]); bm.faces.new(A[-1]); return s.pon(malla(bm, b, tem=0), col, Matrix())
    def bola(s, col, p, q, e=(1, 1, 1), n=12):
        bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=n, v_segments=n * 2 // 3, radius=q); return s.pon(malla(bm, 0, tem=0), col, s.mt(p, (PI / 2, 0, 0), (e[0], e[2], e[1])))
    def tornillo(s, p, q=.011, lado=1, col='#c9ced2'):
        s.torno(col, [(0, q), (.006, q), (.009, q * .7)], p, 6, .002, (0, PI / 2 * lado, 0)); return s.caja('#2a2630', (p[0] + lado * .0095, p[1], p[2]), (.002, q * 1.3, q * .3), 0, (random.uniform(-1, 1), 0, 0), tinta=True)
    def puno(s, col, p=(0, -.085, .03), l=.17, inc=.28):
        s.caja(col, p, (.052, l, .068), .014, (inc, 0, 0)); [s.caja('#2a2630', (p[0], p[1] + y, p[2] - .004 + y * -inc), (.056, .008, .06), 0, (inc, 0, 0), tinta=True) for y in (-.045, -.02, .005)]
        s.caja('#8d949c', (p[0], p[1] - l * .52, p[2] + l * .52 * inc), (.06, .02, .078), .006, (inc, 0, 0)); s.tubo('#2a2630', [(0, -.005, -.02), (0, -.075, -.03), (0, -.085, -.07), (0, -.055, -.105), (0, -.005, -.11)], .0075); return s.placa('#e2442f', [(-.035, 0), (-.052, -.02), (-.05, -.052), (-.06, -.056), (-.066, -.02), (-.058, 0)], .016, b=.003)
def bat():
    a = Arma(); I = [(-.02, .0), (.0, .05), (.02, .062), (.05, .052)]
    a.torno('#2b86c5', [(.14, .036), (.16, .052), (.185, .052), (.2, .03)], n=12); a.torno('#f4efe2', [(-.12, .034), (.14, .031)], n=10); [a.torno('#2a2630', [(z, .037), (z + .009, .037)], n=10, b=0, r=(.12, 0, 0), tinta=True) for z in (-.09, -.055, -.02, .015, .05, .085)]
    a.torno('#e2442f', [(-.17, .058), (-.15, .062), (-.12, .04)], n=12)
    P = [(-.17, .056)]; 
    for i in range(5): z = -.19 - i * .1; q = .074 + i * .011; P += [(z, q * .93), (z - .03, q * 1.06), (z - .068, q * 1.06), (z - .096, q * .92)]
    a.torno('#f7c531', P + [(-.70, .125), (-.755, .1), (-.785, .05)], n=16, b=.004); [a.torno('#2a2630', [(-.288 - i * .1, .083 + i * .0112), (-.292 - i * .1, .083 + i * .0112)], n=16, b=0, tinta=True) for i in range(4)]
    a.torno('#e2442f', [(-.782, .034), (-.80, .034), (-.806, .02)], n=10); a.torno('#2b86c5', [(0, .016), (.02, .016), (.024, .024), (.032, .024)], (.0, .108, -.4), 8, .002, (-PI / 2, 0, 0))
    S = [(math.sin(i * PI / 5) * (.05 if i % 2 == 0 else .022), math.cos(i * PI / 5) * (.05 if i % 2 == 0 else .022)) for i in range(10)]; [a.placa('#e2442f', S, .014, (l * .118, .01, -.52), b=.002) for l in (-1, 1)]; a.caja('#e38fb0', (.045, .096, -.3), (.05, .012, .055), .004, (0, .3, -.45)); return a
def chancla():
    a = Arma(); S = [(.15, -.03), (.165, 0), (.15, .034), (.07, .045), (-.02, .046), (-.12, .062), (-.19, .058), (-.235, .022), (-.24, -.018), (-.205, -.052), (-.12, -.056), (-.02, -.036), (.07, -.036)]; S = [(z, x) for z, x in S]
    for col, h, g, k in (('#2b86c5', -.022, .02, 1.04), ('#f4efe2', -.004, .014, 1), ('#e38fb0', .011, .016, .97)): a.placa(col, [(z * k, x * k) for z, x in S], g, (0, h, 0), 'y', .005)
    for i in range(7): z = .1 - i * .05; a.caja('#7fd4ff', (.004, -.034, z), (.07, .01, .014), .003)
    for i in range(4): a.caja('#2a2630', (.002, .0195, .09 - i * .022), (.045, .002, .006), 0, tinta=True)
    a.torno('#f7c531', [(0, .013), (.03, .011), (.05, .018), (.058, .012)], (.004, .015, -.15), 8, .002, (-PI / 2, 0, 0))
    for l in (-1, 1): a.tubo('#f7c531', [(.004, .068, -.15), (l * .022, .082, -.115), (l * .044, .07, -.05), (l * .052, .035, .0), (l * .046, .0, .022)], [.012, .016, .0165, .015, .012], 8)
    F = [(math.sin(i * PI / 5) * (.03 if i % 2 == 0 else .017), math.cos(i * PI / 5) * (.03 if i % 2 == 0 else .017)) for i in range(10)]; a.placa('#e2442f', F, .014, (.004, .087, -.142), 'y', .003); a.bola('#fff6e0', (.004, .098, -.142), .011); return a
def confeti():
    a = Arma(); a.puno('#2b86c5')
    a.caja('#e2442f', (0, .045, .0), (.13, .12, .26), .018, k=(.9, 1)); a.caja('#8d949c', (0, .115, .01), (.075, .03, .2), .008); [a.caja('#2a2630', (0, .131, .07 - i * .03), (.078, .006, .009), 0, tinta=True) for i in range(5)]
    for l in (-1, 1): a.caja('#f7c531', (l * .066, .05, .02), (.012, .07, .13), .005); a.caja('#2a2630', (l * .073, .05, .02), (.003, .05, .006), 0, tinta=True); [a.tornillo((l * .072, y, z), .009, l) for y in (.026, .074) for z in (-.03, .07)]
    a.torno('#8d949c', [(-.12, .062), (-.16, .062), (-.17, .05)], (0, .05, 0)); a.torno('#f7c531', [(-.15, .056), (-.24, .066), (-.33, .09), (-.4, .135), (-.43, .172), (-.455, .176), (-.455, .15), (-.41, .115), (-.3, .055)], (0, .05, 0), 18, .006)
    a.torno('#2a2630', [(-.3, .052), (-.302, .01)], (0, .05, 0), 14, 0, tinta=True); [a.torno(c, [(z, q), (z - .02, q + d)], (0, .05, 0), 18, .003) for c, z, q, d in (('#e2442f', -.2, .067, .004), ('#5fae3e', -.27, .079, .008), ('#2b86c5', -.345, .107, .015))]
    a.torno('#5fae3e', [(.0, .05), (.03, .062), (.1, .09), (.14, .094), (.15, .08)], (0, .125, -.02), 12, .005, (-PI / 2, 0, 0)); a.torno('#fff6e0', [(.0, .083), (.012, .083)], (0, .268, -.02), 12, .002, (-PI / 2, 0, 0)); [a.caja(c, (math.sin(i * 1.9) * .05, .287 + (i % 3) * .008, -.02 + math.cos(i * 1.9) * .05), (.034, .005, .02), .001, (i, i * 2, i * .7)) for i, c in enumerate(['#e2442f', '#2b86c5', '#f7c531', '#e38fb0', '#5fae3e', '#7d4bb0', '#ff8a2a', '#e2442f', '#2b86c5'])]
    a.caja('#e2442f', (0, .03, .2), (.05, .05, .16), .012); a.caja('#2b86c5', (0, .0, .29), (.062, .15, .045), .014, (.12, 0, 0)); [a.caja('#2a2630', (0, y, .314), (.055, .006, .004), 0, (.12, 0, 0), tinta=True) for y in (-.04, -.015, .01, .035)]
    a.tubo('#7d4bb0', [(.05, .1, .1), (.095, .13, .06), (.1, .12, -.05), (.07, .085, -.13), (.05, .07, -.17)], .011); a.tubo('#7d4bb0', [(-.05, .1, .1), (-.1, .11, .05), (-.095, .09, -.06), (-.06, .07, -.15)], .011)
    a.torno('#fff6e0', [(0, .03), (.014, .03), (.018, .024)], (-.07, .13, .07), 12, .003, (0, -PI / 2, 0)); a.caja('#e2442f', (-.09, .137, .07), (.003, .024, .004), 0, (.7, 0, 0)); a.torno('#e38fb0', [(-.26, .028), (-.13, .028), (-.12, .02)], (0, -.045, 0), 10, .004); a.caja('#8d949c', (0, -.02, -.16), (.03, .06, .06), .006); return a
def pintura():
    a = Arma(); a.puno('#ff8a2a')
    a.placa('#7d4bb0', [(.15, .0), (.17, .07), (.1, .1), (-.2, .1), (-.26, .07), (-.27, .02), (-.2, -.005), (-.12, -.015)], .1, b=.014); a.placa('#f7c531', [(.1, .02), (.08, .075), (-.12, .08), (-.16, .05), (-.1, .02)], .118, b=.005); [a.tornillo((l * .059, y, z), .008, l) for l in (-1, 1) for y, z in ((.035, .07), (.065, .06), (.063, -.1))]
    [a.caja('#2a2630', (0, .05, -.185 - i * .022), (.104, .045, .008), 0, (.35, 0, 0), tinta=True) for i in range(3)]
    a.torno('#8d949c', [(-.26, .036), (-.29, .042), (-.31, .034)], (0, .05, 0), 12); a.torno('#f7c531', [(-.3, .026), (-.47, .023)], (0, .05, 0), 12); [a.torno('#7d4bb0', [(z, .03), (z - .02, .03)], (0, .05, 0), 12, .003) for z in (-.33, -.37, -.41)]; a.torno('#ff8a2a', [(-.46, .034), (-.5, .04), (-.525, .034), (-.525, .02), (-.5, .018)], (0, .05, 0), 12, .004); a.torno('#5fd04a', [(-.52, .019), (-.532, .024), (-.538, .012)], (0, .046, 0), 9, .002)
    a.bola('#7fd4ff', (0, .215, -.03), .098, (1, .92, 1.12), 14); a.bola('#5fd04a', (0, .195, -.03), .0985, (.985, .62, 1.1), 14); a.torno('#8d949c', [(0, .045), (.035, .04), (.05, .058)], (0, .095, -.03), 12, .004, (-PI / 2, 0, 0)); a.torno('#ff8a2a', [(0, .04), (.016, .044), (.026, .03)], (0, .298, -.03), 12, .004, (-PI / 2, 0, 0)); [a.torno('#2a2630', [(-.003, .1), (.003, .1)], (0, .208, -.03), 14, 0, (-PI / 2, 0, 0), (1, 1.12, 1), tinta=True) for _ in (0,)]
    for x, z, l in ((.05, -.09, .05), (-.062, -.01, .07), (.07, .02, .04)): a.torno('#5fd04a', [(0, .011), (-l * .7, .008), (-l, .013), (-l - .012, .005)], (x, .155, z), 8, 0, (-PI / 2, 0, 0))
    a.torno('#e2442f', [(.13, .048), (.15, .056), (.29, .056), (.32, .04), (.33, .018)], (0, .045, 0), 12); a.torno('#fff6e0', [(.19, .0575), (.24, .0575)], (0, .045, 0), 12, .002); a.torno('#8d949c', [(.325, .016), (.35, .022), (.36, .022)], (0, .045, 0), 8, .002); a.tubo('#2a2630', [(0, .045, .35), (0, .1, .36), (0, .135, .28), (0, .125, .16)], .0095)
    a.caja('#ff8a2a', (0, -.045, -.17), (.05, .07, .085), .014, (-.12, 0, 0)); a.caja('#8d949c', (0, .118, -.17), (.022, .04, .05), .005); return a
def lanza():
    a = Arma(); a.puno('#8a5a34', (0, -.11, .03), .16); c = (0, .1, 0)
    a.torno('#5fae3e', [(.5, .118), (.44, .124), (-.36, .124), (-.42, .13)], c, 16, .006); a.torno('#f7c531', [(-.4, .128), (-.44, .15), (-.52, .178), (-.545, .178), (-.545, .148), (-.47, .128)], c, 18, .006); a.torno('#2a2630', [(-.468, .127), (-.47, .02)], c, 16, 0, tinta=True); a.torno('#f7c531', [(.49, .124), (.52, .15), (.62, .185), (.64, .18), (.62, .15), (.54, .11)], c, 16, .006); a.torno('#2a2630', [(.535, .11), (.533, .02)], c, 14, 0, tinta=True)
    [a.torno(q, [(z, .136), (z - w, .136)], c, 16, .004) for q, z, w in (('#8d949c', -.3, .03), ('#8d949c', .42, .03), ('#e2442f', .06, .055))]; [a.tornillo((math.sin(t) * .137, .1 + math.cos(t) * .137, z), .009, 1 if math.sin(t) > 0 else -1) for z in (-.315, .405) for t in (1.57, -1.57)]
    a.torno('#f7c531', [(0, .034), (.012, .034)], (.0, -.075, -.005), 12, .003, (PI / 2 * 0, 0, 0)); H = [(-.075, .012), (-.09, .03), (-.112, .034), (-.122, .016), (-.112, 0), (-.122, -.016), (-.112, -.034), (-.09, -.03), (-.075, -.012), (.075, -.012), (.09, -.03), (.112, -.034), (.122, -.016), (.112, 0), (.122, .016), (.112, .034), (.09, .03), (.075, .012)]
    a.placa('#fff6e0', H, .026, (0, .272, -.12), b=.006); a.caja('#8d949c', (0, .24, -.12), (.03, .05, .05), .006); [a.placa('#fff6e0', [(z * .62, y * .62) for z, y in H], .008, (l * .127, .1, .23), b=.002) for l in (-1, 1)]
    for l in (-1, 1): 
        a.bola('#2a2630', (l * .122, .085, -.17), .03, (.35, .85, 1)); [a.bola('#2a2630', (l * .122, .085 + math.cos(t) * .046, -.17 + math.sin(t) * .046), .0145, (.45, 1, 1)) for t in (-.95, -.32, .32, .95)]
    a.caja('#8a5a34', (0, -.05, .3), (.07, .07, .16), .02); a.caja('#2a2630', (0, -.09, .3), (.075, .014, .15), .005); a.caja('#8d949c', (0, -.03, .0), (.06, .045, .15), .01); a.caja('#8a5a34', (0, -.075, -.23), (.045, .12, .055), .016, (-.15, 0, 0)); a.caja('#8d949c', (0, -.02, -.23), (.055, .03, .09), .007)
    a.caja('#e2442f', (.0, .235, .14), (.09, .04, .17), .012); a.caja('#7fd4ff', (0, .258, .06), (.06, .03, .012), .004); a.torno('#8d949c', [(0, .012), (.03, .012), (.034, .02), (.046, .02)], (.03, .25, .2), 8, .003, (-PI / 2, 0, 0)); a.tubo('#ff8a2a', [(-.05, .24, .2), (-.13, .2, .26), (-.155, .1, .33), (-.13, .03, .42)], .012); a.tubo('#2a2630', [(.05, .24, .2), (.13, .19, .27), (.15, .1, .34), (.128, .03, .42)], .012); return a
def garra():
    a = Arma(); a.torno('#8d949c', [(.06, .02), (.03, .034), (-.03, .034), (-.05, .022)], n=10); a.torno('#e2442f', [(.012, .038), (-.012, .038)], n=10, b=.003); a.torno('#c9ced2', [(-.05, .016), (-.1, .012), (-.13, .001)], n=8, b=.002); a.torno('#2a2630', [(.09, .012), (.05, .014)], n=8)
    for i in range(3):
        t = i * 2 * PI / 3; c, z = math.cos(t), math.sin(t); S = [(.03, .02), (.0, .05), (-.05, .092), (-.11, .098), (-.16, .06), (-.105, .076), (-.055, .068), (-.01, .026)]; bm = None; a.placa('#f7c531', S, .02, r=(0, 0, t), b=.004); a.tornillo((-math.sin(t) * .0 , 0, 0), .001)
    return a
def agua():
    a = Arma(); a.puno('#ff8a2a', (0, -.07, .015), .14); a.placa('#3fbf5a', [(.06, .0), (.07, .05), (-.03, .062), (-.24, .058), (-.27, .035), (-.24, .008), (-.05, .0)], .06, b=.01); a.torno('#7fd4ff', [(-.09, .036), (-.07, .044), (.03, .044), (.05, .03)], (0, .1, 0), 11); a.torno('#ff8a2a', [(.045, .02), (.07, .02)], (0, .1, 0), 8, .003); a.torno('#ff8a2a', [(-.265, .02), (-.3, .024), (-.315, .014)], (0, .034, 0), 10, .003); [a.caja('#2a2630', (0, .032, -.13 - i * .025), (.064, .028, .007), 0, (.3, 0, 0), tinta=True) for i in range(4)]; a.caja('#f7c531', (0, .032, -.03), (.066, .026, .06), .005); return a
# cada color: vértices sin repetir (posición, normal, tz) e índices. Con "-- nombre nombre" solo rehace esos y conserva los demás
def guarda(archivo, F):
    import sys
    r = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'web', 'modelos', archivo); solo = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []; S = json.load(open(r)) if solo else {}; b6 = lambda x: base64.b64encode(x).decode()
    for n, f in F.items():
        if solo and n not in solo: continue
        a = f(); S[n] = []; t = 0
        for col, (p, q, z) in a.g.items():
            D = {}; I = []
            for i in range(len(z)):
                k = (*[max(-32767, min(32767, round(v * 20000))) for v in p[i * 3:i * 3 + 3]], *[max(-127, min(127, round(v * 127))) for v in q[i * 3:i * 3 + 3]], z[i]); I.append(D.setdefault(k, len(D)))
            K = list(D); P = [v for k in K for v in k[:3]]; N = [v for k in K for v in k[3:6]]; T = [k[6] for k in K]
            S[n].append([col, b6(struct.pack('<%dh' % len(P), *P)), b6(struct.pack('<%db' % len(N), *N)), b6(struct.pack('<%db' % len(T), *T)), b6(struct.pack('<%dH' % len(I), *I))]); t += len(z) // 3
        print('MODELO', n, t, 'triangulos')
    json.dump({k: S[k] for k in F if k in S}, open(r, 'w'), separators=(',', ':'))
if __name__ == '__main__': guarda('armas.json', dict(bat=bat, chancla=chancla, confeti=confeti, pintura=pintura, lanza=lanza, garra=garra, agua=agua))
