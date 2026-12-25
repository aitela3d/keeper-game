class_name Player
extends CharacterBody3D
## Смотритель: ходьба, взгляд, лестницы. Рук и тела не видно.

signal stepped(surface: String, running: bool)

const EYE: float = 1.64
const WALK: float = 4.2
const RUN: float = 6.3
const HOME: Vector3 = Vector3(1.6, 24.05, -2.9)

var cam: Camera3D
var yaw: float = 0.0
var pitch: float = 0.0
## За пушкой ногами управляет не игрок.
var mounted: bool = false
var frozen: bool = false
## В комнате: шаги звучат с откликом стен.
var roofed: bool = false
## Винтовка: во сколько раз приближено и как покачивается взгляд.
var times: float = 1.0
var drift: Basis = Basis.IDENTITY

## Мягкий толчок: чудище на причале оттесняет к лестнице.
var shove: Vector3 = Vector3.ZERO
var _bob: float = 0.0
var _stride: float = 0.0
var _eye: float = EYE
var _shake: float = 0.0
var _kick: Vector2 = Vector2.ZERO
var _fov_kick: float = 0.0
var _noise: FastNoiseLite = FastNoiseLite.new()


func _ready() -> void:
	var cs: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.26
	cap.height = 1.72
	cs.shape = cap
	cs.position.y = 0.86
	add_child(cs)
	floor_max_angle = deg_to_rad(68.0)
	floor_snap_length = 0.55
	floor_constant_speed = true
	cam = Camera3D.new()
	cam.near = 0.04
	cam.far = 2200.0
	add_child(cam)
	cam.top_level = true
	_noise.frequency = 1.0
	place(HOME, deg_to_rad(20.0))


func place(p: Vector3, new_yaw: float) -> void:
	global_position = p
	velocity = Vector3.ZERO
	yaw = new_yaw
	pitch = -0.08


func look(rel: Vector2) -> void:
	var k: float = 0.0021 * Settings.num("mouse") * cam.fov / 75.0
	yaw = wrapf(yaw - rel.x * k, -PI, PI)
	pitch = clampf(pitch - rel.y * k, -1.45, 1.35)


## Удар по камере: сила 0..1 и толчок взгляда в радианах.
func jolt(shake: float, kick: Vector2 = Vector2.ZERO, fov: float = 0.0) -> void:
	_shake = maxf(_shake, shake)
	_kick += kick
	_fov_kick += fov


func in_well() -> bool:
	return Vector2(position.x, position.z).length() < 2.2 and position.y < 23.9


## Под куполом у лампы: крыша есть, но вокруг стекло и открытая дверь.
func in_lantern() -> bool:
	return Vector2(position.x, position.z).length() < 2.45 and position.y >= 23.7


## Ровная площадка у двери средней комнаты: здесь лестница не ведёт за собой, идёшь куда хочешь.
func on_landing() -> bool:
	return absf(position.y - 20.6) < 0.05 and absf(wrapf(rad_to_deg(atan2(-position.z, position.x)) - 180.0, -180.0, 180.0)) < 30.0


func surface() -> String:
	if position.y < 1.75 or position.x < -11.0 and position.z > 0.7:
		return "grate"
	if position.y < 7.9:
		return "iron"
	var r: float = Vector2(position.x, position.z).length()
	if r < 2.3 and position.y > 8.18 and position.y < 23.92:
		return "iron"
	if r < 2.3 or position.y < 11.0 and position.z < -2.3 and absf(position.x) < 2.8 and r < 8.0 and roofed or position.y > 19.0 and position.y < 23.0:
		return "hall"
	return "stone"


func _physics_process(delta: float) -> void:
	if mounted or frozen:
		velocity = Vector3.ZERO
		return
	var input: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var running: bool = Input.is_action_pressed("run")
	walk(input, running, delta)


