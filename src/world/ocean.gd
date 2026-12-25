class_name Ocean
extends MeshInstance3D
## Море: одна сетка вокруг маяка и сумма волн. Та же сумма считается для плавающих предметов.

const G: float = 9.81
## Направление (градусы), амплитуда, длина волны, крутизна.
const WAVES: Array = [
	[0.0, 0.25, 57.0, 0.55], [23.0, 0.20, 37.0, 0.60], [-31.0, 0.17, 25.0, 0.65], [12.0, 0.145, 17.0, 0.75],
	[-52.0, 0.125, 12.3, 0.85], [41.0, 0.105, 8.9, 0.95], [-17.0, 0.082, 6.3, 1.05], [72.0, 0.055, 4.6, 1.05],
]
const WIND: Vector2 = Vector2(0.8645, 0.5026)

static var time: float = 20.0
var mat: ShaderMaterial
var state: float = 1.0
## Волны в том виде, в каком их берут шейдеры моря и льдин.
var waves_now: PackedVector4Array = PackedVector4Array()
var waves_ext: PackedVector4Array = PackedVector4Array()
var _base: PackedFloat32Array = PackedFloat32Array()
var _swell: PackedFloat32Array = PackedFloat32Array()

var _dirs: PackedVector2Array = PackedVector2Array()
var _k: PackedFloat32Array = PackedFloat32Array()
var _w: PackedFloat32Array = PackedFloat32Array()
var _a: PackedFloat32Array = PackedFloat32Array()
var _q: PackedFloat32Array = PackedFloat32Array()
var _p: PackedFloat32Array = PackedFloat32Array()
var _touches: PackedVector4Array = PackedVector4Array()


func _ready() -> void:
	mesh = _build_mesh()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/ocean.gdshader")
	mat.set_shader_parameter("ripple", load("res://assets/textures/gen/waves.png"))
	mat.set_shader_parameter("foam_tex", load("res://assets/textures/gen/foam.png"))
	mat.set_shader_parameter("noise", load("res://assets/textures/gen/noise.png"))
	mat.set_shader_parameter("slab", Station.SLAB_REFLECT)
	mat.set_shader_parameter("tower", Station.TOWER_REFLECT)
	mat.set_shader_parameter("legs", Station.LEGS)
	var main: PackedVector4Array = PackedVector4Array()
	var ext: PackedVector4Array = PackedVector4Array()
	for i: int in WAVES.size():
		var w: Array = WAVES[i]
		var d: Vector2 = WIND.rotated(deg_to_rad(w[0]))
		var k: float = TAU / float(w[2])
		_dirs.append(d)
		_k.append(k)
		_w.append(sqrt(G * k))
		_a.append(w[1])
		_base.append(w[1])
		_swell.append(clampf(1.72 - 0.33 * log(57.0 / float(w[2])) * 1.25, 0.65, 1.72))
		_q.append(w[3])
		_p.append(i * 1.913)
		main.append(Vector4(d.x, d.y, w[1], w[2]))
		ext.append(Vector4(sqrt(G * k), i * 1.913, w[3], 0.0))
	mat.set_shader_parameter("waves", main)
	mat.set_shader_parameter("wave_ext", ext)
	waves_now = main
	waves_ext = ext
	material_override = mat


## Качество воды: ocean_plain, ocean, ocean_fine. Числа волн при этом сохраняются.
func look(shader: String) -> void:
	var sh: Shader = load("res://shaders/%s.gdshader" % shader)
	if mat.shader != sh:
		mat.shader = sh


## Высота моря: 1 обычная, 0 штиль, около 1,9 шторм. Длинные волны растут быстрее коротких.
func set_state(v: float) -> void:
	if absf(v - state) < 0.0005:
		return
	state = v
	var main: PackedVector4Array = PackedVector4Array()
	for i: int in WAVES.size():
		_a[i] = _base[i] * pow(maxf(v, 0.0), _swell[i])
		main.append(Vector4(_dirs[i].x, _dirs[i].y, _a[i], WAVES[i][2]))
	waves_now = main
	mat.set_shader_parameter("waves", main)


