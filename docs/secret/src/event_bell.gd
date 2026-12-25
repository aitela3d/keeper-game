extends EventAct
## Колокол под водой. На каждый удар море вздрагивает, со дна идут пузыри, всплывают вещи.

var _next: float = 7.0
var _since: float = 99.0
var _at: Vector3 = Vector3.ZERO


func begin() -> void:
	_at = around(30.0, 36.0)


func tick(delta: float, k: float) -> void:
	_next -= delta
	_since += delta
	if _next < 0.0 and k > 0.5:
		_next = randf_range(8.0, 9.5)
		_since = 0.0
		voice("deep_bell", _at, 3.0, 50.0)
	main.ocean.lift = 0.16 * sin(minf(_since, 6.0) * 5.2) * exp(-_since * 0.9) * k
	if _since > 0.6 and _since < 3.0 and randf() < delta * 7.0:
		var p: Vector3 = _at + Vector3(randfn(0.0, 2.6), 0.0, randfn(0.0, 2.6))
		p.y = main.ocean.height(p.x, p.z)
		main.fx.splash(p, 0.35, 0.0)


func end() -> void:
	main.ocean.lift = 0.0
