class_name Props
extends RefCounted
## Скачанные предметы в едином виде: приглушённый цвет, ржавчина, соль, мокрость.

const PATH: String = "res://assets/models/props/%s/%s.gltf"
static var _mats: Dictionary = {}
## Прочитанные модели остаются в памяти (около 20 МБ): вещь всплывает сразу, без чтения с диска посреди кадра.
static var _scenes: Dictionary = {}


static func scene(path: String) -> Node3D:
	if not _scenes.has(path):
		_scenes[path] = load(path)
	return (_scenes[path] as PackedScene).instantiate()


## wear: 0 как новая, 1 совсем ржавая.
static func make(id: String, wear: float, dim: float = 1.0) -> Node3D:
	var root: Node3D = scene(PATH % [id, id])
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		for i: int in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, _material(mi.mesh.surface_get_material(i), wear, dim))
	return root


## Модель находки в общем виде, откуда бы она ни была.
static func make_find(f: Dictionary, wear: float) -> Node3D:
	var path: String = Data.model_path(f)
	if path.ends_with(".gltf"):
		return make(f["model"], wear)
	var root: Node3D = scene(path)
	Materials.dress_item(root, wear)
	return root


## Как предмет лежит: поворот модели в градусах.
static func pose(f: Dictionary) -> Vector3:
	var a: Array = f.get("pose", [0, 0, 0])
	return Vector3(deg_to_rad(a[0]), deg_to_rad(a[1]), deg_to_rad(a[2]))


## Как предмет показывают вблизи и на полке.
static func show_turn(f: Dictionary) -> Vector3:
	if f.has("show"):
		return Vector3(deg_to_rad(f["show"][0]), deg_to_rad(f["show"][1]), deg_to_rad(f["show"][2]))
	if f.has("pose") and f["model"] != "helm":
		return pose(f)
	return Vector3(tilt(f), 0.0, 0.0)


## Плоская рыба на показе повёрнута спиной к зрителю.
static func tilt(f: Dictionary) -> float:
	return 1.15 if f.get("tilt", false) else 0.0


## Во сколько раз увеличить модель, чтобы она стала настоящего размера. Рыба растёт с весом.
static func size_of(f: Dictionary, kg: float) -> float:
	if f.has("long"):
		return float(f["long"]) * pow(kg / float(f["kg"][1]), 1.0 / 3.0)
	return float(f.get("scale", 1.0))


## Размер всего, что внутри узла, в его координатах.
static func bounds(root: Node3D) -> AABB:
	var out: AABB = AABB()
	var first: bool = true
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var x: Transform3D = Transform3D.IDENTITY
		var p: Node = n
		while p != root and p is Node3D:
			x = (p as Node3D).transform * x
			p = p.get_parent()
		var bb: AABB = x * (n as MeshInstance3D).mesh.get_aabb()
		out = bb if first else out.merge(bb)
		first = false
	return out


static func _material(src: Material, wear: float, dim: float) -> Material:
	var step: float = snappedf(wear, 0.25)
	var key: String = "%d_%.2f_%.2f" % [src.get_instance_id(), step, dim]
	if _mats.has(key):
		return _mats[key]
	var b: BaseMaterial3D = src as BaseMaterial3D
	if b == null or b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		_mats[key] = Materials.get_mat("glass")
		return _mats[key]
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/prop.gdshader")
	m.set_shader_parameter("alb", b.albedo_texture)
	m.set_shader_parameter("nor", b.normal_texture)
	m.set_shader_parameter("arm", b.roughness_texture if b.roughness_texture else b.metallic_texture)
	m.set_shader_parameter("has_arm", 1.0 if b.roughness_texture else 0.0)
	m.set_shader_parameter("color", Vector3(b.albedo_color.r, b.albedo_color.g, b.albedo_color.b) * dim)
	m.set_shader_parameter("rust_tex", load(Materials.SURF + "rust_coarse_01_d.jpg"))
	m.set_shader_parameter("noise", load("res://assets/textures/gen/noise.png"))
	m.set_shader_parameter("wear", step)
	_mats[key] = m
	return m
