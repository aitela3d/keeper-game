class_name Elements
extends Node3D
## Стихия: льдины и сосульки в снегопад, удары волн в шторм, зарницы с громом, брызги.

signal struck(at: Vector3, force: float)
signal thunder(at: Vector3, volume: float)
signal crack(at: Vector3)

const HALF: float = 150.0
## Где волна бьёт: четыре опоры с подветренной стороны и край причала.
const HITS: Array[Vector3] = [
	Vector3(-8.9, 0.0, 0.3), Vector3(-3.0, 0.0, -8.2), Vector3(5.4, 0.0, -2.3), Vector3(-0.4, 0.0, 6.2),
	Vector3(-17.0, 1.5, -1.4), Vector3(-17.0, 1.5, 1.3), Vector3(-13.2, 1.5, -2.4),
]

var ocean: Ocean
var fx: Fx
var atmosphere: Atmosphere
var ice: ShaderMaterial
var _floes: Array[MultiMeshInstance3D] = []
var _hang: MultiMeshInstance3D
var _was: PackedFloat32Array = PackedFloat32Array()
var _rising: Array[bool] = []
var _rest: PackedFloat32Array = PackedFloat32Array()
var _bolt: float = 9.0
var _rumble: Array[Vector2] = []
var _again: float = -1.0
var _creak: float = 7.0
var _mats: Array[ShaderMaterial] = []


func _ready() -> void:
	_was.resize(HITS.size())
	_rest.resize(HITS.size())
	_rising.resize(HITS.size())
	var rnd: RandomNumberGenerator = RandomNumberGenerator.new()
	rnd.seed = 71
	# Мелкие льдины могут подойти близко, крупные держатся поодаль, где не мешают ловле.
	for d: Array in [["floe1", 34, 1.5, 17.0], ["floe2", 24, 2.6, 20.0], ["floe3", 13, 5.2, 58.0], ["floe4", 7, 8.5, 70.0]]:
		_floes.append(_spread(d[0], d[1], d[2], d[3], rnd))
	_icicles(rnd)


func _spread(id: String, n: int, size: float, near: float, rnd: RandomNumberGenerator) -> MultiMeshInstance3D:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _mesh(id)
	mm.instance_count = n
	for i: int in n:
		var k: float = rnd.randf_range(0.75, 1.30)
		var b: Basis = Basis(Vector3.UP, rnd.randf() * TAU).scaled(Vector3(k, lerpf(k, 1.0, 0.5), k))
		mm.set_instance_transform(i, Transform3D(b, Vector3(rnd.randf_range(-HALF, HALF), 0.0, rnd.randf_range(-HALF, HALF))))
		mm.set_instance_custom_data(i, Color(rnd.randf(), rnd.randf_range(0.30, 0.42), near + size * k, 0.0))
	return _put(mm, {"size": size, "span": HALF})


func _icicles(rnd: RandomNumberGenerator) -> void:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _mesh("icicle")
	var at: PackedVector3Array = PackedVector3Array()
	var rings: Array = [[10.52, 6.42, 190, 0.75], [4.50, 23.62, 70, 0.55]]
	mm.instance_count = 260
	var i: int = 0
	for r: Array in rings:
		var a: float = 0.0
		for k: int in int(r[2]):
			# Висят гроздьями, между ними пусто.
			a += (rnd.randf_range(0.004, 0.022) if rnd.randf() < 0.86 else rnd.randf_range(0.10, 0.30)) * 10.0 / float(r[0])
			var long: float = float(r[3]) * (0.18 + 0.82 * pow(rnd.randf(), 2.2))
			var wide: float = 0.6 + 0.9 * long
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rnd.randf() * TAU).scaled(Vector3(wide, long, wide)), Vector3(sin(a) * float(r[0]), float(r[1]), -cos(a) * float(r[0]))))
			mm.set_instance_custom_data(i, Color(rnd.randf(), 0, 0, 0))
			i += 1
	at.clear()
	_hang = _put(mm, {"hang": true})


func _mesh(id: String) -> Mesh:
	var s: Node = (load("res://assets/models/ice/%s.glb" % id) as PackedScene).instantiate()
	var m: Mesh = (s.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	s.free()
	return m


func _put(mm: MultiMesh, params: Dictionary) -> MultiMeshInstance3D:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load("res://shaders/ice.gdshader")
	mat.set_shader_parameter("noise", load("res://assets/textures/gen/noise.png"))
	for k: String in params:
		mat.set_shader_parameter(k, params[k])
	_mats.append(mat)
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-HALF, -6, -HALF), Vector3(HALF * 2.0, 34, HALF * 2.0))
	n.visible = false
	add_child(n)
	return n


func tick(delta: float, dock_down: bool) -> void:
	var frozen: float = atmosphere.ice
	for n: MultiMeshInstance3D in _floes:
		n.visible = frozen > 0.01
	_hang.visible = atmosphere.cover > 0.02
	if frozen > 0.01:
		for m: ShaderMaterial in _mats:
			m.set_shader_parameter("waves", ocean.waves_now)
			m.set_shader_parameter("wave_ext", ocean.waves_ext)
			m.set_shader_parameter("amount", frozen)
		_creak -= delta
		if _creak < 0.0:
			_creak = randf_range(5.0, 14.0)
			var a: float = randf() * TAU
			crack.emit(Vector3(sin(a), 0.0, cos(a)) * randf_range(20.0, 55.0))
	if ocean.state > 1.25:
		_beat(delta, dock_down)
	_storm(delta)


## Волна доходит до опоры или причала: на самом гребне взлетают брызги.
func _beat(delta: float, dock_down: bool) -> void:
	for i: int in HITS.size():
		_rest[i] -= delta
		var p: Vector3 = HITS[i]
		var h: float = ocean.height(p.x, p.z)
		var up: bool = h > _was[i]
		if _rising[i] and not up and _rest[i] <= 0.0 and h > maxf(p.y + 0.05, 0.75):
			var deck: bool = p.y > 1.0
			if not deck or dock_down:
				_rest[i] = randf_range(1.2, 2.6)
				var force: float = clampf((h - 0.4) / 1.5, 0.3, 1.4)
				var at: Vector3 = Vector3(p.x, h + 0.1, p.z)
				fx.splash(at, 2.2 + 2.6 * force)
				struck.emit(at, force)
		_rising[i] = up
		_was[i] = h


## Далёкие зарницы: небо светлеет мягко, гром приходит с задержкой.
func _storm(delta: float) -> void:
	for i: int in range(_rumble.size() - 1, -1, -1):
		_rumble[i].x -= delta
		if _rumble[i].x <= 0.0:
			var d: Vector3 = atmosphere.flash_dir
			thunder.emit(Vector3(d.x, 0.0, d.z).normalized() * 60.0 + Vector3.UP * 20.0, _rumble[i].y)
			_rumble.remove_at(i)
	if _again > 0.0:
		_again -= delta
		if _again <= 0.0:
			atmosphere.flash = maxf(atmosphere.flash, randf_range(0.35, 0.7))
	if atmosphere.storm < 0.7:
		return
	_bolt -= delta
	if _bolt > 0.0:
		return
	_bolt = randf_range(16.0, 48.0)
	var a: float = randf() * TAU
	atmosphere.flash_dir = Vector3(sin(a), randf_range(0.10, 0.28), -cos(a)).normalized()
	atmosphere.flash = randf_range(0.6, 1.0)
	_again = randf_range(0.12, 0.30) if randf() < 0.6 else -1.0
	_rumble.append(Vector2(randf_range(1.8, 6.5), atmosphere.flash))
