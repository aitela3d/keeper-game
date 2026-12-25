extends Node
## Короткие ролики с настройками игрока. Записывает сам движок, кадр за кадром, вместе со звуком игры:
## godot --path . --windowed --resolution 2560x1440 --write-movie ролик.avi --fixed-fps 60 -- film=harpoon|lamp|stairs|rod|beast cfg=settings.cfg. Без записи: film=sky [part=night] [plan=snow,storm,clear] out=папка
## Печатает номера первого и последнего кадра, лишнее отрезает tools/film/cut.swift.

var main: Node
var opt: Dictionary = {}
var _t: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a: String in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_run.call_deferred()


func _process(delta: float) -> void:
	_t += delta


func wait(secs: float) -> void:
	var till: float = _t + secs
	while _t < till:
		await get_tree().process_frame


func mark(what: String) -> void:
	print("%s: кадр %d, %.1f с" % [what, Engine.get_process_frames(), _t])


## Плавное движение: act получает 0..1 с мягким началом и концом.
func glide(secs: float, act: Callable) -> void:
	var from: float = _t
	while _t < from + secs:
		var k: float = clampf((_t - from) / secs, 0.0, 1.0)
		act.call(k * k * k * (k * (k * 6.0 - 15.0) + 10.0))
		await get_tree().process_frame
	act.call(1.0)


func _run() -> void:
	(load("res://src/dev/photo.gd") as GDScript).like_player(str(opt.get("cfg", "")))
	Settings.values["vol_master"] = 1.0
	Settings.values["vsync"] = false
	Settings.values["fps"] = 0
	main._apply_settings()
	Quality.apply(get_viewport(), main.atmosphere, main.ocean, true)
	for id: String in ["afford", "bite", "gun", "reel", "theft", "watch", "box"]:
		main.state.tell(id)
	main.visits = VisitsModel.new(Data.balance["visits"], main.rng, {})
	print("окно %s, внутри %s" % [get_window().size, Quality.inside(get_viewport().get_visible_rect().size)])
	await call("_" + str(opt["film"]))
	mark("конец")
	await wait(0.2)
	get_tree().quit()


func scene(at: float, weather: String, lamp: int, bought: int, looks: Dictionary = {}) -> void:
	main.clock.minutes = at
	main.weather.change_to(weather, true)
	main.weather.hold_left = 9999.0
	main.lamp.set_level(lamp, true)
	for it: Dictionary in Data.upgrades.items:
		main.state.upgrades[it["id"]] = mini(bought, (it["levels"] as Array).size())
	for id: String in Data.decor.slots:
		main.looks.put(id, str(looks.get(id, "")))
	main.state.stats["hoist"] = 1.0
	main.refit()
	main.atmosphere.apply(at, main.weather, 0.0)
	main.atmosphere.wetness = 1.0 if main.atmosphere.rain > 0.5 else 0.45
	main.ocean.set_state(main.atmosphere.sea_state)


func _angles(gun: Harpoon, p: Vector3) -> Vector2:
	var to: Vector3 = p - gun.eye().origin
	return Vector2(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))


func _point(gun: Harpoon, a: Vector2) -> void:
	gun.look_yaw = a.x + 0.0016 * sin(_t * 1.3)
	gun.look_pitch = a.y + 0.0012 * sin(_t * 1.9 + 1.0)


## Закат, бочка на солнечной дорожке: прицел, выстрел, лебёдка, находка.
func _harpoon() -> void:
	scene(36.3, "clear", 1, 2)
	for it: DriftItem in main.harpoon.items:
		it.position = Vector3(400, 0, 0)
	var gun: Harpoon = main.harpoon
	main.take_gun()
	main.gun_blend = 1.0
	_point(gun, Vector2(-0.10, -0.10))
	var a: float = deg_to_rad(21.0)
	var it: DriftItem = DriftItem.new()
	it.setup({"id": "barrel", "kg": 48.0, "condition": 2, "scrap": 34}, main.ocean, main.fx, Vector3(-sin(a) * 29.0, 0, -cos(a) * 29.0), Vector3(0.45, 0, 0.1), 105.0)
	it.process_mode = Node.PROCESS_MODE_PAUSABLE
	main.add_child(it)
	gun.items.append(it)
	await wait(3.0)
	it._age = 6.0
	it._set_fade(0.0)
	mark("начало")
	await wait(1.0)
	var lead: Callable = func() -> Vector2:
		return _angles(gun, it.global_position + Vector3.UP * it.radius * 0.3 + it.velocity * it.global_position.distance_to(gun.muzzle()) / float(Data.balance["harpoon"]["speed"]))
	var from: Vector2 = Vector2(gun.look_yaw, gun.look_pitch)
	await glide(2.6, func(k: float) -> void: _point(gun, from.lerp(lead.call(), k)))
	main.aiming = true
	await glide(1.5, func(_k: float) -> void: _point(gun, lead.call()))
	main.fire()
	mark("выстрел")
	while gun.phase == Harpoon.FLY:
		await get_tree().process_frame
	main.aiming = false
	main.auto_fire = true
	print("попал: ", gun.phase == Harpoon.REEL)
	var now: Vector2 = Vector2(gun.look_yaw, gun.look_pitch)
	while gun.phase == Harpoon.REEL:
		var d: float = get_process_delta_time()
		var want: Vector2 = _angles(gun, it.global_position) if is_instance_valid(it) else now
		want.y = clampf(want.y + 0.10, -0.55, 0.05)
		now = now.lerp(want, 1.0 - exp(-d * 1.8))
		_point(gun, now)
		await get_tree().process_frame
	mark("поднято")
	await wait(3.2)


