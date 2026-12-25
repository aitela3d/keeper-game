"""Простые копии тяжёлых моделей: по ним считаются только тени солнца и луны. Запуск: tools/blender/bl.sh tools/blender/shadows.py"""
import bpy, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import ROOT
# модель -> деталь: (сколько треугольников оставить, на сколько метров утопить внутрь)
WANT = {
    'station': {'tower_out': (5200, .02), 'legs': (2600, .015), 'gallery_rail': (3600, .0), 'dock': (2800, .01), 'slab': (1200, .02), 'gallery': (1500, .015), 'deck_rail': (2000, .0), 'lantern': (1400, .0)},
    'harpoon': {'drum': (1500, .006), 'cradle': (1300, .004), 'barrel': (900, .003), 'yoke': (800, .004), 'base': (600, .006)},
    'dock_gear': {'lift_mast': (900, .0), 'crane_1_boom': (700, .0), 'crane_2_motor': (700, .004)},
    'lightgun': {'barrel': (700, .002), 'drum': (600, .003)},
}
bpy.ops.wm.read_factory_settings(use_empty=True); keep = []
for f, parts in WANT.items():
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{ROOT}/assets/models/{f}.glb'); new = [o for o in bpy.data.objects if o not in old]
    for want, (tris, sink) in parts.items():
        o = next(o for o in new if o.type == 'MESH' and o.name.split('.')[0] == want); m = o.data.copy(); q = bpy.data.objects.new(f'{f}__{want}', m); bpy.context.scene.collection.objects.link(q); m.materials.clear()
        for a in list(m.attributes):
            if a.name not in ('position', '.edge_verts', '.corner_vert', '.corner_edge', 'sharp_face', 'material_index') and not a.is_internal and not a.is_required:
                try: m.attributes.remove(a)
                except RuntimeError: pass
        while m.uv_layers: m.uv_layers.remove(m.uv_layers[0])
        bpy.context.view_layer.objects.active = q; [x.select_set(False) for x in bpy.context.selected_objects]; q.select_set(True)
        w = q.modifiers.new('w', 'WELD'); w.merge_threshold = .0008; bpy.ops.object.modifier_apply(modifier='w'); m = q.data; n0 = sum(len(p.vertices) - 2 for p in m.polygons)
        d = q.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, tris / n0); bpy.ops.object.modifier_apply(modifier='d'); m = q.data
        if sink:
            N = [v.normal.copy() for v in m.vertices]
            for v, n in zip(m.vertices, N): v.co -= n * sink
        for p in m.polygons: p.use_smooth = True
        m.materials.clear(); keep.append(q); print('ТЕНЬ %-24s %6d -> %5d' % (q.name, n0, sum(len(p.vertices) - 2 for p in m.polygons)))
    for o in new: bpy.data.objects.remove(o, do_unlink=True)
[x.select_set(False) for x in bpy.context.selected_objects]; [q.select_set(True) for q in keep]
bpy.ops.export_scene.gltf(filepath=ROOT + '/assets/models/shadows.glb', export_format='GLB', use_selection=True, export_materials='NONE', export_normals=False, export_texcoords=False, export_yup=True, export_apply=False)
