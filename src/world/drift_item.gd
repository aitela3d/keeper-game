class_name DriftItem
extends Node3D
## Предмет на волнах: качается на той же волне, что и вода, цепляется гарпуном.

var roll: Dictionary = {}
var find: Dictionary = {}
var radius: float = 0.5
var float_y: float = 0.0
var hooked: bool = false
var gone: bool = false
## Больше нуля: предмет растворяется в тумане и уходит, столько секунд назад начал.
var leaving: float = 0.0

var ocean: Ocean
var fx: Fx

var _body: Node3D
var _model: Node3D
var _raft: Array[Node] = []
var _shown: float = 0.0
var _meshes: Array[MeshInstance3D] = []
var velocity: Vector3
var _spin: float
var _phase: float
var _age: float = 0.0
var _heading: float = 0.0
var _wet: float = 0.0
var _spray: float = 0.0
var _swing: Vector2 = Vector2.ZERO
var _swing_v: Vector2 = Vector2.ZERO
var _last: Vector3
var _life_radius: float = 105.0


func setup(r: Dictionary, sea: Ocean, effects: Fx, from: Vector3, v: Vector3, life_radius: float) -> void:
	roll = r
	find = Data.finds_by_id[r["id"]]
	ocean = sea
	fx = effects
	velocity = v
	_life_radius = life_radius
	_spin = randf_range(-0.16, 0.16)
	_phase = randf() * TAU
	_heading = randf() * TAU
	position = from


func _ready() -> void:
	var wear: float = [1.0, 0.7, 0.35, 0.0][int(roll["condition"])]
	_body = Node3D.new()
	add_child(_body)
	var model: Node3D = Props.make_find(find, wear)
	_body.add_child(model)
	_model = model
	model.scale = Vector3.ONE * float(find.get("scale", 1.0))
	if find.get("lie", false):
		model.rotation.x = PI * 0.5
	elif find.get("flat", false):
		model.rotation.x = -PI * 0.5 + 0.12
	elif find.has("pose"):
		model.rotation = Props.pose(find)
	float_y = find.get("float", 0.0)
	if find.get("raft", false):
		var raft: Node3D = (load("res://assets/models/raft.glb") as PackedScene).instantiate()
		Materials.dress_item(raft, 0.5)
		_body.add_child(raft)
		_raft = raft.find_children("*", "MeshInstance3D", true, false)
		var box: AABB = _bounds(model)
		model.position.y = -box.position.y + 0.02
		# Под крупное нужен плот побольше, поворачивается он вместе с грузом.
		var wide: float = maxf(box.size.x, box.size.z)
		raft.scale = Vector3.ONE * Vector3(clampf(wide / 1.15, 0.8, 1.5), 1.0, clampf(wide / 1.15, 0.8, 1.5))
		raft.rotation.y = randf_range(-0.5, 0.5)
		float_y = 0.05
	for n: Node in _body.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(n)
	var b: AABB = _bounds(_body)
	radius = clampf(maxf(b.size.x, maxf(b.size.y, b.size.z)) * 0.5, 0.42, 1.25)
	_last = position
	_wet = 1.0
	_set_fade(1.0)


func _bounds(root: Node3D) -> AABB:
	var out: AABB = AABB()
	var first: bool = true
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		var x: Transform3D = mi.transform
		var p: Node = mi.get_parent()
		while p != root and p is Node3D:
			x = (p as Node3D).transform * x
			p = p.get_parent()
		x = root.transform * x if root != _body else x
		var bb: AABB = x * mi.mesh.get_aabb()
		out = bb if first else out.merge(bb)
		first = false
	return out


func _set_fade(v: float) -> void:
	for m: MeshInstance3D in _meshes:
		m.set_instance_shader_parameter("fade", v)
		m.set_instance_shader_parameter("wet_now", _wet)


