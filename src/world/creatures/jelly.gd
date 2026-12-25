extends Creature
## Медуза-колокол: висит у поверхности и сжимается, как медленный удар колокола.

var _beat: float = 0.0


func _live(delta: float) -> void:
	surface(delta, 0.30, 0.45, 9.0)
	var before: float = _beat
	_beat += delta * (0.22 + flinch * 0.5)
	var ph: float = fposmod(_beat, 1.0)
	# Быстро сжался, долго раскрывается.
	var squeeze: float = smoothstep(0.0, 0.16, ph) * (1.0 - smoothstep(0.22, 0.85, ph))
	if floorf(before) != floorf(_beat) and not leaving and rise > -1.5:
		voiced.emit("d1_call", position + Vector3.UP, 0.9)
	cruise(delta, float(data["speed"]) * (0.35 + 1.9 * squeeze), 0.12)
	var side: Vector3 = way.cross(Vector3.UP)
	var axis: Vector3 = (Vector3.UP + way * (0.20 + 0.10 * squeeze) + side * 0.10 * sin(age * 0.33 + seed_k) + flinch_dir * flinch * 0.45).normalized()
	var base: Vector3 = position + Vector3.UP * (rise + sea(position) * 0.75 - 0.80 + squeeze * 0.42)
	var tall: float = body.length(0) / 3.0 * (1.0 + 0.16 * squeeze - 0.45 * fold)
	body.bend(0, PackedVector3Array([base, base + axis * tall, base + axis * tall * 2.0, base + axis * tall * 3.0]), side)
	var rim: float = 1.0 - 0.27 * squeeze + 0.05 * sin(age * 0.9) - 0.35 * fold
	body.swell(0, 0, rim)
	body.swell(0, 1, lerpf(rim, 1.0, 0.45))
	var fwd: Vector3 = side.cross(axis).normalized()
	var right: Vector3 = axis.cross(fwd).normalized()
	for k: int in 4:
		var r: Vector3 = right * cos(TAU * k / 4.0 + 0.4) + fwd * sin(TAU * k / 4.0 + 0.4)
		strand(1 + k, base + axis * tall * 1.1 + r * 0.42, (-axis + r * (0.10 + 0.22 * squeeze) - way * 0.22).normalized(), right, 0.30, 0.9, k * 1.9)
	for k: int in 12:
		var a: float = TAU * k / 12.0
		var r: Vector3 = right * cos(a) + fwd * sin(a)
		strand(5 + k, base + axis * 0.05 + r * 1.36 * rim, (-axis + r * 0.15 * (1.0 - squeeze) - way * 0.35).normalized(), right, 0.26, 0.7, k * 2.3)


func focus() -> Vector3:
	return position + Vector3.UP * 0.6
