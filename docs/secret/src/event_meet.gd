extends EventAct
## Развязка: туман поднимается, на горизонте стоит второй маяк, лучи встречаются.

var story: Node3D
var _done: Dictionary = {}


func begin() -> void:
	story = main.story
	story.beam_aim = main.lamp.heading
	if main.lamp.level < 2:
		main.lamp.set_level(2)
		main.state.lamp_level = 2


func _once(id: String, at: float) -> bool:
	if age < at or _done.has(id):
		return false
	_done[id] = true
	return true


func tick(delta: float, _k: float) -> void:
	var t: Node3D = story.tower
	if _once("ring", 0.5) or _once("ring2", 2.2):
		voice("watch_bell", main.watch.spot(), 6.0, 40.0)
	t.clear = 0.95 * smoothstep(12.0, 34.0, age) * (1.0 - smoothstep(80.0, 95.0, age))
	t.lit = smoothstep(33.0, 36.0, age) * (1.0 - smoothstep(84.0, 94.0, age))
	# Его луч обходит море один раз и останавливается на нас.
	t.turn = PI * 0.9 * (1.0 - smoothstep(36.0, 50.0, age)) + 0.9 * smoothstep(74.0, 88.0, age)
	t.glow = 1.0
	main.lamp.low = lerpf(-0.47, 0.0, smoothstep(24.0, 34.0, age) * (1.0 - smoothstep(76.0, 90.0, age)))
	t.reach = lerpf(145.0, 190.0, smoothstep(44.0, 54.0, age))
	t.tick()
	if age > 26.0 and age < 74.0:
		story.beam_aim = lerp_angle(story.beam_aim, -deg_to_rad(t.AZ), 1.0 - exp(-delta * 0.5))
	elif age >= 74.0:
		story.beam_aim += delta * 0.12
	if _once("horn", 56.0) or _once("horn2", 60.5):
		voice("far_horn", Vector3(sin(deg_to_rad(t.AZ)), 0.05, -cos(deg_to_rad(t.AZ))) * 60.0, 4.0, 80.0)
	if _once("wink", 65.0):
		main.lamp._flick_t = 0.3
		main.lamp._flick = 0.25


func end() -> void:
	story.beam_aim = NAN
	main.lamp.low = -0.47
	story.finish()
