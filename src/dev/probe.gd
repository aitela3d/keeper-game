extends Node
## Проверка настоящего запуска: нажимает клавиши и мышь как человек, без режима проверок.

var main: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _key(code: Key, seconds: float = 0.08) -> void:
	for down: bool in [true, false]:
		var e: InputEventKey = InputEventKey.new()
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		if down:
			await _wait(seconds)


func _button(down: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = get_viewport().get_visible_rect().size * 0.5
	Input.parse_input_event(e)


func _move(rel: Vector2) -> void:
	var e: InputEventMouseMotion = InputEventMouseMotion.new()
	e.relative = rel
	Input.parse_input_event(e)


func _snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://docs/shots/tmp/probe_%s.png" % id)


var _worst: float = 0.0
var _last: int = 0


func _process(_d: float) -> void:
	var now: int = Time.get_ticks_usec()
	if _last > 0:
		_worst = maxf(_worst, (now - _last) / 1000.0)
	_last = now


func _hitch(what: String) -> void:
	print("  самая долгая заминка, %s: %.0f мс" % [what, _worst])
	_worst = 0.0


## Прицел чуть впереди плывущего предмета.
func _lead(it: DriftItem) -> void:
	for i: int in 5:
		var e: Transform3D = main.harpoon.eye()
		var to: Vector3 = it.global_position + it.velocity * 0.4 + Vector3.UP * it.radius * 0.3 - e.origin
		main.harpoon.look_yaw = atan2(-to.x, -to.z)
		main.harpoon.look_pitch = atan2(to.y, Vector2(to.x, to.z).length())


func _run() -> void:
	if OS.get_environment("SMOTRITEL_PROBE") == "window":
		await _wait(6.5)
		print("окно через 6 с: %s" % get_window().size)
		main._quit()
		return
	print("до начала игры прошло %.1f с" % (Time.get_ticks_msec() / 1000.0))
	print("старт: минута %.1f, находок %d, лампа %d, окно %s, мышь %d" % [main.clock.minutes, main.state.collection.size(), main.lamp.level, get_window().size, Input.mouse_mode])
	await _wait(3.0)
	_hitch("появление")
	await _snap("start")
	var p0: Vector3 = main.player.global_position
	await _key(KEY_W, 0.35)
	print("шаг вперёд: %.2f м" % p0.distance_to(main.player.global_position))
	main.player.place(Vector3(-0.9, 24.05, -2.9), -0.4)
	await _wait(0.4)
	await _snap("prompt")
	await _key(KEY_E)
	await _wait(0.8)
	print("за пушкой: ", main.at_gun)
	var y0: float = main.harpoon.look_yaw
	_move(Vector2(120, 0))
	await _wait(0.2)
	print("мышь повернула прицел на %.3f рад" % (main.harpoon.look_yaw - y0))
	main._spawn_item(true)
	var it: DriftItem = main.harpoon.items[-1]
	it.position = Vector3(6, 0, -34)
	await _wait(0.3)
	_button(true)
	await _wait(0.8)
	_lead(it)
	await _wait(0.05)
	await _snap("aim")
	await _wait(0.2)
	_worst = 0.0
	_lead(it)
	await _wait(0.03)
	_button(false)
	await _wait(1.2)
	print("после выстрела состояние %d (2 = тянет)" % main.harpoon.phase)
	_hitch("прицел и выстрел")
	await _snap("reel")
	await _wait(0.2)
	_worst = 0.0
	var t: float = 0.0
	while main.harpoon.phase == Harpoon.REEL and t < 16.0:
		await _wait(0.1)
		t += 0.1
	print("тянули %.1f с, состояние %d, предмет %s %.0f кг" % [t, main.harpoon.phase, it.roll["id"], it.roll["kg"]])
	if OS.get_environment("SMOTRITEL_PROBE") == "quit":
		main._quit()
		return
	await _wait(1.0)
	_hitch("подъём и показ")
	await _snap("catch")
	await _wait(2.5)
	print("состояние перед журналом %d" % main.harpoon.phase)
	print("в журнале: ", main.state.collection)
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	print("меню открыто: %s, пауза: %s" % [main.menu.visible, get_tree().paused])
	await _snap("menu")
	main.menu._close()
	await _wait(0.5)
	print("после меню пауза: ", get_tree().paused)
	main._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	print("размер окна в конце: %s, картинка %.2f" % [get_window().size, get_viewport().scaling_3d_scale])
	print("окно неактивно: пауза %s, кадров до %d" % [get_tree().paused, Engine.max_fps])
	main._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	print("окно снова активно: пауза %s, кадров до %d" % [get_tree().paused, Engine.max_fps])
	main._quit()
