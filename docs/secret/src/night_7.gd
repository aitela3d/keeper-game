extends Visitor
## Ночное существо 7. Гребут вместе, лодки нет. Последний всегда сбивается.

const UP: Vector3 = Vector3.UP
const AT: Array[float] = [0.86, 0.68, 0.50, 0.32]
var _beat: float = 0.0


func route() -> Array[Vector3]:
	return [Vector3(-22.5, 0, 5.0), Vector3(-10.4, 0, 4.55)]


func presence() -> Vector3:
	return BOX if phase == TAKE else position


func over_deck(_p: Vector3) -> bool:
	return false


func _live(delta: float) -> void:
	var easy: float = 0.25 if phase == TAKE else 1.0
	var before: float = _beat
	_beat += delta * 1.75 * easy * (1.0 + flinch)
	var pull: float = maxf(0.0, sin(_beat))
	visit(delta, float(data["speed"]) * (0.35 + 1.2 * pull), 0.22)
	if floorf(before / TAU) != floorf(_beat / TAU) and rise > -0.8 and not dying:
		voiced.emit("n7_call", position - way * 4.0 + UP, 0.8)
	snake(0, position + UP * (rise + sea(position) * 0.7 - 0.45), 0.14, 0.9, 4.0, false, -0.50)
	var side: Vector3 = way.cross(UP)
	for k: int in 4:
		var late: float = _beat - (1.5 + 0.7 * sin(age * 0.4) if k == 3 else 0.0)
		# Первый смотрит вперёд, остальные сидят к нему лицом, как гребцы.
		var f: Vector3 = way if k == 0 else -way
		var s1: Vector3 = f.cross(UP)
		var lean: float = 0.30 * cos(late) * (1.0 if k == 0 else -1.0)
		var root: Vector3 = body.along(0, AT[k]) + UP * 0.12
		var n: int = body.count(1 + k)
		var p: PackedVector3Array = PackedVector3Array([root])
		for i: int in n - 1:
			var u: float = (i + 0.5) / (n - 1)
			var z: float = lean * (0.5 + u) + 0.22 * smoothstep(0.7, 1.0, u) + fold * 2.2 * u + flinch_dir.dot(f) * flinch * 0.5 * u
			var x: float = 0.05 * sin(age * 0.9 + k) + flinch_dir.dot(s1) * flinch * 0.5 * u + (0.5 * reach() * u * signf(s1.dot(Vector3(0, 0, -1))) if k < 2 else 0.0)
			p.append(p[i] + (UP + f * z + s1 * x).normalized() * body.length(1 + k) / (n - 1))
		body.bend(1 + k, p, s1.rotated(UP, 0.5 * sin(age * 0.33 + k * 1.7) if k == 3 else 0.0))
		for h: int in 2:
			var s: float = 1.0 if h == 0 else -1.0
			var c: int = 5 + k * 2 + h
			var sh: Vector3 = body.along(1 + k, 0.63) + side * s * 0.36
			var dip: float = maxf(0.0, sin(late))
			var hand: Vector3 = sh + side * s * (3.05 - 0.5 * fold) + way * 1.35 * cos(late)
			hand.y = sea(hand) + rise + (-0.45 * dip + 0.75 * maxf(0.0, -sin(late))) - 2.0 * fold
			# У причала руки со стороны ящика тянутся через край.
			if phase == TAKE and k < 2 and side.dot(Vector3(0, 0, -1)) * s > 0.0:
				hand = hand.lerp(BOX + Vector3(0.35 - 0.7 * k, 0.05 + 0.10 * sin(age * 6.0 + k), 0.1), reach())
			limb(c, sh, hand, UP * 0.7 - way * 0.3, way * s, 0.42)
			var was: float = sin(late - delta * 1.75 * easy)
			if was < 0.0 and dip > 0.0 and rise > -0.8:
				fx.splash(Vector3(hand.x, sea(hand), hand.z), 0.28, 0.1)


func focus() -> Vector3:
	return body.along(0, 0.6) * Vector3(1, 0, 1) + UP * 1.4
