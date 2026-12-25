# Colectivo: personaje faceteado (boina roja, chaqueta roja, camuflado) atado al esqueleto de Quaternius que usa el juego.
# Uso (desde la raiz del repo): blender -b -P tools/colectivo3d/colectivo.py -- carpeta_glb carpeta_vistas
import bpy, bmesh, math, random, sys, os
from mathutils import Vector
sal, vis = sys.argv[sys.argv.index('--') + 1:]
os.makedirs(sal, exist_ok=True); os.makedirs(vis, exist_ok=True)

def lin(h):
    r = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x < .04045 else ((x + .055) / 1.055) ** 2.4 for x in r]

class M:
    def __init__(s):
        s.bm = bmesh.new(); s.cols = {}; s.rangos = []; s.h = None; s.n0 = 0
    def hueso(s, h):
        s.cerrar(); s.h = h; s.n0 = len(s.bm.verts)
    def cerrar(s):
        if s.h and len(s.bm.verts) > s.n0: s.rangos.append((s.h, s.n0, len(s.bm.verts)))
        s.h = None
    def _c(s, f, color):
        s.cols[f] = color if isinstance(color, str) else random.choice(color)
    def tubo(s, pts, radios, color, n=8, jit=.03):
        pts = [Vector(p) for p in pts]; filas = []
        for i, c in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            up = Vector((0, 0, 1)) if abs(d.z) < .9 else Vector((1, 0, 0))
            u = d.cross(up).normalized(); w = d.cross(u).normalized(); ra, rb = radios[i]; ra *= globals().get('RADIO', 1.0); rb *= globals().get('RADIO', 1.0); f = []
            for k in range(n):
                a = 2 * math.pi * (k + .5) / n
                j = Vector([random.uniform(-jit, jit) * min(ra, rb) for _ in range(3)])
                f.append(s.bm.verts.new(c + u * math.cos(a) * ra + w * math.sin(a) * rb + j))
            filas.append(f)
        fs = []
        for a, b in zip(filas, filas[1:]):
            for k in range(n):
                q = [a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]]
                if random.random() < .5: q = q[1:] + q[:1]
                fs.append(s.bm.faces.new(q[:3])); fs.append(s.bm.faces.new([q[0], q[2], q[3]]))
        fs.append(s.bm.faces.new(filas[0])); fs.append(s.bm.faces.new(filas[-1][::-1]))
        for f in fs: s._c(f, color)
    def tubo_multi(s, pts, radios, color, huesos, n=10, jit=.0):
        """Un solo tubo continuo (sin costuras); cada anillo queda atado al hueso que le toca."""
        s.cerrar(); n0 = len(s.bm.verts)
        s.tubo(pts, radios, color, n, jit)
        for i, h in enumerate(huesos):
            s.rangos.append((h, n0 + i * n, n0 + (i + 1) * n))
        s.h = None
    def esfera(s, c, r, color, esc=(1, 1, 1), jit=.06, sub=1):
        try: g = bmesh.ops.create_icosphere(s.bm, subdivisions=sub, radius=1.0)
        except TypeError: g = bmesh.ops.create_icosphere(s.bm, subdivisions=sub, diameter=1.0)
        fs = set()
        for v in g['verts']:
            co = v.co.normalized() * (1 + random.uniform(-jit, jit))
            v.co = Vector((c[0] + co.x * r * esc[0], c[1] + co.y * r * esc[1], c[2] + co.z * r * esc[2])); fs.update(v.link_faces)
        for f in fs: s._c(f, color)
    def cajao(s, c, ej, tam, color, top=1.0):
        """Caja con ejes ej=(x,y,z) vectores unitarios y tamaño tam; la cara +z se escala por 'top'."""
        c = Vector(c); v = []
        for sz in (-1, 1):
            for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                k = top if sz == 1 else 1
                v.append(s.bm.verts.new(c + ej[0] * dx * tam[0] / 2 * k + ej[1] * dy * tam[1] / 2 * k + ej[2] * sz * tam[2] / 2))
        for q in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
            s._c(s.bm.faces.new([v[i] for i in q]), color)

EJES = (Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)))

def ejes_hueso(a, b, fwd):
    d = (b - a).normalized(); f = (fwd - d * fwd.dot(d)).normalized(); l = d.cross(f).normalized()
    return (l, f, d)