func walk(input: Vector2, running: bool, delta: float) -> void:
	var dir: Vector3 = Basis(Vector3.UP, yaw) * Vector3(input.x, 0.0, input.y)
	var speed: float = RUN if running else WALK
	var on_stairs: bool = in_well() and position.y > 8.12 and absf(position.y - 24.0) > 0.1 and not on_landing()
	var before: float = atan2(-position.z, position.x)
	if on_stairs and input.length() > 0.1:
		# По винтовой лестнице взгляд поворачивается сам.
		var out: Vector3 = Vector3(position.x, 0, position.z)
		var r: float = out.length()
		if r > 0.3:
			out /= r
			var tangent: Vector3 = Vector3(out.z, 0, -out.x)
			var along: float = dir.dot(tangent)
			dir = tangent * along + out * (dir.dot(out) * 0.35 + (1.42 - r) * absf(along) * 1.4)
	var want: Vector3 = dir * speed * (1.0 - 0.6 * clampf(shove.length() / 4.0, 0.0, 1.0)) + shove
	var h: Vector3 = Vector3(velocity.x, 0, velocity.z).lerp(want, 1.0 - exp(-delta * (13.0 if input.length() > 0.1 else (3.0 if shove.length() > 0.1 else 16.0))))
	velocity.x = h.x
	velocity.z = h.z
	velocity.y = velocity.y - 14.0 * delta if not is_on_floor() else -0.5
	move_and_slide()
	if on_stairs and in_well():
		yaw = wrapf(yaw + wrapf(atan2(-position.z, position.x) - before, -PI, PI), -PI, PI)
	if position.y < 0.6:
		place(Vector3(-9.0, 8.1, 0.0), deg_to_rad(-90.0))
	var moved: float = Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and moved > 0.5:
		_stride += moved * delta
		_bob += moved * delta
		# По лестнице шаг чаще, чем по ровному.
		if _stride > (2.35 if running else 1.75) * (0.88 if on_stairs else 1.0):
			_stride = 0.0
			stepped.emit(surface(), running)


func _process(delta: float) -> void:
	if mounted:
		return
	var sway: float = Settings.num("sway")
	var moved: float = clampf(Vector2(velocity.x, velocity.z).length() / WALK, 0.0, 1.4)
	_eye = lerpf(_eye, EYE, 1.0 - exp(-delta * 10.0))
	var bob: Vector3 = Vector3(cos(_bob * 1.8) * 0.018, absf(sin(_bob * 1.8)) * 0.036, 0) * moved * sway
	var basis_yaw: Basis = Basis(Vector3.UP, yaw)
	cam.global_position = cam.global_position.lerp(global_position + Vector3.UP * _eye + basis_yaw * bob, 1.0 - exp(-delta * 28.0)) if cam.global_position.distance_to(global_position) < 4.0 else global_position + Vector3.UP * _eye
	cam.global_basis = basis_yaw * Basis(Vector3.RIGHT, pitch) * drift * shake_basis(delta)
	cam.fov = lerpf(cam.fov, rad_to_deg(2.0 * atan(tan(deg_to_rad(Settings.num("fov")) * 0.5) / times)) + _fov_kick / times, 1.0 - exp(-delta * 16.0))


## Дрожь и толчок камеры, общие для ходьбы и пушки.
func shake_basis(delta: float) -> Basis:
	_shake = maxf(_shake - delta * 1.9, 0.0)
	_kick = _kick.lerp(Vector2.ZERO, 1.0 - exp(-delta * 7.0))
	_fov_kick = lerpf(_fov_kick, 0.0, 1.0 - exp(-delta * 8.0))
	var t: float = Time.get_ticks_msec() * 0.001 * 17.0
	var a: float = _shake * _shake * 0.030 * Settings.num("sway")
	return Basis.from_euler(Vector3(_kick.y + _noise.get_noise_2d(t, 1.0) * a * 2.0, _kick.x + _noise.get_noise_2d(t, 9.0) * a * 2.0, _noise.get_noise_2d(t, 21.0) * a * 1.6))


func fov_kick() -> float:
	return _fov_kick
