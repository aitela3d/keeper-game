class_name Lamp
extends Node3D
## Лампа маяка: чугунный рычаг на три положения, луч в тумане, свет на галерее.

signal clunk
signal settled

const HEIGHT: float = 26.66
const LEVER_AT: Vector3 = Vector3(0.98, 25.18, -2.16)

var level: int = 1
## Фактическая яркость 0..1, с разгоном и мерцанием.
var power: float = 0.0
var heading: float = 0.6
var dip: float = -0.10
## 1 внутри комнат: туманный отсвет туда не доходит.
var indoors: float = 0.0
var lever: Node3D
var arm: Node3D

var _spot: SpotLight3D
var _halo: OmniLight3D
var _sea: OmniLight3D
var _spill: OmniLight3D
var _beam: MeshInstance3D
var _beam_mat: ShaderMaterial
var _bulb: StandardMaterial3D
var _glass: ShaderMaterial
var _bulb_glass: ShaderMaterial
var _raw: float = 0.0
var _flick: float = 1.0
var _flick_t: float = 0.0
var _arm_angle: float = 0.0
var _arm_v: float = 0.0
var _moving: bool = false
var _bright: float = 1.0
var _wide: float = 1.0
var _flicker: float = 1.0


func _ready() -> void:
	_bulb = Materials.get_mat("bulb")
	_glass = Materials.get_mat("lensglass")
	_bulb_glass = Materials.get_mat("bulbglass")
	_spot = SpotLight3D.new()
	_spot.spot_range = 150.0
	_spot.spot_angle = 13.0
	_spot.spot_attenuation = 0.55
	_spot.spot_angle_attenuation = 1.6
	_spot.light_color = Color("#ffc988")
	_spot.light_cull_mask = 1
	_spot.light_volumetric_fog_energy = 1.2
	_spot.shadow_enabled = false
	add_child(_spot)
	_spot.position.y = HEIGHT
	_halo = OmniLight3D.new()
	_halo.position.y = 27.3
	_halo.omni_range = 11.0
	_halo.omni_attenuation = 1.1
	_halo.light_color = Color("#f0ad62")
	_halo.light_volumetric_fog_energy = 1.0
	_halo.light_cull_mask = 3 | 8
	add_child(_halo)
	_sea = OmniLight3D.new()
	_sea.position.y = HEIGHT
	_sea.omni_range = 120.0
	_sea.omni_attenuation = 0.55
	_sea.light_color = Color("#ffbf78")
	_sea.light_cull_mask = 1
	_sea.light_specular = 0.8
	_sea.light_volumetric_fog_energy = 0.0
	add_child(_sea)
	# Свет, рассеянный туманом вдоль луча: ложится на башню и плиту с той стороны, куда смотрит лампа.
	_spill = OmniLight3D.new()
	_spill.omni_range = 46.0
	_spill.omni_attenuation = 0.8
	_spill.light_color = Color("#e9a763")
	_spill.light_cull_mask = 2 | 8
	_spill.light_specular = 0.6
	_spill.light_volumetric_fog_energy = 0.0
	add_child(_spill)
	_beam = MeshInstance3D.new()
	var m: CylinderMesh = CylinderMesh.new()
	m.height = 150.0
	m.bottom_radius = 0.9
	m.top_radius = 29.0
	m.radial_segments = 24
	m.rings = 1
	_beam.mesh = m
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = load("res://shaders/beam.gdshader")
	_beam_mat.set_shader_parameter("noise", load("res://assets/textures/gen/clouds.png"))
	_beam.material_override = _beam_mat
	_beam.custom_aabb = AABB(Vector3(-32, -80, -32), Vector3(64, 160, 64))
	add_child(_beam)

	lever = (load("res://assets/models/lever.glb") as PackedScene).instantiate()
	add_child(lever)
	Materials.dress(lever, true)
	arm = lever.find_child("lever_arm", true, false)
	lever.position = LEVER_AT
	lever.rotation.y = atan2(LEVER_AT.x, LEVER_AT.z)
	_arm_angle = _angle_of(level)


## Числа улучшений: яркость, ширина луча, мигание.
func apply(st: Dictionary) -> void:
	_bright = sqrt(float(st["lamp_power"]))
	_wide = float(st["beam_width"])
	_flicker = float(st["flicker"])
	_spot.spot_angle = 13.0 * _wide
	_spot.spot_range = 150.0 * _bright
	_sea.omni_range = 120.0 * _bright