def elip(p, c, d, largo, ancho, grueso, color, ref=Vector((0, 0, 1)), sub=1, jit=.02):
    """Elipsoide con su eje largo a lo largo de d (redondeado, para manos, puntas de bota y rodilleras)."""
    d = Vector(d).normalized(); u = d.cross(ref if abs(d.dot(ref)) < .9 else Vector((1, 0, 0))).normalized(); w = d.cross(u).normalized()
    try: g = bmesh.ops.create_icosphere(p.bm, subdivisions=sub, radius=1.0)
    except TypeError: g = bmesh.ops.create_icosphere(p.bm, subdivisions=sub, diameter=1.0)
    fs = set()
    for v in g['verts']:
        co = v.co.normalized() * (1 + random.uniform(-jit, jit))
        v.co = Vector(c) + d * co.x * largo + u * co.y * ancho + w * co.z * grueso; fs.update(v.link_faces)
    for f in fs: p._c(f, color)

def mano(p, ha, dh, largo, fwd, color, Z=Vector((0, 0, 1))):
    """Mano facetada: palma ahusada, cuatro dedos de dos falanges un poco abiertos y pulgar de dos falanges."""
    dh = Vector(dh).normalized()
    u = dh.cross(Z).normalized()
    if u.dot(fwd) < 0: u = -u
    L = max(largo, .09)
    p.tubo([ha - dh * .01, ha + dh * L * .55, ha + dh * L * .95], [(.042, .019), (.05, .021), (.05, .018)], color, 6, .006)
    for k, off in enumerate((.036, .012, -.012, -.036)):
        lf = (.062, .07, .064, .05)[k]
        ang = off * 2.4
        d1 = (dh * math.cos(ang) + u * math.sin(ang)).normalized()
        k0 = ha + dh * L * .93 + u * off * .9
        k1 = k0 + d1 * lf
        k2 = k1 + (d1 * .9 - Z * .25).normalized() * lf * .8
        p.tubo([k0, k1, k2], [(.0125, .011), (.011, .0095), (.0085, .0075)], color, 5, .004)
    d1 = (dh * .55 + u * .75 - Z * .25).normalized()
    t0 = ha + dh * L * .2 + u * .04 - Z * .006
    t1 = t0 + d1 * .05
    t2 = t1 + (d1 * .9 - Z * .1 + dh * .15).normalized() * .045
    p.tubo([t0, t1, t2], [(.016, .014), (.0145, .0125), (.0115, .01)], color, 5, .004)

def cara(p, cen, hl, fwd, lat, sk, ojos=True, boca=True, nariz=True):
    """Cara facetada: cresta de las cejas, pomulos, nariz con aletas, ojos, labios, mandibula, menton y orejas."""
    Z = Vector((0, 0, 1))
    elip(p, cen + fwd * hl * .1 + Z * -hl * .3, lat, hl * .34, hl * .36, hl * .3, sk[0], ref=fwd, sub=1, jit=.015)
    elip(p, cen + fwd * hl * .32 + Z * -hl * .43, lat, hl * .16, hl * .16, hl * .13, sk[1], ref=fwd, sub=1, jit=.01)
    elip(p, cen + fwd * hl * .34 + Z * hl * .17, lat, hl * .3, hl * .1, hl * .09, 'c99a7c', ref=fwd, sub=1, jit=.01)
    for sg in (-1, 1):
        elip(p, cen + fwd * hl * .36 + lat * sg * hl * .2 + Z * -hl * .08, lat, hl * .12, hl * .1, hl * .1, sk[2], ref=fwd, sub=1, jit=.01)
        p.esfera(cen + lat * sg * hl * .43 + Z * -hl * .02, hl * .1, sk[0], (.5, 1, 1.2), .05, 1)
    if nariz:
        p.tubo([cen + fwd * hl * .4 + Z * hl * .1, cen + fwd * hl * .52 + Z * -hl * .04, cen + fwd * hl * .6 + Z * -hl * .12], [(hl * .045, hl * .05), (hl * .06, hl * .07), (hl * .08, hl * .075)], ['d0a283', 'c99a7c'], 4, .0)
        for sg in (-1, 1):
            elip(p, cen + fwd * hl * .55 + lat * sg * hl * .06 + Z * -hl * .16, lat, hl * .035, hl * .03, hl * .03, '9a6a58', ref=fwd, sub=0, jit=.0)
    if ojos:
        for sg in (-1, 1):
            c1 = cen + fwd * hl * .4 + lat * sg * hl * .18 + Z * hl * .07
            elip(p, c1, lat, hl * .085, hl * .045, hl * .03, 'f0ece4', ref=fwd, sub=1, jit=.0)
            elip(p, c1 + fwd * hl * .025, lat, hl * .035, hl * .035, hl * .02, '2a1d16', ref=fwd, sub=0, jit=.0)
            p.tubo([c1 + lat * sg * hl * .1 + Z * hl * .08 + fwd * hl * .02, c1 - lat * sg * hl * .09 + Z * hl * .09 + fwd * hl * .02], [(hl * .018, hl * .018)] * 2, '3a261c', 4, .0)
    if boca:
        elip(p, cen + fwd * hl * .46 + Z * -hl * .22, lat, hl * .11, hl * .022, hl * .03, 'b5786a', ref=fwd, sub=1, jit=.0)
        elip(p, cen + fwd * hl * .46 + Z * -hl * .27, lat, hl * .1, hl * .028, hl * .035, 'c0847a', ref=fwd, sub=1, jit=.0)