func _process(real: float) -> void:
	var delta: float = minf(real, 0.1)
	_age += delta
	if hooked:
		return
	position += velocity * delta
	var y: float = ocean.height(position.x, position.z)
	var n: Vector3 = ocean.normal(position.x, position.z, maxf(radius, 0.6))
	position.y = lerpf(position.y, y + float_y, 1.0 - exp(-delta * 9.0)) if _age > 0.1 else y + float_y
	_heading += _spin * delta
	var sway: float = float(find.get("sway", 1.0))
	n = (n + Vector3(sin(_age * 1.3 + _phase), 0, cos(_age * 1.1 + _phase * 2.0)) * 0.07 * sway).normalized()
	var side: Vector3 = n.cross(Vector3(sin(_heading), 0, cos(_heading))).normalized()
	var target: Basis = Basis(side, n, side.cross(n)).orthonormalized()
	_body.basis = _body.basis.orthonormalized().slerp(target, 1.0 - exp(-delta * 4.0))
	var r: float = Vector2(position.x, position.z).length()
	var f: float = maxf(1.0 - _age / 3.0, smoothstep(_life_radius - 14.0, _life_radius, r))
	if leaving > 0.0:
		leaving += delta
		f = maxf(f, (leaving - 0.01) / 3.0)
		gone = gone or leaving > 3.0
	if f > 0.0 or _age < 3.2:
		_set_fade(clampf(f, 0.0, 1.0))
	if r > _life_radius and _age > 8.0:
		gone = true


func hook() -> void:
	hooked = true
	_set_fade(0.0)


## Тянется по воде: нос приподнят, за ним бурун.
func drag(p: Vector3, delta: float, speed: float, dir: Vector3) -> void:
	var move: Vector3 = p - global_position
	global_position = p
	var fwd: Vector3 = dir.normalized() if dir.length() > 0.5 else -_body.basis.z
	var up: Vector3 = (ocean.normal(p.x, p.z, 0.8) + fwd * 0.35 * speed).normalized()
	var side: Vector3 = up.cross(-fwd).normalized()
	var b: Basis = Basis(side, up, side.cross(up)).orthonormalized()
	_body.basis = _body.basis.orthonormalized().slerp(b, 1.0 - exp(-delta * 3.0))
	_spray += move.length()
	if _spray > 0.55:
		_spray = 0.0
		fx.splash(p, 0.30 + 0.25 * speed * radius, 0.35)


## Висит на тросе: качается, с него течёт вода.
func lift(p: Vector3, delta: float, _speed: float, k: float) -> void:
	var v: Vector3 = (p - _last) / maxf(delta, 0.001)
	_last = p
	global_position = p
	if k < 0.03 and _spray >= 0.0:
		_spray = -1.0
		fx.splash(p, 1.0 + radius * 0.5, 1.0)
	_swing_v += (Vector2(v.x, v.z) * 0.02 - _swing * 7.0 - _swing_v * 0.9 + Vector2(sin(_age * 2.1), cos(_age * 1.7)) * 0.6) * delta
	_swing += _swing_v * delta
	_body.rotate_y(delta * 0.8)
	var hang: Basis = Basis.from_euler(Vector3(clampf(_swing.y, -0.6, 0.6), _body.rotation.y, clampf(-_swing.x, -0.6, 0.6)))
	_body.basis = _body.basis.orthonormalized().slerp(hang, 1.0 - exp(-delta * 4.0))
	if fmod(_age, 0.09) < delta and k < 0.7:
		fx.drip(p - Vector3.UP * radius * 0.7)


func present(p: Vector3, delta: float) -> void:
	global_position = p
	_body.rotate_y(delta * 0.75)
	_wet = move_toward(_wet, 0.75, delta * 0.2)
	# Плот отстаёт, предмет поворачивается лицом.
	_shown = move_toward(_shown, 1.0, delta * 3.0)
	for m: Node in _raft:
		(m as MeshInstance3D).set_instance_shader_parameter("fade", _shown)
		(m as MeshInstance3D).visible = _shown < 0.99
	if find.has("show") or find.has("pose"):
		_model.quaternion = _model.quaternion.slerp(Quaternion.from_euler(Props.show_turn(find)), 1.0 - exp(-delta * 7.0))


func stop_tail() -> void:
	_set_fade(1.0)
