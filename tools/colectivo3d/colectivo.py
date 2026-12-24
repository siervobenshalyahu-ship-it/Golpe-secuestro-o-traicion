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
            u = d.cross(up).normalized(); w = d.cross(u).normalized(); ra, rb = radios[i]; f = []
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
    hip, cin, pec = W * .44, W * .40, W * .55
    pel, s1, s2, s3, nk = H('pelvis'), H('spine_01'), H('spine_02'), H('spine_03'), H('neck_01')
    def eje(): return (lat, fwd, Z)
    # ---- pantalon camuflado en la cadera y chaqueta roja encima
    p.hueso('pelvis')
    p.tubo([pel + Vector((0, 0, -.12)), pel + Vector((0, 0, .0))], [(hip * .78, hip * 1.0), (hip * 1.0, hip * 1.12)], camo, 8, .015)
    p.tubo([pel + Vector((0, 0, -.03)), s1], [(hip * 1.08, hip * 1.2), (cin * 1.1, cin * 1.2)], roja, 8, .02)
    p.hueso('spine_01'); p.tubo([s1, s2], [(cin * 1.1, cin * 1.2), (cin * 1.12, cin * 1.2)], roja, 8, .02)
    p.hueso('spine_02'); p.tubo([s2, s3], [(cin * 1.12, cin * 1.2), (pec * 1.05, pec * 1.2)], roja, 8, .02)
    p.hueso('spine_03'); p.tubo([s3, nk], [(pec * 1.05, pec * 1.2), (pec * .7, pec * .82)], roja, 8, .02)
    # cuello alto de la chaqueta
    p.hueso('neck_01'); p.tubo([nk + Vector((0, 0, -.04)), nk + Vector((0, 0, .075))], [(.1, .105), (.095, .1)], roja, 8, .015)
    p.tubo([nk + Vector((0, 0, .0)), H('Head') + Vector((0, 0, -.02))], [(.05, .05), (.045, .045)], piel, 6, .01)
    # ---- hombros, brazos y manos
    for l, sg in (('l', 1), ('r', -1)):
        ua, la, ha = H('upperarm_' + l), H('lowerarm_' + l), H('hand_' + l)
        p.hueso('clavicle_' + l); p.tubo([nk + lat * sg * .02, ua], [(pec * .42, pec * .42), (pec * .4, pec * .4)], roja, 6, .02)
        p.hueso('upperarm_' + l); p.tubo([ua - (la - ua) * .05, la], [(.088, .088), (.075, .075)], roja, 8, .02)
        p.cajao(ua + Vector((0, 0, .075)), eje(), (.12, .14, .02), negro)           # hombrera negra
        p.hueso('lowerarm_' + l); p.tubo([la, la + (ha - la) * .86], [(.072, .072), (.064, .064)], roja, 8, .02)
        p.tubo([la + (ha - la) * .84, ha - (ha - la) * .02], [(.046, .046), (.044, .044)], piel, 6, .01)   # muñeca
        p.tubo([ha - (ha - la) * .1, ha + (ha - la) * .05], [(.057, .057), (.056, .056)], negro, 6, .01)   # pulsera del guante
        p.hueso('hand_' + l)
        ex = ejes_hueso(ha, T('hand_' + l), fwd)
        largo = (T('hand_' + l) - ha).length
        p.cajao(ha + (T('hand_' + l) - ha) * .5, ex, (.075, .05, largo * 1.5), negro, .85)
        # pulgar
        p.cajao(ha + ex[0] * .045 * -sg + ex[1] * .02 + ex[2] * largo * .35, ex, (.025, .03, largo * .7), negro, .8)
    # ---- piernas: camuflado, rodilleras y botas
    for l, sg in (('l', 1), ('r', -1)):
        th, ca, fo, ba = H('thigh_' + l), H('calf_' + l), H('foot_' + l), H('ball_' + l)
        p.hueso('thigh_' + l); p.tubo([th + Vector((0, 0, .02)), ca], [(.115, .115), (.092, .092)], camo, 8, .02)
        p.cajao(th + (ca - th) * .5 + lat * sg * .1 + fwd * .0, eje(), (.05, .1, .17), camo, .9)             # bolsillo cargo
        p.cajao(th + (ca - th) * .55 + lat * sg * .1 + fwd * .0, eje(), (.055, .105, .02), oliva, 1.0)      # solapa
        p.hueso('calf_' + l); p.tubo([ca, fo + Vector((0, 0, .1))], [(.092, .092), (.07, .07)], camo, 8, .02)
        p.cajao(ca + fwd * .085 + Vector((0, 0, .02)), eje(), (.16, .06, .2), negro, .9)                   # rodillera
        # caña de la bota
        p.tubo([fo + Vector((0, 0, .17)), fo + Vector((0, 0, -.0))], [(.072, .075), (.08, .085)], E['bota'], 8, .015)
        p.hueso('foot_' + l)
        p.cajao((fo + ba) / 2 + Vector((0, 0, .015)), ejes_hueso(fo, ba, fwd), (.115, .25, (ba - fo).length + .08), E['bota'], .85)
        p.cajao((fo + ba) / 2 + Vector((0, 0, -.02)), ejes_hueso(fo, ba, fwd), (.12, .26, .03), negro, 1.0)  # suela
        p.cajao(fo + (ba - fo) * -.12 + Vector((0, 0, .07)), EJES, (.105, .1, .14), E['bota'], 1.0)
    # ---- cinturon, bolsitas y pistolera
    p.hueso('spine_01'); p.tubo([s1 + Vector((0, 0, -.1)), s1 + Vector((0, 0, -.04))], [(cin * 1.16, cin * 1.26)] * 2, negro, 8, .01)
    p.cajao(pel - lat * hip * 1.2 + fwd * .03 + Vector((0, 0, .03)), eje(), (.07, .1, .13), oliva, .9)       # bolsita en la cadera derecha
    p.hueso('thigh_r')
    mu = H('thigh_r') + (H('calf_r') - H('thigh_r')) * .25 - lat * .12
    p.cajao(mu, eje(), (.05, .1, .2), negro, .9)                                                             # pistolera en el muslo
    p.tubo([mu + lat * .0 + Vector((0, 0, .1)), mu + Vector((0, 0, .1)) + lat * .12], [(.02, .02)] * 2, negro, 4, .01)
    p.tubo([H('thigh_r') + (H('calf_r') - H('thigh_r')) * .5 + Vector((0, 0, 0)), H('thigh_r') + (H('calf_r') - H('thigh_r')) * .5 + Vector((0, 0, .03))], [(.12, .12), (.12, .12)], negro, 8, .01)  # correa
    # ---- cabeza: piel, orejas, nariz, lentes y boina
    hd, ht = H('Head'), T('Head'); hl = .25; cen = hd + Vector((0, 0, .06))
    p.hueso('Head'); p.esfera(cen, hl * .46, piel, (.88, .95, 1.06), .03, 1)
    p.cajao(cen + fwd * hl * .5 + Vector((0, 0, -hl * .06)), eje(), (hl * .1, hl * .16, hl * .26), piel, .5)  # nariz
    p.cajao(cen + fwd * hl * .4 + Vector((0, 0, -hl * .26)), eje(), (hl * .3, .015, hl * .05), '7a4a3c')       # boca
    for sg in (-1, 1):
        p.esfera(cen + lat * sg * hl * .4 + Vector((0, 0, -hl * .02)), hl * .09, piel, (.5, 1, 1.2), .05, 0)     # orejas
    p.cajao(cen + fwd * hl * .38 + Vector((0, 0, hl * .06)), eje(), (hl * .74, .03, hl * .17), '0c0c0e', .95)    # lentes oscuros
    for sg in (-1, 1):
        p.cajao(cen + fwd * hl * .2 + lat * sg * hl * .4 + Vector((0, 0, hl * .1)), eje(), (.012, hl * .4, .012), '0c0c0e')
    p.cajao(cen + fwd * hl * .3 + Vector((0, 0, hl * .2)), eje(), (hl * .4, .02, hl * .03), '4a2f22')            # cejas
    # boina roja ladeada con insignia blanca
    p.esfera(cen + Vector((0, 0, hl * .32)) + lat * hl * .06, hl * .6, E['roja'], (1.0, 1.02, .5), .04, 1)
    p.tubo([cen + Vector((0, 0, hl * .2)) - lat * hl * .0, cen + Vector((0, 0, hl * .24))], [(hl * .5, hl * .52), (hl * .52, hl * .54)], E['roja2'], 10, .01)
    p.cajao(cen + fwd * hl * .52 + lat * hl * .02 + Vector((0, 0, hl * .28)), eje(), (hl * .08, .015, hl * .16), 'f4f0e8')
    # ---- insignias blancas en el pecho
    p.hueso('spine_03')
    for sg in (-1, 1):
        c0 = s3 + fwd * pec * 1.2 + lat * sg * pec * .55 + Vector((0, 0, .02))
        p.cajao(c0, eje(), (.05, .012, .014), 'f4f0e8')
        p.cajao(c0 + Vector((0, 0, -.03)) + lat * sg * .012, eje(), (.014, .012, .06), 'f4f0e8')
    # ---- correa cruzada y ametralladora al costado
    p.hueso('spine_02')
    a0 = nk - lat * pec * .5 + fwd * pec * .55 + Vector((0, 0, .02))
    a1 = pel + lat * hip * 1.0 + fwd * hip * 1.0 + Vector((0, 0, .06))
    mid = (a0 + a1) / 2 + fwd * .03
    p.tubo([a0, mid, a1], [(.022, .035)] * 3, oliva, 4, .01)
    p.cajao(mid + fwd * .01, eje(), (.04, .025, .05), 'a8a8ae')
    g0 = a1 + fwd * .02
    p.hueso('pelvis')
    p.cajao(g0 + fwd * .1, (lat, fwd, Z), (.05, .36, .07), '2e2e33', 1.0)                  # cuerpo del arma
    p.cajao(g0 + fwd * .3, (lat, fwd, Z), (.025, .16, .025), '1c1c20', 1.0)                # cañón
    p.cajao(g0 + fwd * .04 + Vector((0, 0, -.1)), (lat, fwd, Z), (.04, .05, .14), '1c1c20', .8)   # empuñadura
    p.cajao(g0 + fwd * .13 + Vector((0, 0, -.12)), (lat, fwd, Z), (.035, .05, .17), '26262a', 1.0) # cargador
    p.cajao(g0 - fwd * .12 + Vector((0, 0, .02)), (lat, fwd, Z), (.025, .12, .04), '1c1c20', 1.0)  # culata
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
    for h, a, b in p.rangos:
        vg = ob.vertex_groups.new(name=h); vg.add(list(range(a, b)), 1.0, 'REPLACE')
    m = bpy.data.materials.new('vc'); m.use_nodes = True
    n = m.node_tree.nodes; at = n.new('ShaderNodeAttribute'); at.attribute_name = 'Col'
    bs = n['Principled BSDF']; m.node_tree.links.new(at.outputs['Color'], bs.inputs['Base Color']); bs.inputs['Roughness'].default_value = .9
    me.materials.append(m)
    ob.parent = arm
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
    cam.location = Vector((0, -4.2, 1.1)); cam.rotation_euler = (Vector((0, 0, .95)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sol = bpy.data.objects.new('sol', bpy.data.lights.new('sol', 'SUN')); sc.collection.objects.link(sol); sol.data.energy = 3; sol.rotation_euler = (.9, -.3, -.5)
    sc.world = bpy.data.worlds.new('w'); sc.world.use_nodes = True; sc.world.node_tree.nodes['Background'].inputs[0].default_value = (.82, .84, .88, 1)
    sc.view_settings.view_transform = 'Standard'
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 16; sc.cycles.use_denoising = False
    sc.render.resolution_x, sc.render.resolution_y = 420, 560
    sc.render.filepath = f'{vis}/{nombre}.png'; bpy.ops.render.render(write_still=True)
    for suf, loc in (('lado', (-3.6, -2.0, 1.3)), ('espalda', (0, 4.2, 1.1))):
        cam.location = Vector(loc); cam.rotation_euler = (Vector((0, 0, .95)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = f'{vis}/{nombre}_{suf}.png'; bpy.ops.render.render(write_still=True)


COL = dict(piel='e3b898', roja='d6193a', roja2='b01430', negro='26262b', oliva='5d6347', bota='4a4538',
           camo=['4d5e38', '6b7c4b', '2f3b25', '8c9c6c', '3e4a2e'])
guardar('colectivo', COL)