## Ночь: рычаг лампы в два приёма, фонарь разгорается, луч уходит в море.
func _lamp() -> void:
	scene(48.0, "overcast", 0, 2)
	main.state.upgrades["light.searchlights"] = 0
	main.refit()
	var pl: Player = main.player
	pl.place(Vector3(2.15, 24.05, -3.15), 0.0)
	var eye: Callable = func(p: Vector3) -> Vector2:
		var to: Vector3 = p - pl.cam.global_position
		return Vector2(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))
	await wait(0.5)
	var a: Vector2 = eye.call(Vector3(0.75, 25.45, -1.7))
	pl.yaw = a.x
	pl.pitch = a.y
	await wait(2.5)
	mark("начало")
	await wait(1.1)
	main.lamp.heading = 2.2
	main.use()
	mark("вполсилы")
	var b: Vector2 = eye.call(Vector3(0.45, 26.15, -0.9))
	await wait(0.7)
	await glide(1.7, func(k: float) -> void:
		pl.yaw = lerp_angle(a.x, b.x, k)
		pl.pitch = lerpf(a.y, b.y, k))
	await wait(0.5)
	main.pull_lever()
	main.lamp.heading = 0.35
	mark("полный луч")
	await wait(2.4)
	# Вид с моря: луч обходит туман и проходит прямо над зрителем.
	var cam: Camera3D = Camera3D.new()
	cam.far = 2500.0
	cam.fov = 38.0
	main.add_child(cam)
	cam.make_current()
	main.hud.visible = false
	main.lamp.heading = deg_to_rad(-88.0)
	mark("снаружи")
	var from: float = _t
	while _t < from + 7.4:
		var k: float = (_t - from) / 7.4
		cam.look_at_from_position(Vector3(30, 4.6, 66).lerp(Vector3(27.5, 5.0, 60), k), Vector3(1.5, 14.5, 0), Vector3.UP)
		await get_tree().process_frame


func _go(to: Vector3, near: float = 0.30, soft: float = 0.12) -> void:
	var pl: Player = main.player
	var till: float = _t + 9.0
	Input.action_press("move_forward")
	while _t < till:
		var d: Vector3 = to - pl.global_position
		d.y = 0.0
		if d.length() < near:
			break
		pl.yaw = lerp_angle(pl.yaw, atan2(-d.x, -d.z), soft)
		await get_tree().physics_frame
	Input.action_release("move_forward")


func _climb(y: float) -> void:
	var pl: Player = main.player
	var till: float = _t + 30.0
	Input.action_press("move_forward")
	while _t < till and pl.global_position.y < y:
		var a: float = atan2(-pl.global_position.z, pl.global_position.x) + PI * 0.5
		pl.yaw = lerp_angle(pl.yaw, atan2(-cos(a), sin(a)), 0.25)
		await get_tree().physics_frame
	Input.action_release("move_forward")


## Шторм: по винтовой лестнице от середины башни на галерею.
func _stairs() -> void:
	scene(float(opt.get("at", "36.9")), str(opt.get("weather", "rain")), 2, 2)
	main.state.upgrades["light.searchlights"] = 0
	main.refit()
	var pl: Player = main.player
	pl.place(Vector3(-1.4, 8.05, 0.0), 0.0)
	await wait(0.3)
	await _go(Colliders.at(1.42, 200.0, 8.0), 0.3, 1.0)
	await _climb(float(opt.get("from", "15.0")) - 0.6)
	mark("начало")
	await _climb(23.98)
	mark("наверху")
	await _go(Colliders.at(1.5, 30.0, 24.0), 0.4)
	await _go(Colliders.at(3.3, 38.0, 24.0), 0.4)
	mark("на галерее")
	var a: Vector2 = Vector2(pl.yaw, pl.pitch)
	Input.action_press("move_forward")
	await wait(0.2)
	Input.action_release("move_forward")
	await glide(2.8, func(k: float) -> void:
		pl.yaw = lerp_angle(a.x, float(opt.get("yaw", "0.40")), k)
		pl.pitch = lerpf(a.y, -0.05, k))
	await wait(3.2)