def construir(E, nombre, arm):
    random.seed(7)
    def H(n): return arm.matrix_world @ arm.data.bones[n].head_local
    def T(n): return arm.matrix_world @ arm.data.bones[n].tail_local
    Z = Vector((0, 0, 1))
    p = M()
    fwd = (H('ball_l') - H('foot_l')); fwd.z = 0; fwd = fwd.normalized()
    lat = Vector((fwd.y, -fwd.x, 0)) * -1   # hacia la izquierda del personaje
    if (H('upperarm_l') - H('upperarm_r')).dot(lat) < 0: lat = -lat
    W = (H('upperarm_l') - H('upperarm_r')).length
    piel = E['piel']; roja = E['roja']; negro = E['negro']; oliva = E['oliva']; camo = E['camo']
    hip, cin, pec = W * .44, W * .50, W * .51
    pel, s1, s2, s3, nk = H('pelvis'), H('spine_01'), H('spine_02'), H('spine_03'), H('neck_01')
    def eje(): return (lat, fwd, Z)
    # ---- pantalon camuflado en la cadera y chaqueta roja encima (radios continuos, sin saltos)
    p.hueso('pelvis')
    p.tubo([pel + Vector((0, 0, -.14)), pel + Vector((0, 0, .0))], [(hip * .8, hip * .95), (hip * 1.05, hip * 1.15)], camo, 10, .008)
    p.tubo_multi([pel + Vector((0, 0, -.06)), pel + Vector((0, 0, .08)), s1, s2, s3, nk + Vector((0, 0, -.02))],
                 [(hip * 1.1, hip * 1.25), (hip * 1.05, hip * 1.2), (cin * 1.05, cin * 1.18), (cin * 1.08, cin * 1.2), (pec * 1.1, pec * 1.22), (pec * .78, pec * .86)],
                 roja, ['pelvis', 'pelvis', 'spine_01', 'spine_02', 'spine_03', 'spine_03'], 12)
    p.hueso('neck_01'); p.tubo([nk + Vector((0, 0, -.05)), nk + Vector((0, 0, .0)), nk + Vector((0, 0, .06))], [(.11, .12), (.1, .11), (.105, .115)], roja, 10, .006)
    p.tubo([nk + Vector((0, 0, .0)), H('Head') + Vector((0, 0, -.02))], [(.052, .052), (.047, .047)], piel, 8, .008)
    # ---- hombros, brazos y manos
    for l, sg in (('l', 1), ('r', -1)):
        ua, la, ha = H('upperarm_' + l), H('lowerarm_' + l), H('hand_' + l)
        p.hueso('clavicle_' + l); p.tubo([nk + lat * sg * .02, ua], [(pec * .46, pec * .46), (pec * .44, pec * .44)], roja, 8, .01)
        p.tubo_multi([ua - (la - ua) * .06, ua + (la - ua) * .5, la, la + (ha - la) * .86], [(.09, .09), (.085, .085), (.078, .078), (.066, .066)], roja, ['upperarm_' + l, 'upperarm_' + l, 'lowerarm_' + l, 'lowerarm_' + l], 10)
        elip(p, ua + Vector((0, 0, .07)), lat * sg, .075, .06, .015, negro)                      # hombrera redondeada
        p.hueso('lowerarm_' + l)
        p.tubo([la + (ha - la) * .84, ha - (ha - la) * .02], [(.047, .047), (.045, .045)], piel, 7, .008)   # muñeca
        p.tubo([ha - (ha - la) * .12, ha + (ha - la) * .06], [(.058, .058), (.057, .057)], negro, 8, .008)   # pulsera del guante
        p.hueso('hand_' + l)
        mano(p, ha, T('hand_' + l) - ha, (T('hand_' + l) - ha).length, fwd, negro)
    # ---- piernas: camuflado, rodilleras y botas
    for l, sg in (('l', 1), ('r', -1)):
        th, ca, fo, ba = H('thigh_' + l), H('calf_' + l), H('foot_' + l), H('ball_' + l)
        p.tubo_multi([th + Vector((0, 0, .03)), ca, fo + Vector((0, 0, .11))], [(.125, .125), (.095, .095), (.078, .078)], camo, ['thigh_' + l, 'thigh_' + l, 'calf_' + l], 10)
        p.cajao(th + (ca - th) * .5 + lat * sg * .115, eje(), (.045, .11, .17), camo, .85)                   # bolsillo cargo
        p.cajao(th + (ca - th) * .6 + lat * sg * .12, eje(), (.05, .115, .02), oliva, 1.0)
        p.hueso('calf_' + l)
        elip(p, ca + fwd * .08 + Vector((0, 0, .025)), Z, .1, .085, .045, negro, ref=fwd)                    # rodillera redondeada
        p.tubo([fo + Vector((0, 0, .19)), fo + Vector((0, 0, .0))], [(.085, .09), (.09, .1)], E['bota'], 10, .01)  # caña de la bota
        p.hueso('foot_' + l)
        dfw = (ba - fo); dfw.z = 0; dfw = dfw.normalized()
        elip(p, (fo + ba) / 2 + Vector((0, 0, .04)) + dfw * .01, dfw, (ba - fo).length * .75 + .1, .07, .06, E['bota'], sub=1)   # puntera redonda
        elip(p, (fo + ba) / 2 + Vector((0, 0, -.005)) + dfw * .01, dfw, (ba - fo).length * .75 + .11, .075, .022, negro, sub=1)     # suela
    # ---- cinturon, bolsitas y pistolera
    p.hueso('spine_01'); p.tubo([s1 + Vector((0, 0, -.1)), s1 + Vector((0, 0, -.04))], [(cin * 1.16, cin * 1.26)] * 2, negro, 8, .01)
    p.cajao(pel - lat * hip * 1.2 + fwd * .03 + Vector((0, 0, .03)), eje(), (.07, .1, .13), oliva, .9)       # bolsita en la cadera derecha
    p.hueso('thigh_r')
    mu = H('thigh_r') + (H('calf_r') - H('thigh_r')) * .25 - lat * .12
    p.cajao(mu, eje(), (.05, .1, .2), negro, .9)                                                             # pistolera en el muslo
    p.tubo([mu + lat * .0 + Vector((0, 0, .1)), mu + Vector((0, 0, .1)) + lat * .12], [(.02, .02)] * 2, negro, 4, .01)
    p.tubo([H('thigh_r') + (H('calf_r') - H('thigh_r')) * .5 + Vector((0, 0, 0)), H('thigh_r') + (H('calf_r') - H('thigh_r')) * .5 + Vector((0, 0, .03))], [(.12, .12), (.12, .12)], negro, 8, .01)  # correa
    # ---- cabeza: facetada, con mandibula, nariz, labios, orejas, lentes y boina
    global CEN
    hd, ht = H('Head'), T('Head'); hl = .3; cen = hd + Vector((0, 0, .085)); CEN = cen
    pieles = [piel, 'd9ab8a', 'ecc4a4']
    sk = ['e3b898', 'd9ab8a', 'ecc4a4', 'cf9f80']
    p.hueso('Head')
    p.esfera(cen + Vector((0, 0, hl * .04)), hl * .5, sk, (.86, .94, 1.0), .018, 2)                         # craneo
    cara(p, cen, hl, fwd, lat, sk, ojos=False)
    for sg in (-1, 1):
        # lentes: cristal oscuro, marco y patilla
        c1 = cen + fwd * hl * .43 + lat * sg * hl * .2 + Vector((0, 0, hl * .07))
        p.tubo([c1 - fwd * .004, c1 + fwd * .014], [(hl * .2, hl * .125), (hl * .2, hl * .125)], '14171d', 8, .0)
        p.tubo([c1 - fwd * .008, c1 + fwd * .004], [(hl * .225, hl * .15), (hl * .225, hl * .15)], '2c2c31', 8, .0)
        p.tubo([cen + fwd * hl * .4 + lat * sg * hl * .4 + Vector((0, 0, hl * .1)), cen + lat * sg * hl * .46 + Vector((0, 0, hl * .06))], [(.006, .006)] * 2, '2c2c31', 4, .0)
    p.cajao(cen + fwd * hl * .44 + Vector((0, 0, hl * .09)), eje(), (hl * .1, .012, hl * .035), '2c2c31')   # puente
    for sg in (-1, 1):                                                                                          # cejas
        p.cajao(cen + fwd * hl * .38 + lat * sg * hl * .2 + Vector((0, 0, hl * .25)), eje(), (hl * .22, .012, hl * .03), '4a2f22')
    # boina roja ladeada, mas atras para dejar ver la frente
    p.esfera(cen + Vector((0, 0, hl * .36)) - fwd * hl * .06 + lat * hl * .06, hl * .54, E['roja'], (1.0, 1.04, .52), .03, 1)
    p.tubo([cen + Vector((0, 0, hl * .27)) - fwd * hl * .03, cen + Vector((0, 0, hl * .31)) - fwd * hl * .03], [(hl * .47, hl * .5), (hl * .49, hl * .52)], E['roja2'], 10, .005)
    p.cajao(cen + fwd * hl * .47 + lat * hl * .1 + Vector((0, 0, hl * .34)), eje(), (hl * .08, .014, hl * .15), 'f4f0e8')
    # ---- insignias blancas en el pecho
    p.hueso('spine_03')
    for sg in (-1, 1):
        c0 = s3 + fwd * pec * 1.1 + lat * sg * pec * .55 + Vector((0, 0, .02))
        p.cajao(c0, eje(), (.05, .012, .014), 'f4f0e8')
        p.cajao(c0 + Vector((0, 0, -.03)) + lat * sg * .012, eje(), (.014, .012, .06), 'f4f0e8')
    # ---- correa cruzada y ametralladora al costado
    p.hueso('spine_02')
    a0 = nk - lat * pec * .5 + fwd * pec * .55 + Vector((0, 0, .02))
    a1 = pel + lat * hip * 1.0 + fwd * hip * 1.3 + Vector((0, 0, .06))
    mid = (a0 + a1) / 2 + fwd * .03
    p.tubo([a0, mid, a1], [(.022, .035)] * 3, oliva, 4, .01)
    p.cajao(mid + fwd * .01, eje(), (.04, .025, .05), 'a8a8ae')
    g0 = pel + lat * hip * .95 + fwd * hip * 1.4 + Vector((0, 0, .06))
    p.hueso('pelvis')
    ex3 = (lat, fwd, Z)
    p.cajao(g0 - lat * .1, ex3, (.34, .055, .075), '2e2e33', .95)                           # cuerpo del arma, cruzado sobre la cintura
    p.cajao(g0 - lat * .3, ex3, (.16, .026, .026), '1c1c20', 1.0)                           # cañón hacia la derecha del personaje
    p.cajao(g0 + lat * .0 + Vector((0, 0, -.1)), ex3, (.04, .04, .14), '1c1c20', .85)       # empuñadura
    p.cajao(g0 - lat * .1 + Vector((0, 0, -.12)), ex3, (.05, .04, .17), '26262a', 1.0)      # cargador
    p.cajao(g0 + lat * .17, ex3, (.14, .026, .04), '1c1c20', 1.0)                           # culata
    p.cerrar()
    return p

