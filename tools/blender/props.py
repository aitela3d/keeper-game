"""Единая обработка скачанных предметов: props.py имя...
Масштаб, центр, упрощение, единый набор карт. Результат: assets/models/props/<имя>/."""
import bpy, sys, os, json, math
from mathutils import Matrix, Vector
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CFG = json.load(open(ROOT + '/tools/assets/props.json'))
names = sys.argv[sys.argv.index('--') + 1:]

def process(slug):
    c = CFG[slug]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f'{ROOT}/raw/models/{slug}/{slug}.gltf')
    keep = c.get('keep')
    obs = [o for o in bpy.data.objects if o.type == 'MESH']
    if keep:
        obs = [o for o in obs if any(k in o.name for k in keep)]
    if not obs:
        raise RuntimeError(slug + ': нет сеток, есть ' + str([o.name for o in bpy.data.objects]))
    for o in list(bpy.data.objects):
        o.select_set(o in obs)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.make_single_user(object=True, obdata=True)
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(obs) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    for o in list(bpy.data.objects):
        if o != ob:
            bpy.data.objects.remove(o)
    me = ob.data
    r = c.get('rot', [0, 0, 0])
    me.transform(Matrix.Rotation(math.radians(r[2]), 4, 'Z') @ Matrix.Rotation(math.radians(r[1]), 4, 'Y') @ Matrix.Rotation(math.radians(r[0]), 4, 'X'))
    lo = Vector([min(v.co[i] for v in me.vertices) for i in range(3)])
    hi = Vector([max(v.co[i] for v in me.vertices) for i in range(3)])
    mid = (lo + hi) / 2
    if c.get('origin', 'center') == 'base':
        mid.z = lo.z
    k = c.get('scale', 1.0)
    me.transform(Matrix.Scale(k, 4) @ Matrix.Translation(-mid))
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    if tris > c['tris']:
        m = ob.modifiers.new('d', 'DECIMATE'); m.ratio = c['tris'] / tris
        bpy.ops.object.modifier_apply(modifier='d')
    ob.name = me.name = slug
    out = f'{ROOT}/assets/models/props/{slug}'
    os.makedirs(out, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=f'{out}/{slug}.gltf', export_format='GLTF_SEPARATE', export_image_format='JPEG',
                              export_jpeg_quality=92, export_yup=True, export_tangents=True, export_animations=False)
    print('PROP', slug, 'треугольников', sum(len(p.vertices) - 2 for p in me.polygons), 'материалов', len(me.materials),
          'размер', [round(x * k, 2) for x in (hi - lo)])

for n in names:
    process(n)