## Снег и льдины: заброс, колокольчик, вываживание, рыба.
func _rod() -> void:
	scene(20.0, "snow", 0, 2)
	main.rod.roll_fish = func() -> Dictionary: return {"id": "cod", "kg": 4.6, "condition": 0, "scrap": 22}
	var pl: Player = main.player
	pl.place(Vector3(-15.9, 1.55, 0.9), PI * 0.5)
	pl.pitch = 0.02
	await wait(2.0)
	mark("начало")
	await wait(0.7)
	main.use()
	while main.rod.phase != Rod.WAIT:
		await get_tree().process_frame
	mark("поплавок")
	await wait(1.6)
	main.rod._t = 9999.0
	while main.rod.phase != Rod.BITE:
		await get_tree().process_frame
	mark("клюёт")
	await wait(1.3)
	main.use()
	while main.rod.phase == Rod.FIGHT:
		main.auto_fire = main.rod.fight.tension < lerpf(main.rod.fight.lo, main.rod.fight.hi, 0.6)
		await get_tree().process_frame
	mark("вытащил")
	while main.rod.phase == Rod.LAND:
		await get_tree().process_frame
	await wait(2.4)


## Ночь: луч находит чудище, прицел, выстрел.
func _beast() -> void:
	scene(50.0, str(opt.get("weather", "overcast")), 2, int(opt.get("bought", "3")))
	main.state.upgrades["harpoon.tip"] = 5
	main.state.upgrades["harpoon.barrel"] = 5
	main.state.upgrades["light.searchlights"] = 0
	main.refit()
	for it: DriftItem in main.harpoon.items:
		it.position = Vector3(400, 0, 0)
	var gun: Harpoon = main.harpoon
	main.take_gun()
	main.gun_blend = 1.0
	_point(gun, Vector2(0.62, -0.26))
	main.lamp.heading = 0.62
	main.lamp.dip = main.lamp.low
	var c: Creature = main.spawn_creature(deg_to_rad(float(opt.get("side", "6"))), float(opt.get("dist", "44")), str(opt.get("who", "n1")))
	await wait(float(opt.get("age", "3.5")))
	mark("начало")
	var lift: Vector3 = Vector3.UP * float(opt.get("up", "0"))
	await wait(0.8)
	var from: Vector2 = Vector2(gun.look_yaw, gun.look_pitch)
	await glide(3.4, func(k: float) -> void: _point(gun, from.lerp(_angles(gun, c.focus() + lift), k)))
	main.aiming = true
	await glide(2.6, func(_k: float) -> void: _point(gun, _angles(gun, c.focus() + lift)))
	print("чудище: %s, расстояние %.0f, жизнь %.0f" % [c.focus(), c.distance(), c.hp])
	var hp: float = c.hp
	main.fire()
	mark("выстрел")
	var now: Vector2 = Vector2(gun.look_yaw, gun.look_pitch)
	while gun.phase == Harpoon.FLY:
		await get_tree().process_frame
	print("попал: ", not is_instance_valid(c) or c.hp < hp or c.dying, ", прогнано: ", is_instance_valid(c) and c.dying)
	var zoomed: float = _t + 3.4
	var till: float = _t + 5.6
	while _t < till:
		if _t > zoomed:
			main.aiming = false
		if is_instance_valid(c) and not c.gone:
			var want: Vector2 = _angles(gun, c.focus() + lift)
			want.y = clampf(want.y, -0.7, 0.0)
			now = now.lerp(want, 1.0 - exp(-get_process_delta_time() * 1.2))
		_point(gun, now)
		await get_tree().process_frame