func _angle_of(l: int) -> float:
	return deg_to_rad([-42.0, 0.0, 42.0][l])


func set_level(l: int, instantly: bool = false) -> void:
	level = clampi(l, 0, 2)
	_moving = true
	if instantly:
		_arm_angle = _angle_of(level)
		_moving = false
		_raw = Data.balance["lamp"]["levels"][level]["power"]
		power = _raw
	else:
		clunk.emit()


## aim: азимут, куда смотрит орудие, или NAN. night: темнота 0..1. Туман сгущает луч.
## Наклон луча, когда он идёт за прицелом.
var low: float = -0.47


func tick(delta: float, night: float, aim: float, density: float, rain: float) -> void:
	var want: float = Data.balance["lamp"]["levels"][level]["power"]
	_raw = move_toward(_raw, want, delta / float(Data.balance["lamp"]["blend_seconds"]))
	# Старая лампа подмигивает, пока её не починят.
	_flick_t -= delta
	if _flick_t <= 0.0:
		_flick_t = randf_range(0.05, 0.12) if randf() < 0.35 * _flicker else randf_range(1.5, 6.0)
		_flick = lerpf(1.0, randf_range(0.55, 0.85), clampf(_flicker * 1.5, 0.0, 1.0)) if _flick_t < 0.2 else 1.0
	power = lerpf(power, _raw * _flick, 1.0 - exp(-delta * 16.0))
	# Рычаг проворачивается тяжело и встаёт в зарубку.
	var target: float = _angle_of(level)
	_arm_v += ((target - _arm_angle) * 60.0 - _arm_v * 11.0) * delta
	_arm_angle += _arm_v * delta
	if _moving and absf(target - _arm_angle) < 0.03 and absf(_arm_v) < 0.6:
		_moving = false
		settled.emit()
	arm.rotation.x = _arm_angle
	# Луч сам обходит море, а при стрельбе лениво тянется за прицелом.
	if is_nan(aim):
		heading = wrapf(heading - delta * TAU / 26.0, -PI, PI)
		dip = lerpf(dip, -0.13, 1.0 - exp(-delta * 0.6))
	else:
		heading = lerp_angle(heading, aim, 1.0 - exp(-delta * 1.3))
		dip = lerpf(dip, low, 1.0 - exp(-delta * 0.9))
	var b: Basis = Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, dip)
	_spot.basis = b
	var lit: float = power * lerpf(0.10, 1.0, night)
	_spot.light_energy = 80.0 * lit * _bright
	_spot.visible = lit > 0.01
	_halo.light_energy = 6.5 * lit + 0.12 * night
	# Днём рассеянный свет лампы тонет в дневном, а считается для каждой точки моря и камня.
	var dusk: float = smoothstep(0.02, 0.22, night)
	_sea.light_energy = 1.2 * lit * _bright * dusk
	RenderingServer.global_shader_parameter_set("lamp_glow", Vector3(1.0, 0.68, 0.42) * lit * 0.75 * (1.0 - indoors) * clampf(density / 0.0125, 0.5, 1.6))
	RenderingServer.global_shader_parameter_set("lamp_dir", -b.z)
	_spill.light_energy = 0.9 * lit * dusk * clampf(density / 0.0125, 0.5, 1.6)
	_spill.position = Vector3(0, HEIGHT - 5.0, 0) - b.z * 15.0
	_spill.visible = lit * dusk > 0.004
	_sea.visible = lit * dusk > 0.004
	_bulb.emission_energy_multiplier = 30.0 * power + 0.15
	_glass.set_shader_parameter("power", power)
	_bulb_glass.set_shader_parameter("power", power)
	# Из комнаты слабый дневной луч не разглядеть, а считается он на весь экран.
	_beam.visible = lit > (0.2 if indoors >= 1.0 else 0.015)
	_beam.transform = Transform3D(b * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(_wide, 1.0, _wide)), Vector3(0, HEIGHT, 0) + b * Vector3(0, 0, -75.0))
	_beam_mat.set_shader_parameter("origin", Vector3(0, HEIGHT, 0))
	_beam_mat.set_shader_parameter("dir", -b.z)
	_beam_mat.set_shader_parameter("strength", lit * (1.0 + 0.4 * rain) * clampf(density / 0.0125, 0.45, 1.7))
	_beam_mat.set_shader_parameter("extinction", 0.010 + density * 0.8)


func use() -> void:
	set_level((level + 1) % 3)
