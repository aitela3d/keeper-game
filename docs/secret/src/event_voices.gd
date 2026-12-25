extends EventAct
## Туман, в котором слышно чужое. Голоса держатся за лучом: куда не светят, оттуда и говорят.

var _next: float = 6.0
var _horn: float = 24.0


func tick(delta: float, k: float) -> void:
	_next -= delta
	_horn -= delta
	if _next < 0.0 and k > 0.35:
		_next = randf_range(4.5, 11.0)
		var h: float = main.lamp.heading + PI + randf_range(-1.1, 1.1)
		var at: Vector3 = Vector3(-sin(h), 0.06, -cos(h)) * randf_range(26.0, 48.0)
		var what: String = "far_talk" if randf() < 0.72 else ["n7_call", "n3_call", "far_knock"][randi() % 3]
		voice(what, at, -5.0)
	if _horn < 0.0 and k > 0.6:
		_horn = randf_range(38.0, 60.0)
		voice("far_horn", around(80.0, 100.0), -1.0, 60.0)
