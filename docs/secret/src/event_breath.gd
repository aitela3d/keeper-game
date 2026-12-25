extends EventAct
## Всё море медленно поднимается и опускается, как грудь.

var _next: float = 0.0


func tick(delta: float, k: float) -> void:
	const PERIOD: float = 15.0
	var u: float = fposmod(age, PERIOD) / PERIOD
	var chest: float = smoothstep(0.0, 0.42, u) * (1.0 - smoothstep(0.50, 1.0, u))
	main.ocean.lift = (chest - 0.35) * 1.15 * k
	_next -= delta
	if _next <= 0.0 and u < 0.05 and k > 0.4:
		_next = PERIOD * 0.8
		voice("n10_call", Vector3(0, 0, -60), 0.0, 70.0)


func end() -> void:
	main.ocean.lift = 0.0
