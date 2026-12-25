extends Creature
## Рыба-удильщик: сначала над водой появляется огонёк, потом под ним поднимается пасть.

var _light: OmniLight3D
var _gape: float = 0.35
var _next: float = 12.0
var _snap: float = 0.0


func _ready() -> void:
	super._ready()
	_light = OmniLight3D.new()
	_light.light_color = Color("#e8e2b4")
	_light.omni_range = 6.5
	_light.omni_attenuation = 1.3
	_light.light_energy = 0.0
	_light.light_cull_mask = 1
	_light.light_volumetric_fog_energy = 1.5
	_light.top_level = true
	add_child(_light)


func _live(delta: float) -> void:
	# Огонёк висит один, тело ждёт внизу.
	surface(delta, 0.03 if age < 9.0 and not leaving else 0.42, 0.55, 9.0)
	if age < 9.0 and not dying:
		rise = lerpf(rise, -2.7, 1.0 - exp(-delta * 0.9))
	if way == Vector3.ZERO:
		cruise(0.0, 0.0)
	var face: Vector3 = to_lamp() if not leaving else -to_lamp()
	way = way.slerp((face + way.cross(Vector3.UP) * 0.55 * sin(age * 0.11 + seed_k)).normalized(), 1.0 - exp(-delta * 0.35)).normalized()
	if leaving or distance() > float(data["min_radius"]):
		position += way * float(data["speed"]) * delta * (0.35 + 0.65 * maxf(0.0, sin(age * 0.7)))
	_next -= delta
	if _next < 0.0 and not leaving and rise > -0.8:
		_next = randf_range(9.0, 15.0)
		_snap = 1.0
		voiced.emit("d4_call", position + Vector3.UP, 1.0)
	var was: float = _snap
	_snap = maxf(_snap - delta * 0.42, 0.0)
	if was > 0.24 and _snap <= 0.24:
		fx.splash(Vector3(position.x, sea(position), position.z) + way * 1.6, 1.3, 0.8)
	# Долго раскрывает, резко закрывает.
	var open: float = smoothstep(1.0, 0.45, _snap) * smoothstep(0.24, 0.34, _snap)
	_gape = lerpf(_gape, 0.30 + 0.07 * sin(age * 1.1) + 0.62 * open + 0.4 * flinch, 1.0 - exp(-delta * (9.0 if open < 0.1 else 3.0)))
	var side: Vector3 = way.cross(Vector3.UP)
	var pitch: Vector3 = (way + Vector3.UP * (0.10 + 0.16 * open + 0.05 * sin(age * 0.6))).normalized()
	var mid: Vector3 = position + Vector3.UP * (rise + sea(position) * 0.8 - 0.22 + 0.10 * sin(age * 0.5))
	var n: int = body.count(0)
	var step: float = body.length(0) / (n - 1)
	var p: PackedVector3Array = PackedVector3Array()
	for i: int in n:
		var f: float = i / (n - 1.0)
		p.append(mid + pitch * step * (i - (n - 1) * 0.6) + side * 0.34 * sin(age * 1.9 + f * 3.0) * pow(1.0 - f, 1.6))
	body.bend(0, p, side)
	var up: Vector3 = side.cross(pitch).normalized()
	var hinge: Vector3 = body.along(0, 0.53) - up * 0.10
	var jaw: Vector3 = pitch.rotated(side, -_gape)
	var q: PackedVector3Array = PackedVector3Array()
	for i: int in 4:
		q.append(hinge + jaw * body.length(1) * i / 3.0)
	body.bend(1, q, side)
	strand(2, body.along(0, 0.74) + up * 0.95, (up * 1.5 + pitch * 0.25).normalized(), side, 0.10, 1.2, 0.0, -1.05 - 0.25 * sin(age * 0.8))
	for k: int in 2:
		var s: float = -1.0 if k == 0 else 1.0
		strand(3 + k, body.along(0, 0.52) + side * s * 0.82 - up * 0.10, (side * s - pitch * 0.75 + up * 0.35 * sin(age * 2.2 + k)).normalized(), up * s, 0.25, 2.2, k * 1.5)
	var spot: Vector3 = body.point(2, body.count(2) - 1)
	var blink: float = (0.75 + 0.25 * sin(age * 2.3) * sin(age * 0.7)) * (1.0 - fold) * (1.0 - fade)
	body.paint("glow_k", 2.2 * blink)
	_light.global_position = spot + Vector3.UP * 0.1
	_light.light_energy = 1.1 * blink
	_light.visible = spot.y > sea(spot) - 0.6


func focus() -> Vector3:
	return position + Vector3.UP * 1.1
