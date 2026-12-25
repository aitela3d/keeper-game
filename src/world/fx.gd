class_name Fx
extends Node3D
## Брызги, капли, дым, чернила. Частицы берутся из запаса и не создаются на ходу.

var _splash: Array[GPUParticles3D] = []
var _mist: Array[GPUParticles3D] = []
var _drips: Array[GPUParticles3D] = []
var _smoke: Array[GPUParticles3D] = []
var _ink: Array[GPUParticles3D] = []
var _next: Dictionary = {}


func _ready() -> void:
	for i: int in 7:
		_splash.append(_make(46, 1.15, 0.0, "drop"))
		_mist.append(_make(14, 1.7, 1.0, "mist"))
	for i: int in 5:
		_drips.append(_make(5, 0.9, 0.0, "drip"))
	for i: int in 2:
		_smoke.append(_make(26, 2.6, 0.0, "smoke"))
		_ink.append(_make(34, 3.6, 0.0, "ink"))


func _make(amount: int, life: float, _r: float, kind: String) -> GPUParticles3D:
	var p: GPUParticles3D = GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.92 if kind != "smoke" else 0.75
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-9, -5, -9), Vector3(18, 16, 18))
	var m: ParticleProcessMaterial = ParticleProcessMaterial.new()
	var q: QuadMesh = QuadMesh.new()
	var sh: ShaderMaterial = ShaderMaterial.new()
	sh.shader = load("res://shaders/spray.gdshader")
	sh.set_shader_parameter("noise", load("res://assets/textures/gen/noise.png"))
	m.direction = Vector3.UP
	match kind:
		"drop":
			m.spread = 34.0
			m.initial_velocity_min = 2.2
			m.initial_velocity_max = 6.4
			m.gravity = Vector3(0, -9.8, 0)
			m.scale_min = 0.35
			m.scale_max = 1.15
			m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			m.emission_sphere_radius = 0.28
			m.damping_min = 0.4
			m.damping_max = 1.2
			q.size = Vector2(0.16, 0.16)
			sh.set_shader_parameter("mode", 0)
			sh.set_shader_parameter("strength", 0.85)
		"mist":
			m.spread = 60.0
			m.initial_velocity_min = 0.6
			m.initial_velocity_max = 2.0
			m.gravity = Vector3(0.8, -0.5, 0.4)
			m.scale_min = 0.7
			m.scale_max = 1.8
			m.scale_curve = _grow()
			m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			m.emission_sphere_radius = 0.4
			q.size = Vector2(1.3, 1.3)
			sh.set_shader_parameter("mode", 1)
			sh.set_shader_parameter("strength", 0.30)
		"drip":
			m.spread = 8.0
			m.direction = Vector3.DOWN
			m.initial_velocity_min = 0.2
			m.initial_velocity_max = 0.8
			m.gravity = Vector3(0, -9.8, 0)
			m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			m.emission_sphere_radius = 0.3
			q.size = Vector2(0.035, 0.12)
			sh.set_shader_parameter("mode", 0)
			sh.set_shader_parameter("strength", 0.8)
		"smoke":
			m.spread = 13.0
			m.direction = Vector3.FORWARD
			m.initial_velocity_min = 1.5
			m.initial_velocity_max = 9.0
			m.damping_min = 4.0
			m.damping_max = 7.0
			m.gravity = Vector3(1.1, 0.35, 0.6)
			m.scale_min = 0.5
			m.scale_max = 1.3
			m.scale_curve = _grow()
			q.size = Vector2(0.75, 0.75)
			sh.set_shader_parameter("mode", 1)
			sh.set_shader_parameter("strength", 0.26)
			sh.set_shader_parameter("tint", Vector3(0.82, 0.80, 0.76))
		"ink":
			m.spread = 75.0
			m.initial_velocity_min = 0.8
			m.initial_velocity_max = 3.6
			m.damping_min = 1.5
			m.damping_max = 3.0
			m.gravity = Vector3(0, -1.6, 0)
			m.scale_min = 0.6
			m.scale_max = 1.9
			m.scale_curve = _grow()
			m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			m.emission_sphere_radius = 0.5
			q.size = Vector2(1.2, 1.2)
			sh.set_shader_parameter("mode", 2)
			sh.set_shader_parameter("strength", 0.62)
	m.angle_min = -180.0
	m.angle_max = 180.0
	if kind == "drip":
		m.angle_min = 0.0
		m.angle_max = 0.0
	q.material = sh
	p.process_material = m
	p.draw_pass_1 = q
	add_child(p)
	return p


func _grow() -> CurveTexture:
	var c: Curve = Curve.new()
	c.add_point(Vector2(0, 0.35))
	c.add_point(Vector2(1, 1.0))
	var t: CurveTexture = CurveTexture.new()
	t.curve = c
	return t


func _take(pool: Array[GPUParticles3D], id: String) -> GPUParticles3D:
	var i: int = _next.get(id, 0)
	_next[id] = (i + 1) % pool.size()
	return pool[i]


func splash(at: Vector3, size: float, mist: float = 1.0) -> void:
	var s: GPUParticles3D = _take(_splash, "splash")
	s.global_position = at
	s.scale = Vector3.ONE * size
	s.restart()
	if mist > 0.5:
		var m: GPUParticles3D = _take(_mist, "mist")
		m.global_position = at + Vector3.UP * 0.3
		m.scale = Vector3.ONE * size
		m.restart()


func drip(at: Vector3) -> void:
	var d: GPUParticles3D = _take(_drips, "drip")
	d.global_position = at
	d.restart()


func smoke(at: Vector3, dir: Vector3) -> void:
	var s: GPUParticles3D = _take(_smoke, "smoke")
	s.look_at_from_position(at, at + dir, Vector3.UP if absf(dir.normalized().y) < 0.98 else Vector3.RIGHT)
	s.restart()


func ink(at: Vector3, size: float) -> void:
	var s: GPUParticles3D = _take(_ink, "ink")
	s.global_position = at
	s.scale = Vector3.ONE * size
	s.restart()