def guardar(nombre, E):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath='assets/humanos/Superhero_Male_FullBody.gltf')
    arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
    for o in list(bpy.data.objects):
        if o.type == 'MESH': bpy.data.objects.remove(o, do_unlink=True)
    bpy.context.view_layer.update()
    p = construir(E, nombre, arm)
    bm = p.bm
    idx = {f: i for i, f in enumerate(bm.faces)}
    cols = [p.cols.get(f, 'c0a080') for f in bm.faces]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(nombre)
    sua = getattr(p, 'suaves', set())
    for f in bm.faces: f.smooth = f in sua
    bm.to_mesh(me); bm.free()
    ca = me.color_attributes.new(name='Col', type='FLOAT_COLOR', domain='CORNER')
    for pol in me.polygons:
        c = lin(cols[pol.index])
        for li in pol.loop_indices: ca.data[li].color = (*c, 1)
    ob = bpy.data.objects.new(nombre, me); bpy.context.collection.objects.link(ob)
    grupos = {}
    for h, a, b in p.rangos:
        vg = grupos.get(h) or ob.vertex_groups.new(name=h); grupos[h] = vg; vg.add(list(range(a, b)), 1.0, 'REPLACE')
    # Todo vertice sin hueso se ata al hueso del vertice asignado mas cercano (si no, queda fijo en pose T)
    from mathutils import kdtree
    asig = {}
    for h, a, b in p.rangos:
        for i in range(a, b): asig[i] = h
    kd = kdtree.KDTree(len(asig)); ids = list(asig)
    for k, i in enumerate(ids): kd.insert(me.vertices[i].co, k)
    kd.balance(); sueltos = 0
    for v in me.vertices:
        if v.index in asig: continue
        co, k, d = kd.find(v.co); grupos[asig[ids[k]]].add([v.index], 1.0, 'REPLACE'); sueltos += 1
    print('vertices sin hueso reasignados:', sueltos)
    m = bpy.data.materials.new('vc'); m.use_nodes = True
    n = m.node_tree.nodes; at = n.new('ShaderNodeAttribute'); at.attribute_name = 'Col'
    bs = n['Principled BSDF']; m.node_tree.links.new(at.outputs['Color'], bs.inputs['Base Color']); bs.inputs['Roughness'].default_value = .9
    me.materials.append(m)
    ob.parent = arm
    ES3 = globals().get('ESCALA', 1.0); ES3 = ES3 if isinstance(ES3, tuple) else (ES3,) * 3; ES = ES3[2]; arm.scale = ES3
    md = ob.modifiers.new('Armature', 'ARMATURE'); md.object = arm
    bpy.ops.object.select_all(action='SELECT')
    ok = False
    for kw in ({'export_colors': True}, {'export_vertex_color': 'ACTIVE'}, {}):
        try:
            bpy.ops.export_scene.gltf(filepath=f'{sal}/{nombre}_rig.glb', export_format='GLB', export_animations=False, export_skins=True, **kw)
            ok = True; print('exportado', nombre, kw); break
        except TypeError as e:
            print('sin', kw, e)
    # vista previa
    sc = bpy.context.scene
    suelo = bpy.data.meshes.new('suelo'); b2 = bmesh.new(); bmesh.ops.create_grid(b2, x_segments=1, y_segments=1, size=4); b2.to_mesh(suelo); b2.free()
    so = bpy.data.objects.new('suelo', suelo); sc.collection.objects.link(so); so.location = (0, 0, -.005)
    ms = bpy.data.materials.new('s'); ms.use_nodes = True; ms.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.6, .6, .6, 1); so.data.materials.append(ms)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
    cam.location = Vector((0, -4.6, 1.1 * ES)); cam.rotation_euler = (Vector((0, 0, .95 * ES)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sol = bpy.data.objects.new('sol', bpy.data.lights.new('sol', 'SUN')); sc.collection.objects.link(sol); sol.data.energy = 3; sol.rotation_euler = (.9, -.3, -.5)
    sc.world = bpy.data.worlds.new('w'); sc.world.use_nodes = True; sc.world.node_tree.nodes['Background'].inputs[0].default_value = (.82, .84, .88, 1)
    sc.view_settings.view_transform = 'Standard'
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 16; sc.cycles.use_denoising = False
    sc.render.resolution_x, sc.render.resolution_y = 560, 760
    sc.render.filepath = f'{vis}/{nombre}.png'; bpy.ops.render.render(write_still=True)
    cam.data.lens = 50
    cam.location = Vector((CEN[0] * ES3[0], CEN[1] * ES3[1], CEN[2] * ES3[2])) + Vector((0, -1.5, .02)); cam.rotation_euler = (Vector((CEN[0] * ES3[0], CEN[1] * ES3[1], CEN[2] * ES3[2])) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.resolution_x, sc.render.resolution_y = 640, 640
    sc.render.filepath = f'{vis}/{nombre}_rostro.png'; bpy.ops.render.render(write_still=True)
    cam.data.lens = 50
    sc.render.resolution_x, sc.render.resolution_y = 560, 760
    for suf, loc in (('lado', (-4.2, 0.0, 1.1)), ('espalda', (0, 4.2, 1.1))):
        cam.location = Vector(loc); cam.rotation_euler = (Vector((0, 0, .95 * ES)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = f'{vis}/{nombre}_{suf}.png'; bpy.ops.render.render(write_still=True)


COL = dict(piel='e3b898', roja='d6193a', roja2='b01430', negro='26262b', oliva='5d6347', bota='4a4538',
           camo=['4d5e38', '6b7c4b', '2f3b25', '8c9c6c', '3e4a2e'])
ESCALA = 1.14
RADIO = .86
guardar('colectivo', COL)
