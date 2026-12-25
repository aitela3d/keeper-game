class_name Helpers
extends Node3D
## Прожекторы, фонари платформы и экран радара: сами светят и показывают, рук не требуют.

var gear: Gear
var station: Station
var _spots: Array[SpotLight3D] = []
var _aims: Array[Vector3] = []
var _lamps: Array[OmniLight3D] = []
var _sweep: float = 0.0
var _screen: ShaderMaterial
var _have: int = 0
var _radar: float = 0.0
var _radar_level: int = 0


func _ready() -> void:
	for h: Node3D in gear.heads:
		var s: SpotLight3D = SpotLight3D.new()
		s.spot_range = 105.0
		s.spot_angle = 4.6
		s.spot_attenuation = 0.35
		s.spot_angle_attenuation = 1.4
		s.light_color = Color("#ffe0b4")
		s.light_cull_mask = 1
		s.light_volumetric_fog_energy = 0.35
		s.visible = false
		add_child(s)
		s.global_position = h.global_position
		_spots.append(s)
		_aims.append(Vector3(h.global_position.x * 9.0, 0.0, h.global_position.z * 9.0 - 14.0))
	if gear.screen:
		_screen = Materials.get_mat("radarscreen")
		gear.screen.set_surface_override_material(0, _screen)
		_screen.set_shader_parameter("center", Vector3(0.0006, 0.0013, 0.002))
		_screen.set_shader_parameter("side", Vector3(0.9536, 0.0, -0.3011))
		_screen.set_shader_parameter("up", Vector3(-0.1514, 0.8645, -0.4793))
	# Фонари: на плите от генератора, на причале от второго уровня причала. Свет один на группу, чтобы не нагружать кадр.
	for l: Array in [[Vector3(-7.4, 10.4, 3.0), 9.0], [Vector3(-3.4, 10.4, -8.4), 9.0], [Vector3(6.6, 10.4, -6.6), 9.0], [Vector3(-15.8, 3.7, 0.0), 8.0]]:
		var o: OmniLight3D = OmniLight3D.new()
		o.light_color = Color("#ffc27e")
		o.omni_range = l[1]
		o.omni_attenuation = 1.1
		o.light_cull_mask = 1 | 2 | 8
		o.light_volumetric_fog_energy = 0.5
		o.visible = false
		o.position = l[0]
		add_child(o)
		_lamps.append(o)


func apply(st: Dictionary, state: GameState) -> void:
	_have = int(st["search"])
	_radar = float(st["radar_m"])
	_radar_level = Upgrades.level(state, "light.radar")
	for i: int in _lamps.size():
		_lamps[i].set_meta("on", Upgrades.level(state, "light.generator") >= 2 if i < 3 else Upgrades.level(state, "light.dock") >= 2)


func tick(delta: float, night: float, items: Array[DriftItem], creatures: Array[Creature], heading: float, outside: bool) -> void:
	var k: float = smoothstep(0.35, 0.85, night)
	(Materials.get_mat("searchglass") as StandardMaterial3D).emission_energy_multiplier = 9.0 * k
	(Materials.get_mat("nightbulb") as StandardMaterial3D).emission_energy_multiplier = 7.0 * k
	for o: OmniLight3D in _lamps:
		o.visible = k > 0.02 and outside and o.get_meta("on", false)
		o.light_energy = 1.5 * k
	var picked: Array[DriftItem] = []
	for i: int in _spots.size():
		var on: bool = i < _have and k > 0.02
		_spots[i].visible = on
		if not on:
			continue
		var head: Node3D = gear.heads[i]
		var best: DriftItem = null
		var score: float = INF
		for it: DriftItem in items:
			if it.hooked or it.leaving > 0.0 or picked.has(it):
				continue
			var d: float = Vector2(it.global_position.x, it.global_position.z).length()
			var out: Vector3 = Vector3(head.position.x, 0, head.position.z).normalized()
			if d > 92.0 or out.dot(it.global_position.normalized()) < -0.25:
				continue
			# Держится за выбранный предмет, а не скачет между соседями.
			d -= 14.0 if it.get_instance_id() == _spots[i].get_meta("held", 0) else 0.0
			if d < score:
				score = d
				best = it
		var to: Vector3 = Vector3(head.position.x, 0, head.position.z).normalized() * 40.0 + Vector3(sin(_sweep * 0.21 + i) * 9.0, 0, 0)
		if best:
			picked.append(best)
			_spots[i].set_meta("held", best.get_instance_id())
			to = best.global_position
		_aims[i] = _aims[i].lerp(to, 1.0 - exp(-delta * 1.1))
		_spots[i].look_at_from_position(head.global_position, _aims[i], Vector3.UP)
		_spots[i].light_energy = 26.0 * k
		head.look_at_from_position(head.global_position, _aims[i], Vector3.UP)
	_sweep += delta
	if _screen == null or _radar <= 0.0:
		return
	var b: PackedVector4Array = PackedVector4Array()
	for it: DriftItem in items:
		_blip(b, it.global_position, 0.8 if _radar_level < 3 else lerpf(0.55, 1.2, clampf(float(it.roll["kg"]) / 300.0, 0.0, 1.0)), 0.055 if _radar_level < 3 else lerpf(0.045, 0.10, clampf(float(it.roll["kg"]) / 400.0, 0.0, 1.0)))
		if _radar_level >= 4 and float(it.find["weight"]) < 6.0:
			_blip(b, it.global_position + Vector3(0, 0, _radar * 0.10), 1.1, 0.030)
	if _radar_level >= 2:
		for c: Creature in creatures:
			_blip(b, c.global_position, 1.3, 0.13)
	_screen.set_shader_parameter("count", b.size())
	while b.size() < 16:
		b.append(Vector4.ZERO)
	_screen.set_shader_parameter("blips", b)
	_screen.set_shader_parameter("sweep", fmod(_sweep * 2.2, TAU))
	_screen.set_shader_parameter("heading", -heading)


func _blip(b: PackedVector4Array, at: Vector3, power: float, size: float) -> void:
	var q: Vector2 = Vector2(at.x, -at.z) / _radar
	if q.length() < 0.95 and b.size() < 16:
		b.append(Vector4(q.x, q.y, power, size))