## Проверка глазами, без записи: погода меняется несколько раз, в том числе с просьбой посреди перехода,
## затем ночью сама приходит заказанная по часам игры редкость. Снимки в out=папка, печатает самый резкий шаг картинки.
func _sky() -> void:
	var cam: Camera3D = Camera3D.new()
	cam.far = 2500.0
	cam.fov = 62.0
	main.add_child(cam)
	cam.make_current()
	cam.look_at_from_position(Vector3(30, 4.6, 66), Vector3(1.5, 19.0, 0), Vector3.UP)
	main.hud.visible = false
	var night: bool = opt.get("part", "") == "night"
	scene(41.5 if night else 14.0, "overcast", 0, 2)
	var w: WeatherModel = main.weather
	var m: EventsModel = main.events.model
	m.active = {}
	m.chosen = {}
	m.wait = 99999.0
	main.state.events = {}
	main.state.played_seconds = 5.0 * 3600.0 if night else 0.0
	var plan: Array = [] if night else [["rain", 1.0], ["overcast", 0.5], ["clear", 1.0], ["snow", 1.0]]
	if opt.has("plan"):
		plan = Array(str(opt["plan"]).split(",")).map(func(k: String) -> Array: return [k, 1.0])
	var small: Image = null
	var last: Image = null
	var worst: float = 0.0
	var n: int = 0
	var next: float = 0.0
	var shot: float = 0.0
	var till: float = _t + float(opt.get("secs", "200" if night else "460"))
	await wait(1.0)
	while _t < till:
		if not plan.is_empty() and w._queued == "" and (w.blend >= 1.0 or w.blend >= float(plan[0][1])):
			if w.blend >= 1.0 or float(plan[0][1]) < 1.0:
				w.change_to(plan.pop_front()[0])
				w.hold_left = 9999.0
		if _t >= next:
			next = _t + 0.5
			await RenderingServer.frame_post_draw
			var img: Image = get_viewport().get_texture().get_image()
			if _t >= shot:
				shot = _t + (12.0 if night else 26.0)
				var s: Image = img.duplicate()
				s.resize(748, 470, Image.INTERPOLATE_LANCZOS)
				s.save_png("%s/%s_%02d.png" % [opt["out"], opt.get("part", "day"), n])
				print("%02d: %.0f с, %s>%s %.2f, явление %s %.2f" % [n, _t, w.current, w.target, w.blend, m.active.get("id", "нет"), m.k])
				n += 1
			var whole: Image = img.duplicate()
			whole.resize(748, 470, Image.INTERPOLATE_BILINEAR)
			img.resize(32, 20, Image.INTERPOLATE_BILINEAR)
			img.convert(Image.FORMAT_RGBF)
			if small:
				var d: float = 0.0
				for i: int in 640:
					var a: Color = img.get_pixel(i % 32, i / 32)
					var b: Color = small.get_pixel(i % 32, i / 32)
					d += absf(a.get_luminance() - b.get_luminance())
				if d / 640.0 > 0.05:
					last.save_png("%s/step_%04d_a.png" % [opt["out"], int(_t)])
					whole.save_png("%s/step_%04d_b.png" % [opt["out"], int(_t)])
					print("   рывок %.3f на %.1f с" % [d / 640.0, _t])
				if d / 640.0 > worst:
					worst = d / 640.0
					print("   шаг картинки %.4f на %.1f с" % [worst, _t])
			small = img
			last = whole
		await get_tree().process_frame


## Проверка: объёмный туман включается и выключается (так бывает при смене погоды и на пороге комнат), небо не должно вспыхивать.
func _flip() -> void:
	var cam: Camera3D = Camera3D.new()
	cam.far = 2500.0
	cam.fov = 62.0
	main.add_child(cam)
	cam.make_current()
	cam.look_at_from_position(Vector3(30, 4.6, 66), Vector3(1.5, 40.0, 0), Vector3.UP)
	main.hud.visible = false
	scene(14.0, str(opt.get("weather", "rain")), 0, 2)
	await wait(1.5)
	var bad: int = 0
	var flips: int = 0
	var usual: float = -1.0
	var worst: float = 0.0
	for i: int in 480:
		if i % 24 == 12:
			main.atmosphere.fog_off = not main.atmosphere.fog_off
			flips += 1
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		img = img.get_region(Rect2i(0, 0, img.get_width(), img.get_height() / 4))
		img.resize(8, 2, Image.INTERPOLATE_BILINEAR)
		var l: float = 0.0
		for x: int in 16:
			l += img.get_pixel(x % 8, x / 8).get_luminance() / 16.0
		if usual < 0.0:
			usual = l
		worst = maxf(worst, absf(l - usual))
		if absf(l - usual) > 0.06:
			bad += 1
			if bad <= 6:
				print("кадр %d после переключения: небо %.3f вместо %.3f" % [i % 24 - 12, l, usual])
		await get_tree().process_frame
	print("переключений %d, кадров с чужим небом %d, самое большое отличие %.3f" % [flips, bad, worst])
