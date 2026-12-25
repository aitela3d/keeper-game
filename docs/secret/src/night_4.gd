extends Creature
## Ночное существо 4. Стоит далеко и водит своим огнём, как маяк. Когда луч на нём, огонь гаснет.

const UP: Vector3 = Vector3.UP
var _spot: SpotLight3D
var _halo: OmniLight3D
var _turn: float = 0.0
var _burn: float = 0.0
var _dark: float = 0.0


func _ready() -> void:
	super._ready()
	_spot = SpotLight3D.new()
	_spot.spot_range = 46.0
	_spot.spot_angle = 9.0
	_spot.spot_attenuation = 0.6
	_spot.light_cull_mask = 1
	_spot.light_volumetric_fog_energy = 1.6
	_halo = OmniLight3D.new()
	_halo.omni_range = 9.0
	_halo.light_cull_mask = 1
	_halo.light_volumetric_fog_energy = 1.2
	for l: Light3D in [_spot, _halo]:
		l.light_color = Color("#ffc07a")
		l.top_level = true
		add_child(l)


func _live(delta: float) -> void:
	surface(delta, 0.22, 0.6, 14.0)
	_turn = wrapf(_turn - delta * TAU / 13.0, -PI, PI)
	if lit() > 0.35 or flinch > 0.5:
		_dark = 3.5
	_dark -= delta
	_burn = move_toward(_burn, 1.0 if _dark < 0.0 and rise > -2.0 and not leaving else 0.0, delta * (0.6 if _dark < 0.0 else 3.0))
	var pace: float = float(data["speed"]) * (0.35 if _dark > 0.0 else 1.0)
	cruise(delta, pace, 0.12)
	call_out(delta, "n4_call", 11.0, 19.0, 9.0)
	var side: Vector3 = way.cross(UP)
	var rest: PackedVector3Array = PackedVector3Array()
	for k: int in 3:
		var a: float = TAU * k / 3.0 + 0.3
		rest.append(position + way * cos(a) * (2.6 + fold * 2.0) + side * sin(a) * (2.6 + fold * 2.0))
	var foot: PackedVector3Array = stride(delta, rest, 1.0, 1.7, 1.15, 1)
	var hip: Vector3 = (foot[0] + foot[1] + foot[2]) / 3.0
	hip = Vector3(hip.x, sea(position) * 0.4 + rise + 5.3 - 4.0 * fold, hip.z)
	var n: int = body.count(0)
	var p: PackedVector3Array = PackedVector3Array([hip])
	var step: float = body.length(0) / (n - 1)
	for i: int in n - 1:
		var f: float = (i + 0.5) / (n - 1)
		var x: float = 0.10 * sin(age * 0.5 - f * 2.0) + flinch_dir.dot(side) * flinch * 0.5 * f + fold * sin(f * 5.0)
		var z: float = 0.08 * sin(age * 0.37 - f * 1.6 + 1.0) - 0.20 * smoothstep(0.1, 0.5, f) + 0.45 * smoothstep(0.6, 1.0, f) + flinch_dir.dot(way) * flinch * 0.5 * f + fold * 1.8 * f
		p.append(p[i] + (UP + side * x + way * z).normalized() * step)
	body.bend(0, p, side)
	var top: Vector3 = body.point(0, n - 1)
	var up: Vector3 = (top - body.point(0, n - 3)).normalized().lerp(UP, 0.5).normalized()
	var out: Vector3 = Vector3(sin(_turn), 0, -cos(_turn))
	var q: PackedVector3Array = PackedVector3Array()
	for i: int in 4:
		q.append(top - up * 0.05 + up * body.length(1) * i / 3.0)
	body.bend(1, q, out.cross(up).normalized())
	for k: int in 3:
		var root: Vector3 = hip + UP * 0.25 + (rest[k] - position).normalized() * 0.16
		limb(2 + k, root, foot[k] + UP * rise, (rest[k] - position).normalized() + UP * 0.9, side, 0.45)
	for k: int in 10:
		var a: float = TAU * k / 10.0
		var r: Vector3 = side * cos(a) + way * sin(a)
		strand(5 + k, body.along(0, 0.10 + 0.03 * (k % 3)) + r * 0.24, (-UP + r * 0.16).normalized(), r.cross(UP), 0.16, 0.8, k * 2.1)
	# Свой луч ходит по кругу. Когда он смотрит на маяк, огонь слепит.
	var cage: Vector3 = body.along(1, 0.5)
	var facing: float = pow(maxf(0.0, out.dot(to_lamp())), 14.0)
	var flick: float = 1.0 - 0.18 * maxf(0.0, sin(age * 13.0) * sin(age * 3.7))
	body.paint("glow_k", _burn * flick * (1.8 + 7.0 * facing) * (1.0 - fold))
	_halo.global_position = cage
	_halo.light_energy = 1.5 * _burn * flick
	_halo.visible = _burn > 0.01
	_spot.visible = _burn > 0.01
	_spot.light_energy = 30.0 * _burn * flick
	_spot.look_at_from_position(cage, cage + out * 10.0 - UP * 1.6, UP)


func focus() -> Vector3:
	return position + UP * 6.0
