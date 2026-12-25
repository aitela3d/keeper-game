extends Visitor
## Ночное существо 2. Идёт по воде, как по полу. В луче замирает.

const UP: Vector3 = Vector3.UP
var _still: float = 0.0
var _grab: float = 0.0


func _live(delta: float) -> void:
	_still = move_toward(_still, 1.0 if lit() > 0.4 and not on_deck() else 0.0, delta * 2.0)
	visit(delta, float(data["speed"]) * (1.0 - _still) * (1.0 + flinch), 0.35)
	call_out(delta, "n2_call", 8.0, 15.0)
	_grab = maxf(_grab, reach()) if phase == TAKE else move_toward(_grab, 0.0, delta * 0.3)
	var f: Vector3 = way if way != Vector3.ZERO else to_lamp()
	if phase == TAKE:
		f = Vector3(1, 0, 0.1).normalized()
	var side: Vector3 = f.cross(UP)
	var hip: Vector3 = position + UP * (ground(position) * 0.6 + 2.25 + 0.10 * sin(age * 1.3) - 0.5 * _still - 1.5 * fold + (0.0 if over_deck(position) else rise)) - f * 0.55
	var rest: PackedVector3Array = PackedVector3Array()
	var wide: float = lerpf(2.3, 1.35, smoothstep(-19.0, -16.5, position.x) if on_deck() else 0.0)
	for k: int in 6:
		var a: float = deg_to_rad([32.0, 92.0, 148.0][k % 3]) * (1.0 if k < 3 else -1.0)
		rest.append(position + f * cos(a) * wide * 1.15 + side * sin(a) * wide * (1.0 + 0.5 * fold))
	var foot: PackedVector3Array = stride(delta, rest, 0.75, 0.85, 0.42, 2)
	# Сгорбленное тело: таз, горб, тонкая шея и опущенная голова.
	var n: int = body.count(0)
	var p: PackedVector3Array = PackedVector3Array([hip])
	var step: float = body.length(0) / (n - 1)
	for i: int in n - 1:
		var u: float = (i + 0.5) / (n - 1)
		var tilt: float = 0.35 + 1.25 * smoothstep(0.35, 0.80, u) + 0.35 * smoothstep(0.8, 1.0, u) + 0.30 * _still * u + 0.35 * reach() * u + fold * (1.2 * u + 0.4 * sin(u * 9.0))
		var turn: float = 0.28 * sin(age * 0.5 + seed_k) * smoothstep(0.75, 0.95, u) + flinch_dir.dot(side) * flinch * 0.5 * u
		p.append(p[i] + (UP * cos(tilt) + f * sin(tilt) + side * turn).normalized() * step)
	body.bend(0, p, side)
	for k: int in 6:
		var s: float = 1.0 if k < 3 else -1.0
		var root: Vector3 = body.along(0, 0.04 + 0.07 * (k % 3)) + side * s * 0.22
		var knee: Vector3 = UP * 1.6 + (foot[k] - root) * Vector3(1, 0, 1) * 0.35 - UP * 3.0 * fold
		limb(1 + k, root, foot[k] + UP * 0.12, knee, side, 0.42)
	for k: int in 2:
		var s: float = 1.0 if k == 0 else -1.0
		var sh: Vector3 = body.along(0, 0.70) + side * s * 0.36 - f * 0.05
		var near: Vector3 = sh + f * 0.95 - UP * (1.15 - 0.25 * sin(age * 1.7 + k * 2.0)) + side * s * 0.05
		var to: Vector3 = near.lerp(BOX + side * s * 0.25 + UP * 0.12 * sin(age * 9.0 + k), reach() if phase == TAKE else 0.0)
		if phase == TAKE and hold < 1.6:
			to = near.lerp(body.along(0, 0.55) - f * 0.7 + side * s * 0.3, smoothstep(1.6, 0.6, hold))
		var wrist: Vector3 = limb(7 + k, sh, to, side * s * 0.8 - f * 0.4 - UP * 0.2, side, 0.45)
		var dir: Vector3 = (wrist - body.along(7 + k, 0.7)).normalized()
		fingers(9 + 3 * k, 3, wrist, (dir - UP * 0.4).normalized(), side, 0.42, 0.55)
	for k: int in 5:
		var q: Vector3 = body.along(0, [0.62, 0.50, 0.40, 0.66, 0.30][k]) - f * [0.42, 0.55, 0.50, 0.30, 0.45][k] + side * [0.05, 0.36, -0.34, -0.38, 0.12][k] + UP * 0.35
		strand(15 + k, q, (-UP - f * 0.35 + side * [0.0, 0.25, -0.25, -0.3, 0.1][k]).normalized(), side, 0.10, 1.9, k * 1.7, 0.0, 1.0 + (0.12 if _took and k == 0 else 0.0))


func _landed(i: int, at: Vector3) -> void:
	if rise > -0.8:
		if not over_deck(at):
			fx.splash(at, 0.16, 0.0)
		if i % 3 != 1:
			voiced.emit("n2_step", at, 0.35)


func focus() -> Vector3:
	return position + UP * (ground(position) + 2.0)
