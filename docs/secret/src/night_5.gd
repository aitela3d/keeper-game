extends Visitor
## Ночное существо 5. Складывается и раскладывается. В луче ложится плашмя.

const UP: Vector3 = Vector3.UP
const LINKS: int = 8
var _a: Vector3
var _b: Vector3
var _move: int = 0
var _t: float = 1.0
var _was: Vector3
var _to: Vector3
var _flat_k: float = 0.0
var _joint: PackedVector3Array = PackedVector3Array()


func _live(delta: float) -> void:
	_flat_k = move_toward(_flat_k, 1.0 if lit() > 0.4 and not on_deck() else 0.0, delta * 1.2)
	visit(delta, float(data["speed"]) * (1.0 - 0.9 * _flat_k) * (1.0 + flinch), 0.4)
	if call_out(delta, "n5_call", 9.0, 16.0):
		pass
	var link: float = body.length(0)
	if _joint.is_empty():
		_a = position - way * 2.0
		_b = position + way * 2.0
		for i: int in LINKS + 1:
			_joint.append(_a.lerp(_b, i / float(LINKS)))
	# Концы переступают по очереди: дальний бросок вперёд, потом подтянуться.
	if _t >= 1.0 and not dying:
		var front: Vector3 = position + way * 5.6
		var rear: Vector3 = position + way * 0.6
		if phase == TAKE:
			front = Vector3(-12.9, 0, 1.45)
			rear = Vector3(-17.9, 0, 1.3)
		if _move == 0 and _flat(_b, front) > 1.0:
			_begin(1, _b, front)
		elif _move == 1 and _flat(_a, rear) > 1.0:
			_begin(0, _a, rear)
		elif _flat(_b, front) > 2.5 or _flat(_a, rear) > 2.5:
			_move = 1 - _move
	if _t < 1.0:
		var before: float = _t
		_t = minf(_t + delta / 1.25, 1.0)
		var at: Vector3 = _was.lerp(_to, smoothstep(0.0, 1.0, _t)) + UP * sin(PI * _t) * (2.6 if _move == 1 else 1.7)
		if _move == 1:
			_b = at
		else:
			_a = at
		if before < 0.92 and _t >= 0.92 and rise > -1.0:
			voiced.emit("n5_step", _to, 0.6)
			if not over_deck(_to):
				fx.splash(Vector3(_to.x, sea(_to), _to.z), 0.5, 0.2)
	else:
		_a.y = ground(_a)
		_b.y = ground(_b)
	var a: Vector3 = _a + UP * (0.15 + (0.0 if over_deck(_a) else rise * 0.15))
	var b: Vector3 = _b + UP * 0.15
	if phase == TAKE:
		b = b.lerp(BOX, reach())
	_solve(a, b, link)
	var along: Vector3 = Vector3(b.x - a.x, 0, b.z - a.z)
	along = along.normalized() if along.length() > 0.2 else way
	var side: Vector3 = along.cross(UP)
	for i: int in LINKS:
		var p0: Vector3 = _joint[i]
		var p1: Vector3 = _joint[i + 1]
		body.bend(i, PackedVector3Array([p0, (p0 + p1) * 0.5, p1]), side if i != 4 else side.rotated((p1 - p0).normalized(), 0.35 * sin(age * 0.4)))
	fingers(LINKS, 4, _joint[0], (-UP * 0.35 - along).normalized(), side, 0.8, 0.10)
	fingers(LINKS + 4, 4, _joint[LINKS], (-UP * 0.35 + along).normalized(), side, 0.8, -0.25 if phase == TAKE else 0.10)


func _begin(which: int, from: Vector3, to: Vector3) -> void:
	_move = which
	_t = 0.0
	_was = from
	_to = Vector3(to.x, ground(to), to.z)


## Звенья не тянутся: сначала форма гармошки, потом длины подгоняются.
func _solve(a: Vector3, b: Vector3, link: float) -> void:
	var flat: Vector3 = Vector3(b.x - a.x, 0, b.z - a.z)
	var dir: Vector3 = flat.normalized() if flat.length() > 0.2 else way
	var arch: float = lerpf(1.0, 0.10, _flat_k) * (1.0 - fold)
	for i: int in LINKS + 1:
		var f: float = i / float(LINKS)
		var want: Vector3 = a.lerp(b, f) + UP * sin(PI * f) * (5.6 - 0.22 * flat.length()) * arch + dir * (0.75 if i % 2 else -0.75) * smoothstep(9.0, 2.0, flat.length())
		want += dir.cross(UP) * (0.35 * sin(age * 0.8 + f * 5.0) + fold * (0.9 if i % 2 else -0.9)) * sin(PI * f) + flinch_dir * flinch * sin(PI * f) * 1.2
		want.y = maxf(want.y, a.y - 0.2) - fold * 1.5 * sin(PI * f)
		_joint[i] = _joint[i].lerp(want, 0.25)
	for step: int in 7:
		_joint[LINKS] = b
		for i: int in range(LINKS - 1, -1, -1):
			_joint[i] = _joint[i + 1] + (_joint[i] - _joint[i + 1]).normalized() * link
		_joint[0] = a
		for i: int in LINKS:
			_joint[i + 1] = _joint[i] + (_joint[i + 1] - _joint[i]).normalized() * link
	if rise < -0.05 and not over_deck(position):
		for i: int in LINKS + 1:
			_joint[i].y += rise


func focus() -> Vector3:
	if _joint.is_empty():
		return position + UP * 2.0
	return (_joint[0] + _joint[LINKS]) * 0.5 + UP * 2.0
