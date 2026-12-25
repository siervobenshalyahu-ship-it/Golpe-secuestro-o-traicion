# Blender headless: convierte los OBJ gratuitos a GLB livianos (sin texturas, colores planos, rotores separados).
import bpy, sys, os, math, traceback, functools
print = functools.partial(print, flush=True)
from mathutils import Vector
args = sys.argv[sys.argv.index('--') + 1:]
ent, sal, vis = args
os.makedirs(sal, exist_ok=True); os.makedirs(vis, exist_ok=True)

# nombre: (obj, ancho_objetivo_m o alto, eje, triangulos_max, color_carroceria, borrar)
MOD = {
 'heli_bell':    ('heli_bell.obj', 'ancho', 10.5, 9000, (.16, .2, .11), ['tanah']),
 'heli_chopper': ('heli_chopper.obj', 'ancho', 10.0, 9000, (.17, .2, .13), []),
 'dron':         ('dron.obj', 'ancho', 1.1, 3000, (.12, .13, .14), []),
 'farola':       ('farola.obj', 'alto', 7.0, 2000, (.13, .14, .15), ['ground']),
}

def limpiar():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def importar(ruta):
    try: bpy.ops.wm.obj_import(filepath=ruta)
    except Exception: bpy.ops.import_scene.obj(filepath=ruta)

def bbox(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return mn, mx

def colorear(o, col):
    for slot in o.material_slots:
        m = slot.material
        if not m: continue
        m.use_nodes = True
        nt = m.node_tree; bs = nt.nodes.get('Principled BSDF')
        if bs is None: continue
        for l in list(bs.inputs['Base Color'].links): nt.links.remove(l)
        c = list(bs.inputs['Base Color'].default_value)[:3]
        claro = sum(c) > 1.5          # blanco / texturizado => carroceria
        oscuro = sum(c) < .2          # vidrio / negro se respeta
        bs.inputs['Base Color'].default_value = (*col, 1) if claro else ((.02, .02, .025, 1) if oscuro else (c[0] * .6 + col[0] * .4, c[1] * .6 + col[1] * .4, c[2] * .6 + col[2] * .4, 1))
        bs.inputs['Roughness'].default_value = .65
        if 'Alpha' in bs.inputs: bs.inputs['Alpha'].default_value = 1.0

def tris(o): return sum(len(p.vertices) - 2 for p in o.data.polygons)

def procesar(nombre, arch, modo, medida, maxt, col, borrar):
    limpiar()
    importar(f'{ent}/{arch}')
    for o in list(bpy.data.objects):
        if any(b in o.name for b in borrar): bpy.data.objects.remove(o, do_unlink=True)
    mallas = [o for o in bpy.data.objects if o.type == 'MESH']
    total = sum(tris(o) for o in mallas)
    print(nombre, 'mallas', [(o.name, tris(o)) for o in mallas])
    for o in mallas:
        print('malla', o.name, flush=True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        t = tris(o)
        if t > 1500 and total > maxt:
            md = o.modifiers.new('d', 'DECIMATE'); md.ratio = max(.04, min(1.0, maxt * (t / total) / t))
            bpy.ops.object.modifier_apply(modifier='d')
        colorear(o, col)
    mn, mx = bbox(mallas)
    f = medida / ((mx.x - mn.x) if modo == 'ancho' else (mx.z - mn.z))
    ctr = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
    for o in mallas:
        o.location = (o.location - ctr) * f
        o.scale = o.scale * f
    bpy.context.view_layer.update()
    # rotores: origen al centro de su caja, para poder girarlos
    for o in mallas:
        if any(k in o.name.lower() for k in ('rotor', 'baling')):
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
            bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS')
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=f'{sal}/{nombre}.glb', export_format='GLB', export_image_format='NONE', export_animations=False)
    print('EXPORTADO', nombre, sum(tris(o) for o in mallas), 'tris', [(o.name, tuple(round(v, 2) for v in o.dimensions)) for o in mallas])
    # vistas (lado y arriba)
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'; sc.display.shading.color_type = 'MATERIAL'; sc.display.shading.light = 'STUDIO'
    sc.render.resolution_x = sc.render.resolution_y = 520
    mn, mx = bbox(mallas); c = (mn + mx) / 2; d = max(mx.x - mn.x, mx.y - mn.y, mx.z - mn.z) * 1.9
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = d * .75
    for suf, off in (('lado', Vector((d, 0, 0))), ('frente', Vector((0, -d, 0))), ('arriba', Vector((0, 0, d)))):
        cam.location = c + off; cam.rotation_euler = (c - cam.location).to_track_quat('-Z', 'Y' if suf != 'arriba' else 'Y').to_euler()
        if suf != 'arriba':
            cam.rotation_euler = (c - cam.location).to_track_quat('-Z', 'Z').to_euler()
        sc.render.filepath = f'{vis}/{nombre}_{suf}.png'; bpy.ops.render.render(write_still=True)

for nombre, v in MOD.items():
    try:
        procesar(nombre, *v)
    except Exception:
        print('FALLO', nombre); traceback.print_exc()
# n
