extends Node3D
## Второй маяк на горизонте: силуэт в тумане, лампа и луч.

const AZ: float = -38.0
const DIST: float = 300.0
## 0 не виден, 1 виден ясно.
var clear: float = 0.0
var lit: float = 0.0
## Куда светит: угол относительно направления на нас. 0: прямо сюда.
var turn: float = 0.0
var reach: float = 145.0
var _mat: ShaderMaterial
var _beam: MeshInstance3D
var _back: MeshInstance3D
var glow: float = 0.0
var _beam_mat: ShaderMaterial


func _ready() -> void:
	var a: float = deg_to_rad(AZ)
	position = Vector3(sin(a), 0, -cos(a)) * DIST
	rotation.y = 2.1
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://docs/secret/src/far.gdshader")
	var src: Node = (load("res://assets/models/shadows.glb") as PackedScene).instantiate()
	for n: Node in src.find_children("station__*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = MeshInstance3D.new()
		m.mesh = (n as MeshInstance3D).mesh
		m.material_override = _mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	src.free()
	_beam = MeshInstance3D.new()
	var c: CylinderMesh = CylinderMesh.new()
	c.height = 1.0
	c.bottom_radius = 0.9
	c.top_radius = 29.0
	c.radial_segments = 24
	c.rings = 1
	_beam.mesh = c
	_beam.top_level = true
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = load("res://shaders/beam.gdshader")
	_beam_mat.set_shader_parameter("noise", load("res://assets/textures/gen/clouds.png"))
	_beam_mat.set_shader_parameter("far_clip", 900.0)
	_beam.material_override = _beam_mat
	_beam.custom_aabb = AABB(Vector3(-40, -1, -40), Vector3(80, 2, 80))
	add_child(_beam)
	# Светлый туман за спиной второго маяка: на нём читается силуэт.
	_back = MeshInstance3D.new()
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2.ONE * 420.0
	_back.mesh = q
	_back.top_level = true
	_back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m2: ShaderMaterial = ShaderMaterial.new()
	m2.shader = load("res://shaders/far_light.gdshader")
	m2.set_shader_parameter("noise", load("res://assets/textures/gen/noise.png"))
	m2.set_shader_parameter("color", Vector3(0.42, 0.52, 0.66))
	m2.set_shader_parameter("core", 0.0)
	_back.material_override = m2
	add_child(_back)
	visible = false


func lamp_at() -> Vector3:
	return position + Vector3.UP * 26.6


func tick() -> void:
	visible = clear > 0.01
	if not visible:
		return
	_mat.set_shader_parameter("clear", clear)
	_back.position = position * 1.12 + Vector3.UP * 10.0
	_back.visible = glow > 0.01
	(_back.material_override as ShaderMaterial).set_shader_parameter("power", glow * clear)
	_beam.visible = lit * clear > 0.02
	if _beam.visible:
		var to: Vector3 = (Vector3(0, 21.0, 0) - lamp_at()).normalized().rotated(Vector3.UP, turn)
		var b: Basis = Basis.looking_at(to, Vector3.UP)
		_beam.global_transform = Transform3D(b * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(reach / 150.0, reach, reach / 150.0)), lamp_at() + to * reach * 0.5)
		_beam_mat.set_shader_parameter("origin", lamp_at())
		_beam_mat.set_shader_parameter("dir", to)
		_beam_mat.set_shader_parameter("reach", reach)
		_beam_mat.set_shader_parameter("strength", lit * clear * 1.5)
		_beam_mat.set_shader_parameter("extinction", 0.007)
