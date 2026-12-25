"""Настройки импорта: нормали отдельно, рябь как массив кадров. Запускать до --import."""
import glob, os, re
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def write(path, importer, typ, params):
    f = path + '.import'
    old = open(f).read() if os.path.exists(f) else ''
    body = '[params]\n\n' + ''.join(f'{k}={v}\n' for k, v in params.items())
    if old and all(f'{k}={v}\n' in old for k, v in params.items()): return
    if old and f'importer="{importer}"' in old:
        for k, v in params.items():
            old = re.sub(rf'^{re.escape(k)}=.*$', f'{k}={v}', old, flags=re.M) if re.search(rf'^{re.escape(k)}=', old, re.M) else old + f'{k}={v}\n'
        open(f, 'w').write(old)
    else:
        open(f, 'w').write(f'[remap]\n\nimporter="{importer}"\ntype="{typ}"\n\n{body}')
    print('настроен', os.path.relpath(path, ROOT))
base = {'compress/mode': 2, 'mipmaps/generate': 'true', 'detect_3d/compress_to': 0}
for p in glob.glob(ROOT + '/assets/textures/surf/*_n.jpg') + glob.glob(ROOT + '/assets/models/props/*/*nor_gl*.jpg'):
    write(p, 'texture', 'CompressedTexture2D', {**base, 'compress/normal_map': 1})
write(ROOT + '/assets/textures/gen/waves.png', '2d_array_texture', 'CompressedTexture2DArray',
      {'compress/mode': 3, 'mipmaps/generate': 'true', 'slices/horizontal': 8, 'slices/vertical': 8})
for n in ('noise', 'clouds', 'streaks', 'foam'):
    write(f'{ROOT}/assets/textures/gen/{n}.png', 'texture', 'CompressedTexture2D', {**base, 'compress/mode': 3 if n in ('noise', 'clouds') else 2})
# Тела существ гнёт шейдер: упрощённые копии и отдельная сетка для глубины рвут их.
for p in glob.glob(ROOT + '/assets/models/creatures/*.glb') + glob.glob(ROOT + '/docs/secret/models/*.glb') + glob.glob(ROOT + '/assets/models/fish/*.glb'):
    write(p, 'scene', 'PackedScene', {'meshes/generate_lods': 'false', 'meshes/create_shadow_meshes': 'false', 'meshes/force_disable_compression': 'true', 'meshes/ensure_tangents': 'false'})