## Общий подъём и опускание моря в редких событиях.
var lift: float = 0.0:
	set(v):
		lift = v
		mat.set_shader_parameter("lift", v)


## Тёмное тело под водой: место, направление, полуразмеры, сила.
func shadow(at: Vector2, dir: Vector2, half: Vector2, power: float) -> void:
	mat.set_shader_parameter("shadow_at", Vector4(at.x, at.y, half.x, power))
	mat.set_shader_parameter("shadow_dir", Vector3(dir.x, dir.y, half.y))


## Огни в глубине: x, z, размер, сила. Не больше двенадцати.
func lights(list: PackedVector4Array, color: Vector3) -> void:
	mat.set_shader_parameter("deep_count", list.size())
	if not list.is_empty():
		list.resize(12)
		mat.set_shader_parameter("deep", list)
		mat.set_shader_parameter("deep_color", color)


func _process(delta: float) -> void:
	time += delta
	RenderingServer.global_shader_parameter_set("wave_time", time)
	mat.set_shader_parameter("touch_count", _touches.size())
	if not _touches.is_empty():
		var t: PackedVector4Array = _touches.duplicate()
		t.resize(10)
		mat.set_shader_parameter("touches", t)
	_touches.clear()


## Тело или поплавок в воде: вокруг пена и тень. Вызывать каждый кадр.
func touch(at: Vector3, radius: float, foam: float = 0.9) -> void:
	var t: Vector4 = Vector4(at.x, at.z, radius, foam)
	if _touches.size() < 10:
		_touches.append(t)
		return
	# Мест десять: тонкое уступает толстому.
	var thin: int = 0
	for i: int in 10:
		if _touches[i].z < _touches[thin].z:
			thin = i
	if _touches[thin].z < radius:
		_touches[thin] = t


## Кольца, частые у маяка и редкие вдали.
func _build_mesh() -> ArrayMesh:
	var seg: int = 288
	var radii: PackedFloat32Array = PackedFloat32Array([0.0])
	var r: float = 0.6
	while r < 1500.0:
		radii.append(r)
		r += maxf(0.42, r * 0.0215) if r < 420.0 else r * 0.12
	var verts: PackedVector3Array = PackedVector3Array()
	var idx: PackedInt32Array = PackedInt32Array()
	for ring: int in radii.size():
		for s: int in seg:
			var a: float = TAU * (s + 0.5 * (ring % 2)) / seg
			verts.append(Vector3(cos(a) * radii[ring], 0.0, sin(a) * radii[ring]))
	for ring: int in radii.size() - 1:
		for s: int in seg:
			var s1: int = (s + 1) % seg
			var a: int = ring * seg + s
			var b: int = ring * seg + s1
			var c: int = a + seg
			var d: int = b + seg
			if ring % 2 == 0:
				idx.append_array([a, b, c, b, d, c])
			else:
				idx.append_array([a, d, c, a, b, d])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_INDEX] = idx
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = AABB(Vector3(-1600, -5, -1600), Vector3(3200, 10, 3200))
	return m


## Высота воды в точке мира.
func height(x: float, z: float) -> float:
	var p: Vector2 = Vector2(x, z)
	var o: Vector3 = Vector3.ZERO
	for step: int in 3:
		o = _offset(p)
		p = Vector2(x - o.x, z - o.z)
	return _offset(p).y + lift


func _offset(p: Vector2) -> Vector3:
	var o: Vector3 = Vector3.ZERO
	for i: int in _k.size():
		var ph: float = _k[i] * _dirs[i].dot(p) - _w[i] * time + _p[i]
		var a: float = _a[i]
		var c: float = cos(ph) * _q[i] * a
		o.x += _dirs[i].x * c
		o.z += _dirs[i].y * c
		o.y += a * sin(ph)
	return o


## Наклон поверхности на площадке размера r: предмет лежит на волне, а не дрожит на ряби.
func normal(x: float, z: float, r: float) -> Vector3:
	var hx: float = height(x + r, z) - height(x - r, z)
	var hz: float = height(x, z + r) - height(x, z - r)
	return Vector3(-hx, 2.0 * r, -hz).normalized()
