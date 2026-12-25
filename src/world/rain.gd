class_name Rain
extends Node3D
## Дождь и снегопад вокруг камеры. Под крышей исчезают.

var _drops: GPUParticles3D
var _flakes: GPUParticles3D
var _was: Vector3 = Vector3.INF


func _ready() -> void:
	_drops = _make(4200, 1.0, Vector3(11, 1.0, 11), Vector2(0.013, 0.66), "rain")
	_flakes = _make(2600, 6.0, Vector3(11, 8.0, 11), Vector2(0.044, 0.044), "snowfall")
	var m: ParticleProcessMaterial = _flakes.process_material
	m.spread = 14.0
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.5
	m.turbulence_noise_scale = 5.0
	m.turbulence_influence_min = 0.03
	m.turbulence_influence_max = 0.08


func _make(amount: int, life: float, box: Vector3, size: Vector2, shader: String) -> GPUParticles3D:
	var p: GPUParticles3D = GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-24, -26, -24), Vector3(48, 46, 48))
	var m: ParticleProcessMaterial = ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = box
	m.spread = 1.6
	m.gravity = Vector3.ZERO
	p.process_material = m
	var q: QuadMesh = QuadMesh.new()
	q.size = size
	var sh: ShaderMaterial = ShaderMaterial.new()
	sh.shader = load("res://shaders/%s.gdshader" % shader)
	q.material = sh
	p.draw_pass_1 = q
	p.visible = false
	add_child(p)
	return p


func tick(cam: Vector3, wet: float, snow: float, wind: float, covered: bool) -> void:
	var tilt: Vector3 = Vector3(0.10 + 0.52 * wind, 0.0, 0.06 + 0.30 * wind)
	if tilt.distance_to(_was) > 0.01:
		_was = tilt
		_aim(_drops, tilt, 17.0 + 5.0 * wind, 21.0 + 6.0 * wind)
		# Хлопья падают медленно, ветер несёт их почти вбок.
		_aim(_flakes, tilt * 4.2, 1.1 + 1.8 * wind, 2.0 + 2.8 * wind)
	_drops.global_position = cam + Vector3.UP * 9.0 - tilt * 9.0
	_flakes.global_position = cam + Vector3.UP * 3.0 - tilt * 6.0
	_show(_drops, wet * (0.62 + 0.38 * smoothstep(0.5, 1.0, wind)), covered)
	_show(_flakes, snow, covered)


func _aim(p: GPUParticles3D, tilt: Vector3, lo: float, hi: float) -> void:
	var m: ParticleProcessMaterial = p.process_material
	m.direction = (Vector3.DOWN + tilt).normalized()
	m.initial_velocity_min = lo
	m.initial_velocity_max = hi


func _show(p: GPUParticles3D, amount: float, covered: bool) -> void:
	p.visible = amount > 0.02 and not covered
	p.amount_ratio = clampf(amount, 0.05, 1.0)
