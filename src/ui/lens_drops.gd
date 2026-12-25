class_name LensDrops
extends MultiMeshInstance2D
## Вода на объективе. Почти все капли мелкие, сидят на месте и высыхают.
## Редкая тяжёлая срывается: идёт рывками, петляет, вбирает встречные и оставляет за собой бусины.

const MAX: int = 48
## Радиус в долях высоты экрана: крупная капля примерно в полтора курсора.
const SMALL: float = 0.0045
const LARGE: float = 0.0210

class Drop:
	var at: Vector2
	var r: float
	var t: float = 0.0
	var life: float
	var seed: float
	var squash: float
	var tilt: float
	## Бегущая капля: куда и как быстро, сколько ещё так, когда сорвётся.
	var runs_at: float = INF
	var v: float = 0.0
	var want: float = 0.0
	var way: float = 0.0
	var way_to: float = 0.0
	var phase: float = 0.0
	var bead: float = 0.0


var _all: Array[Drop] = []
var _next: float = 1.5


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_custom_data = true
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(2, 2)
	multimesh.mesh = q
	multimesh.instance_count = MAX
	var sh: ShaderMaterial = ShaderMaterial.new()
	sh.shader = load("res://shaders/drops.gdshader")
	sh.set_shader_parameter("noise", load("res://assets/textures/gen/noise.png"))
	material = sh
	visible = false


## force 0..1: сколько воды попало.
func splash(force: float, calm_middle: bool = false) -> void:
	if not Settings.values["drops"]:
		return
	# Брызги ложатся кучно с одной стороны, а не ровно по всему экрану.
	var spot: Vector2 = Vector2(randf_range(0.05, 0.95), randf_range(0.0, 0.9))
	for i: int in maxi(1, roundi(lerpf(1.4, 8.0, clampf(force, 0.0, 1.0)) * randf_range(0.5, 1.2))):
		var at: Vector2 = spot + Vector2(randfn(0.0, 0.16), randfn(0.0, 0.20))
		if not Rect2(0.0, -0.02, 1.0, 1.02).has_point(at):
			continue
		# Когда смотритель целится, середина экрана остаётся чистой.
		if calm_middle and (at - Vector2(0.5, 0.5)).length() < 0.24:
			continue
		var big: float = pow(randf(), 1.25)
		var d: Drop = _put(at, lerpf(SMALL, LARGE, big), randf_range(3.5, 9.0))
		if big > 0.35 and randf() < 0.45:
			d.runs_at = randf_range(0.2, 2.6)
			d.life += 4.0


func _put(at: Vector2, r: float, life: float) -> Drop:
	if _all.size() >= MAX:
		_all.pop_front()
	var d: Drop = Drop.new()
	d.at = at
	d.r = r
	d.life = life
	d.seed = randf()
	d.squash = randf_range(0.78, 1.22)
	d.tilt = randf_range(-0.9, 0.9)
	_all.append(d)
	return d


## damp: моросит ли на объектив сам дождь.
func tick(delta: float, damp: float, calm_middle: bool) -> void:
	if not Settings.values["drops"]:
		_all.clear()
	elif damp > 0.05:
		_next -= delta * damp
		if _next < 0.0:
			_next = randf_range(0.3, 3.4)
			splash(0.0, calm_middle)
	visible = not _all.is_empty()
	if not visible:
		return
	var size: Vector2 = get_viewport_rect().size
	for i: int in range(_all.size() - 1, -1, -1):
		var d: Drop = _all[i]
		# Мешающая прицелу капля высыхает втрое быстрее.
		d.t += delta * (3.0 if calm_middle and (d.at - Vector2(0.5, 0.5)).length() < 0.2 else 1.0)
		if d.t > d.life or d.at.y > 1.03:
			_all.remove_at(i)
	for d: Drop in _all.duplicate():
		if d.t > d.runs_at:
			_run(d, delta, size.y / maxf(size.x, 1.0))
	var n: int = mini(_all.size(), MAX)
	multimesh.visible_instance_count = n
	for i: int in n:
		var d: Drop = _all[i]
		var left: float = 1.0 - d.t / d.life
		var r: float = d.r * size.y * smoothstep(0.0, 0.05, d.t) * lerpf(0.55, 1.0, smoothstep(0.0, 0.7, left))
		var slide: float = clampf(d.v * 7.0, 0.0, 1.0)
		var turn: float = lerpf(d.tilt, -d.way, slide)
		var wide: float = lerpf(d.squash, 0.92, slide)
		multimesh.set_instance_transform_2d(i, Transform2D(turn, Vector2(r * wide, r / wide * (1.0 + 0.9 * slide)), 0.0, d.at * size))
		multimesh.set_instance_custom_data(i, Color(smoothstep(0.0, 0.45, left), slide, d.seed, 0.0))


## Рывок, остановка, новый наклон: каждый отрезок пути случайный.
func _run(d: Drop, delta: float, narrow: float) -> void:
	d.phase -= delta
	if d.phase <= 0.0:
		d.phase = randf_range(0.07, 0.65)
		d.want = 0.0 if randf() < 0.42 else randf_range(0.015, 0.05) + randf() * randf() * d.r * 22.0
		d.way_to = clampf(d.way * 0.4 + randfn(0.0, 0.42), -0.95, 0.95)
	d.v = lerpf(d.v, d.want, 1.0 - exp(-delta * (5.0 if d.want > d.v else 11.0)))
	d.way = lerpf(d.way, d.way_to, 1.0 - exp(-delta * 6.0))
	var step: float = d.v * delta
	d.at += Vector2(sin(d.way) * narrow, cos(d.way)) * step
	d.bead -= step
	if d.bead < 0.0 and d.v > 0.02:
		d.bead = randf_range(0.006, 0.045)
		var b: float = d.r * randf_range(0.12, 0.36)
		if b > 0.0008:
			_put(d.at + Vector2(randfn(0.0, d.r * 0.25) * narrow, -d.r * 1.3), b, randf_range(0.8, 3.2))
		d.r = pow(maxf(pow(d.r, 3.0) - pow(b, 3.0) * 2.0, 0.0), 1.0 / 3.0) * 0.992
	for o: Drop in _all:
		if o == d or o.t < 0.35 or o.r > d.r:
			continue
		var gap: Vector2 = (o.at - d.at) / Vector2(narrow, 1.0)
		if gap.y > -d.r * 0.3 and gap.length() < (d.r + o.r) * 0.9:
			d.r = minf(pow(pow(d.r, 3.0) + pow(o.r, 3.0), 1.0 / 3.0), LARGE * 1.25)
			d.at.x = lerpf(d.at.x, o.at.x, 0.35)
			o.t = INF
	# Растратила воду: останавливается и высыхает.
	if d.r < SMALL * 1.2:
		d.runs_at = INF
		d.v = 0.0
