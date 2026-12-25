extends Node
## Автопрогон без участия человека.
## -- auto            проверка игры: стрельба, лебёдка, ходьба, рычаг, комнаты
## -- bench=worst     замер кадра в худшей сцене (или day)

var main: Node
var _log: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a: PackedStringArray = OS.get_cmdline_user_args()
	set_process("rhythm" in a)
	if "spikes" in a:
		main.rehearse = true
		_spikes.call_deferred()
	# Зависший прогон закрывает себя сам. Без картинки время идёт быстрее, там следит вызывающая команда.
	if DisplayServer.get_name() != "headless":
		get_tree().create_timer(75.0).timeout.connect(func() -> void:
			say("время вышло")
			get_tree().quit())
	if "lang=en" in a or a[0] == "auto=words":
		var words: Node = (load("res://src/dev/words.gd") as GDScript).new()
		words.main = main
		add_child(words)
		if a[0] == "auto=words":
			words.walk.call_deferred()
			return
		Settings.put.call_deferred("language", "en")
	if a[0] == "auto":
		_auto.call_deferred()
	elif a[0] == "auto=walk":
		_walk.call_deferred()
	elif a[0] == "auto=look":
		_look.call_deferred()
	elif a[0] == "auto=sound":
		_sound.call_deferred()
	elif a[0] == "auto=drops":
		_drops.call_deferred()
	elif a[0] == "auto=mood":
		_mood.call_deferred()
	elif a[0] == "auto=hour":
		_hour.call_deferred()
	elif a[0] == "auto=views":
		_views.call_deferred()
	elif a[0] == "auto=buy":
		_buy_all.call_deferred()
	elif a[0] == "auto=dock":
		_dock.call_deferred()
	elif a[0] == "auto=zoo":
		_zoo.call_deferred()
	elif a[0] == "auto=hunt":
		_hunt.call_deferred()
	elif a[0] == "auto=leave":
		_leave.call_deferred()
	elif a[0] == "auto=lives":
		_lives.call_deferred()
	elif a[0] == "auto=sky":
		_sky.call_deferred()
	elif a[0] == "auto=story":
		_story.call_deferred()
	elif a[0] == "auto=solid":
		_solid.call_deferred()
	elif a[0] == "auto=taps":
		_taps.call_deferred()
	elif a[0] == "auto=heard":
		_heard.call_deferred()
	elif a[0] == "auto=guests":
		_guests.call_deferred()
	elif a[0] == "auto=beasts":
		_beasts.call_deferred()
	elif a[0] == "auto=bench":
		_bench_shots.call_deferred()
	elif a[0] == "auto=looks":
		_try_looks.call_deferred()
	elif a[0] == "auto=loads":
		_loads.call_deferred()
	elif a[0] == "auto=spin":
		_spin.call_deferred()
	elif a[0] == "auto=ui":
		_ui.call_deferred()
	elif a[0].begins_with("bench=levels"):
		_levels.call_deferred()
	elif a[0].begins_with("bench=ab_"):
		_ab.call_deferred(a[0].trim_prefix("bench=ab_"))
	else:
		_bench.call_deferred(a[0].get_slice("=", 1), a)


## rhythm: живая игра на весь экран без снимков, в конце печатает ровность кадров и все рывки.
var _beat: PackedInt32Array = PackedInt32Array()
var _where: PackedStringArray = PackedStringArray()
var _last: int = 0
## Где идёт проверка: подпись к рывку.
var _spot_name: String = ""


## spikes: в ускоренной игре без картинки печатает кадры, где процессор думал дольше обычного, и что тогда было.
func _spikes() -> void:
	var before: int = Time.get_ticks_usec()
	var was: Dictionary = {}
	while true:
		await get_tree().process_frame
		var t: int = Time.get_ticks_usec()
		var now: Dictionary = {"зв": main.sound.get_child_count(), "предметы": main.harpoon.items.size(), "чудища": main.harpoon.creatures.size(), "погода": main.weather.target, "место": main.space, "фаза": main.clock.phase(), "музыка": str(main.sound.get("_track")), "удочка": main.rod.phase, "запись": snappedf(main._save_left, 0.1), "событие": is_instance_valid(main.story) and main.story.get("busy") == true}
		if t - before > 6000 and Engine.get_process_frames() > 200:
			var diff: PackedStringArray = []
			for k: String in now:
				if was.get(k) != now[k] and k != "запись":
					diff.append("%s %s→%s" % [k, was.get(k), now[k]])
			print("   пик %.1f мс, %.1f мин: %s, до записи %s" % [(t - before) / 1000.0, main.clock.minutes, ", ".join(diff), now["запись"]])
		was = now
		before = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	var t: int = Time.get_ticks_usec()
	# Первые две секунды окно разворачивается, это не игра.
	if _last > 0 and Engine.get_process_frames() > 150:
		_beat.append(t - _last)
		if t - _last > 25000:
			var at: Vector3 = main.player.global_position
			_where.append("%s %.0f с: %.0f мс (%s %.1f %.1f %.1f)" % [_spot_name, t / 1e6, (t - _last) / 1000.0, ("у орудия, ход %d, %.2f с" % [main.gun.phase, main.gun._timer]) if main.at_gun else "%s, удочка %d" % [main.space, main.rod.phase], at.x, at.y, at.z])
	_last = t


func _exit_tree() -> void:
	if _beat.is_empty():
		return
	var all: PackedInt32Array = _beat.duplicate()
	all.sort()
	var sum: float = 0.0
	for v: int in all:
		sum += v
	print("ровность: кадров %d, в среднем %.1f к/с, 1%% худших %.1f мс, самый долгий %.1f мс, дольше 25 мс: %d" % [all.size(), all.size() / sum * 1e6, all[int(all.size() * 0.99)] / 1000.0, all[-1] / 1000.0, _where.size()])
	for w: String in _where:
		print("   рывок ", w)


func say(t: String) -> void:
	print(t)
	_log.append(t)


func wait(frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame


func _snap(id: String) -> void:
	if is_processing():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://docs/shots/tmp/auto_%s.png" % id)


func _window(w: int, h: int) -> void:
	if is_processing():
		for i: int in 8:
			get_window().mode = Window.MODE_FULLSCREEN
			await wait(20)
			if get_window().size.x > 2000:
				break
			get_window().mode = Window.MODE_WINDOWED
			await wait(10)
		# Как при настоящем запуске: сначала заставка с подготовкой, потом игра.
		await main._warm()
		_take_set(OS.get_cmdline_user_args())
		main.rehearse = true
		if "mine" in OS.get_cmdline_user_args():
			_like_mine()
		await wait(30)
		_beat.clear()
		_where.clear()
		return
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(w, h)


## Маяк, каким он бывает в середине игры: часть улучшений, сменённая отделка.
func _like_mine() -> void:
	for it: Dictionary in Data.upgrades.items:
		main.state.upgrades[it["id"]] = mini(2, (it["levels"] as Array).size())
	for id: String in Data.decor.slots:
		main.state.coins = 99999
		Data.decor.buy(main.state, id, Data.decor.slots[id]["options"][-1]["id"])
	main.looks.all(main.state)
	main.refit()


## Сколько длится появление каждой вещи и каждого чудища. -- auto=loads
func _loads() -> void:
	await main._warm()
	await wait(30)
	for turn: int in 2:
		var out: Array = []
		for f: Dictionary in Data.all_finds:
			var t: int = Time.get_ticks_usec()
			var it: DriftItem = DriftItem.new()
			it.setup({"id": f["id"], "kg": 5.0, "condition": 1, "scrap": 0}, main.ocean, main.fx, Vector3(0, 0, -26), Vector3.ZERO, 105.0)
			main.add_child(it)
			out.append([snappedf((Time.get_ticks_usec() - t) / 1000.0, 0.1), f["group"] if f["group"] != "story" else "strange"])
			await wait(2)
			it.queue_free()
			await wait(2)
		for d: Dictionary in Data.creatures:
			var t: int = Time.get_ticks_usec()
			var c: Creature = main.spawn_creature(0.1, 30.0, d["id"])
			out.append([snappedf((Time.get_ticks_usec() - t) / 1000.0, 0.1), "чудище"])
			await wait(2)
			main.harpoon.creatures.erase(c)
			c.queue_free()
			await wait(2)
		out.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		say("круг %d: дольше всего %s; дольше 3 мс: %d из %d" % [turn + 1, out.slice(0, 8), out.filter(func(x: Array) -> bool: return x[0] > 3.0).size(), out.size()])
	for e: Dictionary in main.events.model.all():
		if not e.has("act"):
			continue
		var worst: float = 0.0
		var t0: int = Time.get_ticks_usec()
		main.events._begin(e)
		var begun: float = (Time.get_ticks_usec() - t0) / 1000.0
		for i: int in 40:
			t0 = Time.get_ticks_usec()
			main.events._act.age += 0.5
			main.events._act.tick(0.016, 1.0)
			worst = maxf(worst, (Time.get_ticks_usec() - t0) / 1000.0)
			await wait(1)
		main.events._end(e)
		say("событие: начало %.1f мс, худший кадр %.1f мс" % [begun, worst])
	say("память графики %d МБ" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576))
	var hold: Array = []
	for f: Dictionary in Data.all_finds:
		hold.append(load(Data.model_path(f)))
	await wait(30)
	say("память графики, если держать все вещи: %d МБ" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576))
	get_tree().quit()


## Очень резкие движения мышью: за орудием, на галерее, на лестнице и в комнатах. -- auto=spin rhythm mine
func _spin() -> void:
	await _window(1200, 754)
	var turn: Callable = func(seconds: float, period: float, wide: float) -> void:
		var t: float = 0.0
		while t < seconds:
			var d: float = get_process_delta_time()
			var e: InputEventMouseMotion = InputEventMouseMotion.new()
			e.relative = Vector2(cos(t * TAU / period) * wide, sin(t * TAU / period * 0.7) * wide * 0.2) * d
			if main.at_gun:
				main.gun.look(e.relative, 1.0, main.player.cam.fov)
			else:
				main.player.look(e.relative)
				main.rifle.look(e.relative)
			t += d
			await get_tree().process_frame
	for at: float in [18.0, 48.0]:
		main.clock.minutes = at
		main.lamp.set_level(2 if at > 40.0 else 0)
		main.player.place(Vector3(-0.6, 24.05, -3.2), 0.0)
		await wait(20)
		_spot_name = "день, орудие" if at < 40.0 else "ночь, орудие"
		main.take_gun()
		await turn.call(5.0, 0.8, 9000.0)
		main.aiming = true
		await turn.call(2.0, 0.6, 9000.0)
		main.aiming = false
		await turn.call(2.0, 0.4, 9000.0)
		main.leave_gun()
		for p: Array in [["галерея", Vector3(2.4, 24.05, 2.2)], ["лестница", Vector3(1.42, 14.4, 0.3)], ["витрина", Vector3(-4.0, 20.65, 0.0)], ["мастерская", Vector3(0.0, 8.05, -4.4)], ["причал", Vector3(-15.5, 1.55, 0.0)]]:
			main.player.place(p[1], 0.0)
			_spot_name = p[0]
			await turn.call(2.0, 0.5, 9000.0)
	get_tree().quit()


func _aim_at(p: Vector3) -> void:
	for i: int in 6:
		var e: Transform3D = main.harpoon.eye()
		var to: Vector3 = p - e.origin
		main.harpoon.look_yaw = clampf(atan2(-to.x, -to.z), -Harpoon.YAW_LIMIT, Harpoon.YAW_LIMIT)
		main.harpoon.look_pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), Harpoon.PITCH_MIN, Harpoon.PITCH_MAX)


func _auto() -> void:
	await _window(1200, 674)
	get_viewport().scaling_3d_scale = 0.6
	main.clock.minutes = 35.0
	main.weather.change_to("overcast", true)
	await wait(20)
	await _snap("spawn")
	main.take_gun()
	await wait(40)
	var gun: Harpoon = main.harpoon
	var hits: int = 0
	var shots: int = 0
	var t0: int = Time.get_ticks_msec()
	while hits < 3 and shots < 8:
		var best: DriftItem = null
		for it: DriftItem in gun.items:
			var flat: float = Vector2(it.global_position.x, it.global_position.z).length()
			var side: float = absf(atan2(it.global_position.x, -it.global_position.z))
			if not it.hooked and flat < 52.0 and side < 1.2 and (best == null or flat < Vector2(best.global_position.x, best.global_position.z).length()):
				best = it
		if best == null:
			main._spawn_item(true)
			await wait(3)
			continue
		var lead: float = best.global_position.distance_to(gun.muzzle()) / float(Data.balance["harpoon"]["speed"])
		_aim_at(best.global_position + Vector3.UP * best.radius * 0.3 + best.velocity * lead)
		await wait(14)
		_aim_at(best.global_position + Vector3.UP * best.radius * 0.3 + best.velocity * lead)
		await wait(2)
		if shots == 0:
			await _snap("aim")
		shots += 1
		main.fire()
		await wait(4)
		if shots == 1:
			await _snap("fly")
		while gun.phase == Harpoon.FLY:
			await get_tree().process_frame
		if gun.phase == Harpoon.REEL:
			hits += 1
			var id: String = best.roll["id"]
			var begun: int = Time.get_ticks_msec()
			main.auto_fire = true
			var stage: int = 0
			while gun.phase == Harpoon.REEL:
				if stage == 0 and gun.reel_t > 0.25 or stage == 1 and gun.reel_t > 0.62 or stage == 2 and gun.reel_t > 0.93:
					stage += 1
					if hits <= 2:
						await _snap("reel%d_%d" % [hits, stage])
				await get_tree().process_frame
			main.auto_fire = false
			say("поднято: %s, %s кг, тянул %.1f с" % [id, best.roll["kg"], (Time.get_ticks_msec() - begun) / 1000.0])
			await wait(40)
			await _snap("show%d" % hits)
			while gun.phase != Harpoon.READY:
				await get_tree().process_frame
		else:
			say("мимо: %s" % best.roll["id"])
			while gun.phase != Harpoon.READY:
				await get_tree().process_frame
	say("выстрелов %d, попаданий %d, %.0f с" % [shots, hits, (Time.get_ticks_msec() - t0) / 1000.0])
	main.leave_gun()
	say("находок в журнале %d, монет %d, лома %d" % [main.state.collection.size(), main.state.coins, main.state.scrap])
	get_tree().quit()


# --- Ходьба: вниз до причала через обе комнаты и обратно

func _go(to: Vector3, limit: float = 8.0, near: float = 0.30) -> bool:
	var pl: Player = main.player
	var t: float = 0.0
	Input.action_press("move_forward")
	while t < limit:
		var d: Vector3 = to - pl.global_position
		d.y = 0.0
		if d.length() < near:
			Input.action_release("move_forward")
			return true
		pl.yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
	Input.action_release("move_forward")
	say("  застрял по пути к %s, стою на %s" % [to, pl.global_position])
	return false


## По винтовой лестнице до высоты y.
func _stairs(y: float, up: bool, limit: float = 14.0) -> bool:
	var pl: Player = main.player
	var t: float = 0.0
	Input.action_press("move_forward")
	while t < limit:
		if (pl.global_position.y >= y) if up else (pl.global_position.y <= y):
			Input.action_release("move_forward")
			return true
		var a: float = atan2(-pl.global_position.z, pl.global_position.x) + (PI * 0.5 if up else -PI * 0.5)
		pl.yaw = atan2(-cos(a), sin(a))
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
	Input.action_release("move_forward")
	say("  застрял на лестнице, стою на %s, цель y=%.1f" % [pl.global_position, y])
	return false


func _snap_at(id: String, look: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var pl: Player = main.player
	var d: Vector3 = look - pl.cam.global_position
	pl.yaw = atan2(-d.x, -d.z)
	pl.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await wait(25)
	await _snap(id)


func _walk() -> void:
	if DisplayServer.get_name() != "headless":
		await _window(1200, 674)
		get_viewport().scaling_3d_scale = 0.6
	main.clock.minutes = 25.0
	main.weather.change_to("overcast", true)
	await wait(10)
	var ok: bool = true
	var door: Vector3 = Colliders.at(1.0, 38.0, 24.0)
	ok = await _go(Colliders.at(3.2, 38.0, 24.0)) and ok
	await _snap_at("w_door", Vector3(0, 24.9, 0))
	ok = await _go(Colliders.at(1.45, 36.0, 24.0)) and ok
	await _snap_at("w_drum", Vector3(-1.0, 23.2, 0.6))
	ok = await _go(Colliders.at(1.42, 14.0, 24.0), 8.0, 0.2) and ok
	ok = await _stairs(20.75, false) and ok
	await _snap_at("w_stairs", main.player.global_position + Vector3(0.6, -0.6, -1.0))
	ok = await _go(Colliders.at(1.5, 180.0, 20.6)) and ok
	ok = await _go(Vector3(-3.4, 20.6, 0.0)) and ok
	await _snap_at("w_card", Vector3(-6.2, 22.0, 0))
	say("комната с витриной: место «%s», высота %.2f" % [main.space, main.player.global_position.y])
	ok = await _go(Vector3(-1.5, 20.6, 0.0)) and ok
	ok = await _stairs(18.0, false) and ok
	# Снизу в комнату, как идёт человек: подняться до площадки, повернуть к двери, войти.
	ok = await _stairs(20.58, true) and ok
	var up: int = Engine.get_physics_frames()
	ok = await _go(Vector3(-3.4, 20.6, 0.0), 3.0) and ok
	say("с площадки в комнату: %.1f с" % (float(Engine.get_physics_frames() - up) / Engine.physics_ticks_per_second))
	ok = await _go(Vector3(-1.5, 20.6, 0.0)) and ok
	ok = await _stairs(8.15, false) and ok
	ok = await _go(Vector3(0.0, 8.0, -1.4)) and ok
	ok = await _go(Vector3(0.0, 8.0, -4.4)) and ok
	await _snap_at("w_shop", Vector3(0.2, 9.0, -7.2))
	await _snap_at("w_bed", Vector3(2.2, 8.7, -3.4))
	say("мастерская: место «%s», подсказка «%s»" % [main.space, main._spot().get("text", "")])
	ok = await _go(Vector3(0.0, 8.0, -1.3)) and ok
	ok = await _go(Vector3(-1.4, 8.0, 0.0)) and ok
	ok = await _go(Vector3(-5.0, 8.0, 0.0)) and ok
	await _snap_at("w_deck", Vector3(0, 13.0, 0))
	ok = await _go(Vector3(-10.0, 8.0, 0.0)) and ok
	await _snap_at("w_trap", Vector3(-14, 1.5, 0))
	ok = await _go(Vector3(-15.5, 1.5, 0.0)) and ok
	await _snap_at("w_dock", Vector3(-4, 5.0, 2.0))
	say("причал: высота %.2f" % main.player.global_position.y)
	# Обратно без остановок, на время.
	Input.action_press("run")
	var t0: int = Engine.get_physics_frames()
	ok = await _go(Vector3(-13.6, 1.5, 0.0)) and ok
	ok = await _go(Vector3(-5.0, 8.0, 0.0), 9.0, 0.6) and ok
	ok = await _go(Vector3(-1.5, 8.0, 0.0), 5.0, 0.4) and ok
	ok = await _go(Colliders.at(1.42, 200.0, 8.0), 5.0, 0.3) and ok
	ok = await _stairs(23.98, true) and ok
	ok = await _go(Colliders.at(1.5, 30.0, 24.0), 5.0, 0.4) and ok
	ok = await _go(Colliders.at(3.3, 38.0, 24.0), 5.0, 0.4) and ok
	ok = await _go(Vector3(-0.6, 24.0, -3.2), 6.0, 0.4) and ok
	Input.action_release("run")
	var ran: float = float(Engine.get_physics_frames() - t0) / Engine.physics_ticks_per_second
	main.player.yaw = 0.0
	main.player.pitch = -0.2
	await wait(3)
	say("причал -> пушка бегом: %.1f с, подсказка «%s»" % [ran, main._spot().get("text", "")])
	await _snap_at("w_gun", Vector3(0, 25.0, -4.0))
	say("маршрут пройден: %s" % ("да" if ok else "НЕТ"))
	get_tree().quit()


# --- Снимки всех находок на воде и меню

func _look() -> void:
	await _window(1200, 674)
	get_viewport().scaling_3d_scale = 1.0
	main.clock.minutes = 22.0
	main.weather.change_to("overcast", true)
	for it: DriftItem in main.harpoon.items:
		it.position = Vector3(400, 0, 0)
	var cam: Camera3D = Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	main.hud.visible = false
	var i: int = 0
	for f: Dictionary in Data.finds:
		var it: DriftItem = DriftItem.new()
		it.setup({"id": f["id"], "kg": 5.0, "condition": i % 4, "scrap": 1}, main.ocean, main.fx, Vector3(-30, 0, -30), Vector3.ZERO, 105.0)
		add_child(it)
		await wait(8)
		it._age = 5.0
		it._set_fade(0.0)
		cam.make_current()
		cam.look_at_from_position(it.global_position + Vector3(2.6, 1.9, 3.4), it.global_position + Vector3.UP * 0.1)
		await wait(22)
		await _snap("item_%d" % i)
		it.queue_free()
		i += 1
	main.hud.visible = true
	main.take_gun()
	main.player.cam.make_current()
	await wait(30)
	main.hud.show_catch("Дубовый бочонок", "56 кг,  потёртый", "новая находка")
	await wait(40)
	await _snap("ui_catch")
	main.hud.hide_catch()
	get_tree().quit()


## Снимки всех окон интерфейса и приближения. only=menu,journal,bench,gun: только часть.
func _ui() -> void:
	await _window(1496, 939)
	var only: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.get_slice("=", 1)
	if only == "" or only.contains("bench"):
		await _ui_bench()
	if only != "" and not only.contains("menu") and not only.contains("journal"):
		get_tree().quit()
		return
	_ui_state()
	main.clock.minutes = 22.0
	main.weather.change_to("overcast", true)
	main.take_gun()
	await wait(30)
	await _snap("ui_gun")
	main.aiming = true
	await wait(40)
	await _snap("ui_zoom")
	main.aiming = false
	for page: int in Menu.PAGES.size():
		main.menu._page = page
		main.menu.open()
		await wait(6)
		await _snap("ui_menu%d" % page)
	main.menu._sure = true
	main.menu._build()
	await wait(6)
	main.menu._word.text = T.t("удалить")
	main.menu._word.text_changed.emit(main.menu._word.text)
	await wait(3)
	await _snap("ui_menu6")
	main.menu._sure = false
	main.menu._close()
	main.journal.open()
	for page: int in Journal.PAGES.size():
		main.journal.page = page
		main.journal._build()
		await wait(6)
		await _snap("ui_journal%d" % page)
	main.journal.close()
	main.hud.hint(T.t("Чудище утащило %d %s из ящика. Подстрели его, и они вернутся") % [3, Style.plural(3, "вещь", "вещи", "вещей")], 6.0)
	await wait(60)
	await _snap("ui_hint")
	get_tree().quit()


## Состояние середины игры, чтобы страницы были заполнены.
func _ui_state() -> void:
	var st: GameState = main.state
	st.scrap = 5240
	st.coins = 612
	st.upgrades = {"harpoon.barrel": 1, "harpoon.sight": 2, "harpoon.winch": 1, "light.bench": 1, "light.lamp": 1, "fishing.reel": 3, "fishing.bait": 1, "rifle.barrel": 1, "light.searchlights": 1, "harpoon.tip": 1}
	st.stats = {"scrap": 41270.0, "coins": 1890.0, "shots": 640.0, "hits": 431.0, "best_night": 14.0, "bought": 13.0}
	st.watches = 9
	st.played_seconds = 15430.0
	st.heavy = 20
	for f: Dictionary in Data.finds.slice(0, 40):
		st.collection[f["id"]] = {"count": 3, "best_kg": 42.5, "best_condition": st.collection.size() % 4}
	for id: String in ["p_claw", "p_edge", "p_spring_s"]:
		st.collection[id] = {"count": 1, "best_kg": 2.0, "best_condition": 2}
	st.fitted = {"h_head": "p_claw"}
	for id: String in Data.creatures_by_id.keys().slice(0, 6):
		st.creatures[id] = 3
	st.records = {"kg": 212.4, "kg_id": "seine", "shot_m": 118.0, "catches": 466}
	main.refit()


## Верстак во всех состояниях: хватает, не хватает, закрыто, готово, патроны, детали, отделка.
func _ui_bench() -> void:
	main.clock.minutes = 20.0
	main.weather.change_to("overcast", true)
	_ui_state()
	var st: GameState = main.state
	main.use_bench()
	var n: int = 0
	for row: Array in [["harpoon", "harpoon.barrel"], ["harpoon", "harpoon.rope"], ["harpoon", "h_head"], ["rifle", "rifle.stock"], ["rifle", "ammo"], ["fishing", "fishing.reel"], ["light", "light.lamp"], ["look", "walls"], ["look", "rug"]]:
		main.bench.branch = row[0]
		if row[0] == "look":
			main.bench.choose(row[1])
			if row[1] == "walls":
				main.bench.try_on("brickdark")
		else:
			main.bench.item = row[1]
		main.bench._go(true)
		var t: int = Time.get_ticks_usec()
		main.bench._build()
		print("лист верстака %s: %.1f мс" % [row[1], (Time.get_ticks_usec() - t) / 1000.0])
		await wait(40)
		await _snap("ui_bench%d" % n)
		n += 1
	main.bench.close()
	st.upgrades = {}


## Все уровни картинки: время кадра и снимок каждого.
func _levels() -> void:
	await _full()
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var shop: bool = "shop" in a
	main.clock.minutes = 47.0 if not shop else 20.0
	main.weather.change_to("rain", true)
	main.lamp.set_level(2, true)
	if shop:
		main.player.place(Vector3(-0.6, 8.08, -5.0), 0.0)
		main.space = "shop"
		main.set_space("shop")
	else:
		while main.harpoon.items.size() < 6:
			main._spawn_item(true)
		main.spawn_creature(0.1, 45.0)
		main.take_gun()
	await wait(100)
	for fx: String in ["quality", "balance", "off", "performance"]:
		for level: String in ["low", "medium", "high", "ultra"]:
			if fx != "quality" and level != "high" and level != "ultra":
				continue
			Settings.values["metalfx"] = fx
			Quality.choose(level)
			Quality.apply(get_viewport(), main.atmosphere, main.ocean, true)
			main.grade()
			main._language()
			await wait(25)
			var ms: float = await _median(90)
			say("%s %-12s %-8s масштаб %.2f: %.2f мс" % ["комната" if shop else "ночной дождь", fx, level, get_viewport().scaling_3d_scale, ms])
			if fx == "quality":
				main.player.yaw = 0.6
				await wait(6)
				await _snap("level_%s_%s" % ["shop" if shop else "gun", level])
	get_tree().quit()


func _full() -> void:
	for i: int in 8:
		get_window().mode = Window.MODE_FULLSCREEN
		await wait(20)
		if get_window().size.x > 2000:
			break
		get_window().mode = Window.MODE_WINDOWED
		await wait(10)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0


# --- Звук: запись общего выхода и её громкость по кускам

func _listen(rec: AudioEffectRecord, id: String, seconds: float, act: Callable = Callable()) -> void:
	rec.set_recording_active(true)
	if act.is_valid():
		act.call()
	await get_tree().create_timer(seconds).timeout
	rec.set_recording_active(false)
	var w: AudioStreamWAV = rec.get_recording()
	var d: PackedByteArray = w.data
	var peak: float = 0.0
	var sum: float = 0.0
	var n: int = d.size() / 2
	for i: int in range(0, n, 3):
		var v: float = d.decode_s16(i * 2) / 32768.0
		peak = maxf(peak, absf(v))
		sum += v * v
	say("%-22s пик %.2f, громкость %.1f дБ" % [id, peak, linear_to_db(sqrt(sum * 3.0 / maxf(n, 1.0)))])


## Капли на объективе: снимки и лист с путями бегущих капель за полторы минуты. storm: шторм с волнами.
func _drops() -> void:
	await _window(1600, 1005)
	var storm: bool = "storm" in OS.get_cmdline_user_args()
	main.clock.minutes = 20.0
	main.weather.change_to("storm" if storm else "rain", true)
	main.player.place(Vector3(1.6, 24.05, -2.9), 0.5)
	await wait(60)
	var lens: LensDrops = main.lens
	var most: int = 0
	var sum: float = 0.0
	var ran: Dictionary = {}
	for shot: int in 6:
		for i: int in 150:
			await get_tree().process_frame
			if storm and i % 75 == 20:
				lens.splash(0.8)
			most = maxi(most, lens._all.size())
			sum += lens._all.size()
		if shot == 0:
			say("дождь %.2f, шторм %.2f" % [main.atmosphere.rain, main.atmosphere.storm])
		await _snap("drops_%s_%d" % ["storm" if storm else "rain", shot])
	var paths: Image = Image.create(1600, 1000, false, Image.FORMAT_RGB8)
	paths.fill(Color(0.08, 0.1, 0.12))
	for i: int in 60 * 90:
		lens.tick(1.0 / 60.0, 1.0, false)
		if i % 200 == 0:
			lens.splash(0.7)
		for d: LensDrops.Drop in lens._all:
			if d.v > 0.004 and Rect2(0, 0, 0.999, 0.999).has_point(d.at):
				ran[d.get_instance_id()] = true
				paths.fill_rect(Rect2i(Vector2i(d.at * Vector2(1600, 1000)), Vector2i(3, 3)), Color.from_hsv(d.seed, 0.6, 0.95))
	paths.save_png("res://docs/shots/tmp/drops_paths.png")
	say("капель в кадре: в среднем %.1f, до %d; за полторы минуты сбежало %d" % [sum / 900.0, most, ran.size()])
	get_tree().quit()


## Смена мелодий: у каждой громкость должна меняться без скачков, тишины и двух песен сразу.
## Всё видимое в треугольники мира: снаружи, в башне и в комнатах. Ищет висящее в воздухе tools/assets/floating.py.
## -- auto=solid out=папка [stage=уровень улучшений] [look=номер отделки]
func _solid() -> void:
	var opt: Dictionary = {}
	for a: String in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	for it: Dictionary in Data.upgrades.items:
		main.state.upgrades[it["id"]] = mini(int(opt.get("stage", "0")), (it["levels"] as Array).size())
	for f: Dictionary in Data.all_finds:
		if opt.has("finds"):
			main.state.collection[f["id"]] = {"count": 1, "best_kg": f["kg"][1], "best_condition": 2}
	main.refit()
	main.shelves.refresh(main.state)
	if opt.has("look"):
		for id: String in Data.decor.slots:
			var options: Array = Data.decor.slots[id]["options"]
			main.looks.put(id, options[int(opt["look"]) % options.size()]["id"])
	for part: Array in [["out", "", Vector3(-3.0, 8.05, 3.6)], ["well", "", Vector3(0.0, 8.05, -1.4)], ["card", "card", Rooms.CARD_AT + Vector3(0, 0.05, 0.5)], ["shop", "shop", Rooms.SHOP_AT + Vector3(-0.25, 0.05, 0.1)]]:
		main.player.place(part[2], 0.0)
		main.set_space(part[1])
		await wait(30)
		var f: FileAccess = FileAccess.open("%s/%s.bin" % [opt["out"], part[0]], FileAccess.WRITE)
		var count: int = 0
		for n: Node in main.find_children("*", "GeometryInstance3D", true, false):
			var g: GeometryInstance3D = n
			var path: String = str(main.get_path_to(g))
			if not g.is_visible_in_tree() or g.top_level or [main.ocean, main.rain, main.fx, main.elements, main.atmosphere, main.drift_root if "drift_root" in main else null].any(func(p: Variant) -> bool: return p is Node and (p == g or (p as Node).is_ancestor_of(g))):
				continue
			var mesh: Mesh = null
			var at: Array[Transform3D] = []
			if g is MeshInstance3D:
				mesh = (g as MeshInstance3D).mesh
				at = [g.global_transform]
			elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
				var mm: MultiMesh = (g as MultiMeshInstance3D).multimesh
				mesh = mm.mesh
				for i: int in (mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count):
					at.append(g.global_transform * mm.get_instance_transform(i))
			if mesh == null:
				continue
			var tris: PackedVector3Array = mesh.get_faces()
			for x: Transform3D in at:
				f.store_pascal_string(path)
				f.store_32(tris.size())
				f.store_buffer((x * tris).to_byte_array())
				count += 1
		f.close()
		say("%s: сеток %d" % [part[0], count])
	get_tree().quit()


## Слышны ли чудища сквозь море, дождь и музыку: пишет общий звук игры. -- auto=heard out=папка at=top|dock kind=call|far [rain]
## Время настоящее, без --fixed-fps. Разбор: tools/blender/bl.sh tools/audio/heard.py папка
func _heard() -> void:
	var opt: Dictionary = {}
	for a: String in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	Settings.values["vol_ambient"] = 0.8
	Settings.values["vol_effects"] = 0.9
	Settings.values["vol_creatures"] = 0.6
	Settings.values["vol_music"] = 0.5
	main.sound.volumes()
	main.clock.minutes = 48.0
	main.weather.change_to("rain" if opt.has("rain") else "overcast", true)
	var where: Vector3 = Vector3(0, 24.05, -3.2) if opt.get("at", "top") == "top" else Vector3(-15.5, 1.55, 0.5)
	main.player.place(where, PI * 0.5)
	var rec: AudioEffectRecord = AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, rec)
	await get_tree().create_timer(5.0).timeout
	var marks: Array[String] = []
	rec.set_recording_active(true)
	for c: Dictionary in Data.creatures:
		await get_tree().create_timer(1.6).timeout
		var id: String = str(c["voice"]) + "_" + str(opt.get("kind", "call"))
		if not main.sound._bank.has(id):
			id = str(c["voice"]) + "_breath"
		# Запись идёт по своим часам, поэтому время берётся по её длине.
		var part: AudioStreamWAV = rec.get_recording()
		marks.append("%s %.2f" % [id, part.get_length() if part else 0.0])
		main.sound.voice(id, where + Vector3(-1, 0, -0.6).normalized() * (45.0 if opt.get("kind", "call") == "call" else 70.0), 1.0)
		await get_tree().create_timer(2.6).timeout
		for p: AudioStreamPlayer3D in main.sound._throats:
			p.stop()
	rec.set_recording_active(false)
	rec.get_recording().save_to_wav(str(opt["out"]) + "/heard.wav")
	var f: FileAccess = FileAccess.open(str(opt["out"]) + "/heard.txt", FileAccess.WRITE)
	f.store_string("\n".join(marks))
	f.close()
	get_tree().quit()


## Насколько слышно касание кнопок сквозь море и одинаково ли оно: пишет общий звук игры в обычном темпе. -- auto=taps out=папка [only=same,cash]
## Кнопки нажимаются по-настоящему, поэтому заодно видно, что звук есть у каждой.
func _taps() -> void:
	var out: String = ""
	var only: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.get_slice("=", 1)
		elif a.begins_with("only="):
			only = a.get_slice("=", 1)
	for row: Array in [["vol_master", 0.9], ["vol_ambient", 0.8], ["vol_effects", 0.9], ["vol_music", 0.0], ["vol_ui", 0.7]]:
		Settings.values[row[0]] = row[1]
	main.sound.volumes()
	main.clock.minutes = 20.0
	var rec: AudioEffectRecord = AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, rec)
	var marks: Array[String] = []
	var kinds: Dictionary = {}
	# same: одна кнопка десять раз подряд без моря, записи обязаны совпасть. cash: настоящая покупка.
	for place: String in ["same", "menu", "storm", "bench", "cash", "journal"]:
		if only != "" and not place in only.split(","):
			continue
		for row: Array in [["vol_ambient", 0.8], ["vol_effects", 0.9], ["vol_creatures", 0.6]]:
			Settings.values[row[0]] = 0.0 if place in ["same", "cash"] else row[1]
		main.sound.volumes()
		main.state.scrap = 1000000
		main.weather.change_to("storm" if place == "storm" else "overcast", true)
		main.player.place(Vector3(0, 24.05, -3.2), 0.0)
		await get_tree().create_timer(3.0).timeout
		var page: Control = main.menu
		match place:
			"bench", "cash":
				page = main.bench
				main.bench.open()
			"journal":
				page = main.journal
				main.journal.open()
			_: main._pause()
		await get_tree().create_timer(1.6).timeout
		rec.set_recording_active(true)
		await get_tree().create_timer(0.6).timeout
		var all: Array = page.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled)
		for b: Button in all:
			kinds[b.get_meta("tap", "нет")] = int(kinds.get(b.get_meta("tap", "нет"), 0)) + 1
		var paid: Array = all.filter(func(b: Button) -> bool: return b.get_meta("tap") == Tap.SILENT)
		all = all.filter(func(b: Button) -> bool: return b.get_meta("tap") != Tap.SILENT)
		if place == "cash":
			var had: int = main.state.scrap
			(paid[0] as Button).button_down.emit()
			(paid[0] as Button).pressed.emit()
			marks.append("cash 0.600")
			say("покупка: списано %d" % (had - main.state.scrap))
			await get_tree().create_timer(1.7).timeout
		for i: int in {"cash": 0, "same": 10}.get(place, 8):
			var b: Button = all[0 if place == "same" else (i * 3) % all.size()]
			var part: AudioStreamWAV = rec.get_recording()
			marks.append("%s %.3f" % [place, part.get_length() if part else 0.0])
			b.button_down.emit()
			await get_tree().create_timer(0.42).timeout
		rec.set_recording_active(false)
		rec.get_recording().save_to_wav("%s/taps_%s.wav" % [out, place])
		match place:
			"bench", "cash": main.bench.close()
			"journal": main.journal.close()
			_:
				main.menu.visible = false
				main._resume()
	var f: FileAccess = FileAccess.open(out + "/taps.txt", FileAccess.WRITE)
	f.store_string("\n".join(marks))
	f.close()
	say("касания записаны: %d, виды кнопок %s" % [marks.size(), kinds])
	get_tree().quit()


func _mood() -> void:
	var snd: Sound = main.sound
	# У игрока может быть выбрана одна мелодия, тогда особых минут нет.
	Settings.values["music_turns"] = true
	var all: Dictionary = {"песня А": snd._music, "песня Б": snd._tail, "глубина": snd._moods["deep"], "свет": snd._moods["light"]}
	var was: Dictionary = {}
	var jump: Array[float] = [0.0]
	var watch: Callable = func() -> void:
		for id: String in all:
			var p: AudioStreamPlayer = all[id]
			var v: float = db_to_linear(p.volume_db) if p.playing else 0.0
			if was.has(id):
				jump[0] = maxf(jump[0], absf(v - was[id]))
			was[id] = v
	var spend: Callable = func(what: String, seconds: float) -> void:
		jump[0] = 0.0
		for i: int in roundi(seconds * 60.0):
			await get_tree().process_frame
			watch.call()
		say("%-34s настроение «%s»: %s, скачок %.3f" % [what, snd.mood, ", ".join(was.keys().map(func(k: String) -> String: return "%s %.2f" % [k, was[k]])), jump[0]])
	main.clock.minutes = 25.0
	main.weather.change_to("overcast", true)
	await spend.call("день", 12.0)
	snd.music((snd._track + 1) % 4)
	await spend.call("следующая песня, 3 с", 3.0)
	await spend.call("ещё 9 с", 9.0)
	main.clock.minutes = 50.0
	main.weather.change_to("storm", true)
	await spend.call("ночной шторм, 3 с", 3.0)
	await spend.call("ещё 9 с", 9.0)
	main.clock.minutes = 25.0
	main.weather.change_to("clear", true)
	await spend.call("буря прошла, 10 с", 10.0)
	await spend.call("ещё 35 с", 35.0)
	main.clock.minutes = 50.0
	main.events.model.start(main.events.model.all()[0], main.weather)
	await spend.call("редкое событие, 25 с", 25.0)
	snd.hush(true, true)
	await spend.call("окно закрыто, 4 с", 4.0)
	snd.hush(false)
	await spend.call("окно открыто, 9 с", 9.0)
	Settings.values["music_turns"] = false
	Settings.values["music_track"] = 4
	snd.volumes()
	await spend.call("без музыки, 9 с", 9.0)
	get_tree().quit()


func _sound() -> void:
	await _window(480, 270)
	var rec: AudioEffectRecord = AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, rec)
	main.clock.minutes = 25.0
	main.weather.change_to("overcast", true)
	main.sound.music(4)
	await get_tree().create_timer(2.5).timeout
	await _listen(rec, "галерея, день", 4.0)
	main.sound.music(0)
	await _listen(rec, "с музыкой 1", 4.0)
	main.take_gun()
	await wait(20)
	main.harpoon.look_pitch = -0.5
	await wait(20)
	await _listen(rec, "выстрел", 1.5, main.fire)
	await _listen(rec, "рычаг лампы", 2.0, main.pull_lever)
	main.weather.change_to("rain", true)
	await get_tree().create_timer(1.5).timeout
	await _listen(rec, "дождь на галерее", 3.0)
	main.leave_gun()
	main.player.place(Vector3(0, 8.05, -4.0), 0.0)
	main.set_space("shop")
	await get_tree().create_timer(2.0).timeout
	await _listen(rec, "дождь, мастерская", 3.0)
	main.player.place(Vector3(-13.0, 1.6, 0), 0.0)
	await get_tree().create_timer(2.0).timeout
	await _listen(rec, "дождь, причал", 3.0)
	for i: int in 3:
		main.sound.music(i + 1)
		await _listen(rec, "музыка %d, причал" % (i + 2), 3.0)
	for id: String in ["night_breath", "night_hurt", "night_death"]:
		await _listen(rec, id, 3.0, main.sound.play.bind(id, Vector3(-13, 0, -34), 8.0, 0.0, 34.0))
	get_tree().quit()


# --- Час игры без картинки: запускать с --headless --fixed-fps 60

func _hour() -> void:
	var minutes: float = 5.0
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("minutes="):
			minutes = float(x.get_slice("=", 1))
		if x.begins_with("from="):
			main.clock.minutes = float(x.get_slice("=", 1))
		if x.begins_with("hours="):
			main.story.preview(float(x.get_slice("=", 1)))
			for it: Dictionary in Data.upgrades.items:
				main.state.upgrades[it["id"]] = mini(1, (it["levels"] as Array).size())
			main.refit()
	var had: Vector3i = _progress()
	var wall: int = Time.get_ticks_msec()
	var gun: Harpoon = main.harpoon
	main.lamp.set_level(2, true)
	main.take_gun()
	# Своя независимая запись всего, что произошло: в конце сверяется с разделом «Прогресс».
	var own: Dictionary = {"снято": 0, "дальше": 0.0, "тяжелее": 0.0, "лом": 0, "чудища": 0, "попаданий": 0}
	var began: float = main.state.played_seconds
	var scrap0: int = main.state.scrap
	gun.hit_creature.connect(func(_c: Creature, _head: bool, dead: bool) -> void:
		own["попаданий"] += 1
		own["чудища"] += int(dead)
		own["дальше"] = maxf(own["дальше"], gun.muzzle().distance_to(gun.get("_shot").global_position)))
	gun.hit_item.connect(func(it: DriftItem) -> void:
		own["попаданий"] += 1
		own["дальше"] = maxf(own["дальше"], gun.muzzle().distance_to(it.global_position)))
	gun.delivered.connect(func(it: DriftItem) -> void:
		own["снято"] += 1
		own["тяжелее"] = maxf(own["тяжелее"], it.roll["kg"]))
	var hits: int = 0
	var shots: int = 0
	var empty: float = 0.0
	var worst_empty: float = 0.0
	var seen: Dictionary = {}
	var kills: int = 0
	var most: int = 0
	var m0: float = OS.get_static_memory_usage() / 1048576.0
	var nodes0: int = get_tree().get_node_count()
	var t: float = 0.0
	var by_phase: Dictionary = {}
	var marks: PackedStringArray = []
	var next_mark: float = 0.0
	while t < minutes * 60.0:
		await get_tree().process_frame
		t += 1.0 / 60.0
		if WatchModel.ready(main.state, main.clock):
			main.stand_watch()
		if t >= next_mark:
			next_mark += 300.0
			marks.append("%.1f" % (OS.get_static_memory_usage() / 1048576.0))
		var in_range: int = 0
		var best: Node3D = null
		var bd: float = 1e9
		for c: Creature in gun.creatures:
			if c.position.length() < 48.0 and not c.dying:
				best = c
				bd = 0.0
		var afloat: int = 0
		for it: DriftItem in gun.items:
			afloat += int(not it.hooked and it.leaving <= 0.0)
		most = maxi(most, afloat)
		for it: DriftItem in gun.items:
			var side: float = absf(atan2(it.global_position.x, -it.global_position.z))
			var d: float = it.global_position.distance_to(gun.muzzle())
			if it.hooked or d > 58.0 or side > 1.3:
				continue
			in_range += 1
			if d < bd:
				bd = d
				best = it
		empty = 0.0 if in_range > 0 else empty + 1.0 / 60.0
		worst_empty = maxf(worst_empty, empty)
		main.auto_fire = gun.phase == Harpoon.REEL
		if gun.phase == Harpoon.READY and best != null:
			var p: Vector3 = (best as Creature).focus() if best is Creature else best.global_position
			if best is DriftItem:
				var lead: float = p.distance_to(gun.muzzle()) / 90.0
				p += Vector3.UP * best.radius * 0.3 + best.velocity * lead
			_aim_at(p)
			main.fire()
			shots += 1
			while gun.phase == Harpoon.FLY:
				await get_tree().process_frame
				t += 1.0 / 60.0
			if gun.phase == Harpoon.REEL:
				hits += 1
				seen[gun.caught.roll["id"]] = int(seen.get(gun.caught.roll["id"], 0)) + 1
				var ph: String = main.clock.phase()
				by_phase[ph] = int(by_phase.get(ph, 0)) + 1
	for id: String in main.state.creatures:
		kills += int(main.state.creatures[id])
	say("расчёт занял %.0f с" % ((Time.get_ticks_msec() - wall) / 1000.0))
	say("прошло %.0f мин, выстрелов %d, поднято %d, по времени суток %s" % [t / 60.0, shots, hits, by_phase])
	say("находки %s" % [seen])
	say("ночных чудищ прогнано %d, на воде сейчас %d" % [kills, gun.creatures.size()])
	say("пусто в зоне досягаемости не дольше %.0f с, предметов одновременно до %d" % [worst_empty, most])
	var kept: int = 0
	for id: String in main.state.collection:
		kept += int(main.state.collection[id]["count"])
	say("зацеплено %d, записано в журнал %d, сейчас на тросе %d" % [hits, kept, int(gun.caught != null)])
	var s: GameState = main.state
	var pairs: Dictionary = {"поднято": [own["снято"], int(s.records["catches"])], "чудищ": [own["чудища"], kills], "попаданий": [own["попаданий"], int(s.stat("hits"))], "выстрелов": [shots, int(s.stat("shots"))],
		"дальше всего": [roundi(own["дальше"]), roundi(s.longest())], "тяжелее всего": [own["тяжелее"], s.records["kg"]], "лом": [s.scrap - scrap0, int(s.stat("scrap"))],
		"видов": [seen.size(), s.collection.size()], "минут": [roundi(t / 60.0), roundi((s.played_seconds - began) / 60.0)]}
	var off: PackedStringArray = []
	for k: String in pairs:
		if absf(float(pairs[k][0]) - float(pairs[k][1])) > 0.01:
			off.append("%s: было %s, записано %s" % [k, pairs[k][0], pairs[k][1]])
	say("сверка статистики: %s" % ("сошлось всё, %s" % pairs if off.is_empty() else "НЕ СОШЛОСЬ " + "; ".join(off)))
	say("вахт %d, листов и предметов истории было %s, стало %s" % [main.state.watches, had, _progress()])
	say("память каждые 5 минут: %s" % [", ".join(marks)])
	say("память %.1f -> %.1f МБ, узлов %d -> %d, лом %d" % [m0, OS.get_static_memory_usage() / 1048576.0, nodes0, get_tree().get_node_count(), main.state.scrap])
	get_tree().quit()


## Листы, предметы истории, конец.
func _progress() -> Vector3i:
	var st: Node3D = main.story
	return Vector3i(st.num("letters"), st.items.filter(func(f: Dictionary) -> bool: return main.state.collection.has(f["id"])).size(), int(st.ended()))


func _bench(kind: String, a: PackedStringArray) -> void:
	var seconds: float = 20.0
	var scale: float = 0.6
	for s: String in a:
		if s.begins_with("seconds="):
			seconds = float(s.get_slice("=", 1))
		if s.begins_with("scale="):
			scale = float(s.get_slice("=", 1))
	# free: без ограничения кадров, тогда время кадра и есть нагрузка на видеоядро.
	var free: bool = "free" in a
	for i: int in 8:
		get_window().mode = Window.MODE_FULLSCREEN
		await wait(20)
		if get_window().size.x > 2000:
			break
		get_window().mode = Window.MODE_WINDOWED
		await wait(10)
	if free:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	get_viewport().scaling_3d_scale = scale
	for s: String in a:
		if s.begins_with("mode="):
			get_viewport().scaling_3d_mode = int(s.get_slice("=", 1)) as Viewport.Scaling3DMode
		if s == "taa":
			get_viewport().use_taa = true
		if s == "msaa":
			get_viewport().msaa_3d = Viewport.MSAA_2X
		if s == "smaa":
			get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
		if s.begins_with("no="):
			_strip(s.get_slice("=", 1).split(","))
	for s: String in a:
		if s.begins_with("vsync="):
			DisplayServer.window_set_vsync_mode(int(s.get_slice("=", 1)) as DisplayServer.VSyncMode)
		if s.begins_with("out="):
			var w: int = int(s.get_slice("=", 1))
			get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
			get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
			get_window().content_scale_size = Vector2i(w, roundi(w * float(get_window().size.y) / get_window().size.x))
		if s.begins_with("fps="):
			Engine.max_fps = int(s.get_slice("=", 1))
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	# Настройки игрока вместо проверочных: set=quality:ultra,metalfx:quality
	if _take_set(a):
		scale = get_viewport().scaling_3d_scale
	if kind == "worst":
		main.clock.minutes = 47.0
		main.weather.change_to("rain", true)
		main.lamp.set_level(2, true)
		while main.harpoon.items.size() < 6:
			main._spawn_item(true)
		main.spawn_creature(0.1, 45.0)
	else:
		main.clock.minutes = 20.0
		main.weather.change_to("rain" if "rain" in a else "overcast", true)
		main.lamp.set_level(1, true)
	for s: String in a:
		# Шторм, снег и событие поверх сцены, вся прокачка: all
		if s.begins_with("weather="):
			main.weather.change_to(s.get_slice("=", 1), true)
			main.atmosphere.cover = 1.0 if s.ends_with("snow") else 0.0
		if s.begins_with("at="):
			main.clock.minutes = float(s.get_slice("=", 1))
		if s.begins_with("event="):
			for e: Dictionary in main.events.model.all():
				if e["id"] == s.get_slice("=", 1):
					main.events.model.start(e, main.weather)
					main.events.model.k = 1.0
		if s.begins_with("looks"):
			for id: String in Data.decor.slots:
				main.looks.put(id, (Data.decor.slots[id]["options"] as Array)[-1]["id"])
			if s.contains("="):
				main.looks.put("walls", s.get_slice("=", 1))
		if s == "all":
			for it: Dictionary in Data.upgrades.items:
				main.state.upgrades[it["id"]] = (it["levels"] as Array).size()
			main.refit()
	var gun: Harpoon = main.harpoon
	var room: bool = kind in ["shop", "card", "well", "shopdoor", "carddoor"]
	if room:
		var at: Vector3 = {"shop": Vector3(-0.6, 8.08, -5.0), "card": Vector3(-6.4, 20.65, 1.9), "well": Vector3(-1.2, 8.1, 0.4), "shopdoor": Vector3(0.35, 8.08, -3.75), "carddoor": Vector3(-4.0, 20.65, 0.5)}[kind]
		main.player.place(at, 0.0)
		main.space = "" if kind == "well" else kind.trim_suffix("door")
		main.set_space(main.space)
	elif kind == "menu":
		# Открытое меню, к которому никто не прикасается.
		main._pause()
		await get_tree().create_timer(6.0).timeout
	else:
		main.take_gun()
	await wait(40 if kind == "menu" else 90)
	print("замер пошёл, двери открыты: комната %.1f, мастерская %.1f, снаружи спрятано: %s" % [main.station.doors["card"]["open"], main.station.doors["shop"]["open"], main.atmosphere.fog_off])
	var gpu: PackedFloat32Array = PackedFloat32Array()
	var frame: PackedFloat32Array = PackedFloat32Array()
	var last: int = Time.get_ticks_usec()
	var t: float = 0.0
	var vp: RID = get_viewport().get_viewport_rid()
	var tris_max: float = 0.0
	var part: String = ""
	var tris_sum: float = 0.0
	var calls_max: int = 0
	while t < seconds:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		frame.append((now - last) / 1000.0)
		t += (now - last) / 1e6
		last = now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		var tr: float = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0
		tris_max = maxf(tris_max, tr)
		if tris_max == tr:
			part = "вид %d, тени %d" % [RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000]
		tris_sum += tr
		calls_max = maxi(calls_max, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		if room:
			main.player.yaw = t / seconds * TAU
			main.player.pitch = -0.1
		elif kind != "menu":
			gun.look_yaw = sin(t * 0.7) * 1.1
			gun.look_pitch = -0.36 + 0.14 * sin(t * 0.43)
	if "tris" in a:
		_tris()
	gpu.sort()
	frame.sort()
	var n: int = gpu.size()
	say("%s %s%s scale %.2f | кадров %d, в среднем %.1f к/с | кадр: средний %.2f, худший 1%% %.2f мс | GPU: средний %.2f, худший 1%% %.2f мс | треугольников %.0f тыс., до %.0f (%s), вызовов до %d | память %.0f МБ, видео %.0f МБ" % [kind, get_window().size, " без ограничения" if free else "", scale, n, n / t, _avg(frame), frame[int(n * 0.99)], _avg(gpu), gpu[int(n * 0.99)], tris_sum / n, tris_max, part, calls_max, OS.get_static_memory_usage() / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	await _snap("bench_" + kind)
	get_tree().quit()


## Двадцать шесть часов истории за минуту: предметы, письма, вахты, конец. Подробности: docs/secret.
func _story() -> void:
	var st: Node3D = main.story
	var ok: Dictionary = {}
	var t: float = 0.0
	var wrong: int = 0
	var last: float = 0.0
	var watched: int = 0
	Engine.time_scale = 1.0
	while main.state.played_seconds < 27.0 * 3600.0:
		# Крупный шаг между событиями, мелкий во время них.
		var live: bool = not main.events.model.active.is_empty() or st.num("call") > 0
		if not live:
			main.state.played_seconds += 40.0
			main.clock.advance(40.0)
			main.weather.advance(40.0)
			main.events.model.wait = 9999.0
		await get_tree().process_frame
		t += 1.0
		if WatchModel.ready(main.state, main.clock):
			main.stand_watch()
			watched += 1
		var roll: Dictionary = st.instead(main.st)
		var special: bool = not roll.is_empty()
		if not special:
			roll = main.table.roll(main.clock.phase(), 1.0, main._recent, "drift", main.st, main.state.collection)
		if not roll.is_empty() and int(t) % 4 == 0:
			main.state.add_find(roll)
			st.caught(roll)
			if special:
				var h: float = main.state.played_seconds / 3600.0
				say("%.1f ч: предмет %d" % [h, ok.size() + 1])
				wrong += int(h < last)
				last = h
				ok[roll["id"]] = h
		if st.ended() and ok.size() >= 12:
			break
	say("предметов %d, листов %d, вахт %d, монет %d, конец %s в %.1f ч, порядок нарушен %d раз" % [st.items.filter(func(f: Dictionary) -> bool: return main.state.collection.has(f["id"])).size(), st.num("letters"), main.state.watches, main.state.coins, st.ended(), main.state.played_seconds / 3600.0, wrong])
	get_tree().quit()


## Кто сколько треугольников держит: всего и из них с тенью. Только видимое.
func _tris() -> void:
	var sums: Dictionary = {}
	for n: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g: GeometryInstance3D = n
		if not g.is_visible_in_tree():
			continue
		var c: int = 0
		var mesh: Mesh = null
		var times: int = 1
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
			times = (g as MultiMeshInstance3D).multimesh.visible_instance_count
			times = (g as MultiMeshInstance3D).multimesh.instance_count if times < 0 else times
		elif g is GPUParticles3D:
			mesh = (g as GPUParticles3D).draw_pass_1
			times = (g as GPUParticles3D).amount if (g as GPUParticles3D).emitting else 0
		if mesh == null:
			continue
		for i: int in mesh.get_surface_count():
			var idx: int = mesh.surface_get_array_index_len(i) if mesh is ArrayMesh else 0
			var one: int = (idx if idx > 0 else (mesh.surface_get_array_len(i) if mesh is ArrayMesh else (mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size())) / 3
			c += one * times
		var path: PackedStringArray = str(main.get_path_to(g)).split("/")
		var key: String = "/".join(path.slice(0, 3))
		var row: Array = sums.get(key, [0, 0])
		row[0] += c
		row[1] += c if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0
		sums[key] = row
	var keys: Array = sums.keys()
	keys.sort_custom(func(x: String, y: String) -> bool: return sums[x][0] > sums[y][0])
	for k: String in keys.slice(0, 34):
		say("%8d %8d  %s" % [sums[k][0], sums[k][1], k])


## Отключает части картинки, чтобы узнать цену каждой.
func _strip(ids: PackedStringArray) -> void:
	var env: Environment = main.atmosphere.env
	for id: String in ids:
		match id:
			"fog": env.volumetric_fog_enabled = false
			"ssao": env.ssao_enabled = false
			"glow": env.glow_enabled = false
			"shadow": main.atmosphere.sun.shadow_enabled = false
			"sea": main.ocean.visible = false
			"station": main.station.visible = false
			"gun": main.harpoon.visible = false
			"beam": main.lamp._beam.visible = false; main.lamp._beam.scale = Vector3.ZERO
			"rain": main.rain._drops.amount = 1
			"arealight": main.rooms.find_children("*", "AreaLight3D", true, false).map(func(l: Node) -> void: l.queue_free()); main.rooms._windows.clear()
			"spotshadow": main.rooms.find_children("*", "SpotLight3D", true, false).map(func(l: Node) -> void: (l as SpotLight3D).shadow_enabled = false)
			"spot": main.rooms.find_children("*", "SpotLight3D", true, false).map(func(l: Node) -> void: l.queue_free())
			"omni": main.rooms.find_children("*", "OmniLight3D", true, false).map(func(l: Node) -> void: l.queue_free())
			"probe": main.rooms.find_children("*", "ReflectionProbe", true, false).map(func(l: Node) -> void: l.queue_free())
			"lampspot": main.lamp._spot.shadow_enabled = false
			"world": get_viewport().disable_3d = true
			"hud": main.hud.visible = false
			"taa": get_viewport().use_taa = false
			"fx": get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR


func _take_set(a: PackedStringArray) -> bool:
	for s: String in a:
		if s.begins_with("set="):
			for one: String in s.trim_prefix("set=").split(","):
				var v: String = one.get_slice(":", 1)
				if one.begins_with("quality:"):
					Quality.choose(v)
					continue
				Settings.values[one.get_slice(":", 0)] = (v == "true") if v in ["true", "false"] else (int(v) if v.is_valid_int() else v)
			Quality.apply(get_viewport(), main.atmosphere, main.ocean, true)
			main.grade()
			main._language()
			return true
	return false


## Цена каждой части картинки за один запуск: выключает по очереди и сравнивает середину времени кадра.
func _ab(place: String) -> void:
	for i: int in 8:
		get_window().mode = Window.MODE_FULLSCREEN
		await wait(20)
		if get_window().size.x > 2000:
			break
		get_window().mode = Window.MODE_WINDOWED
		await wait(10)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	get_viewport().scaling_3d_scale = 0.6
	_take_set(OS.get_cmdline_user_args())
	for one: String in OS.get_cmdline_user_args():
		if one.begins_with("scale="):
			get_viewport().scaling_3d_scale = float(one.trim_prefix("scale="))
	var night: bool = "night" in OS.get_cmdline_user_args()
	main.clock.minutes = 47.0 if night else 20.0
	main.weather.change_to("rain" if night else "overcast", true)
	main.lamp.set_level(2 if night else 1, true)
	if place == "gun":
		main.take_gun()
	else:
		var at: Vector3 = {"shop": Vector3(-0.6, 8.08, -5.0), "card": Vector3(-6.4, 20.65, 1.9), "well": Vector3(-1.2, 8.1, 0.4), "deck": Vector3(-7.5, 8.05, 5.0), "shopdoor": Vector3(0.35, 8.08, -3.75), "carddoor": Vector3(-4.0, 20.65, 0.5)}[place]
		main.player.place(at, 0.0)
		main.space = place.trim_suffix("door") if place in ["shop", "card", "shopdoor", "carddoor"] else ""
		main.set_space(main.space)
	await wait(120)
	var env: Environment = main.atmosphere.env
	var vp: Viewport = get_viewport()
	var sc: float = vp.scaling_3d_scale
	var plain: Dictionary = {}
	var simple: Shader = Shader.new()
	simple.code = "shader_type spatial;\nvoid fragment() { ALBEDO = vec3(0.2); ROUGHNESS = 0.7; }"
	var mode: Viewport.Scaling3DMode = vp.scaling_3d_mode
	var lod: float = vp.mesh_lod_threshold
	var aniso: Viewport.AnisotropicFiltering = vp.anisotropic_filtering_level
	var lights: Array = main.rooms.find_children("*", "Light3D", true, false).filter(func(l: Node) -> bool: return (l as Light3D).visible)
	var shaded: Array = lights.filter(func(l: Node) -> bool: return (l as Light3D).shadow_enabled)
	var probes: Array = main.find_children("*", "ReflectionProbe", true, false).filter(func(l: Node) -> bool: return (l as Node3D).visible)
	var parts: Dictionary = {
		"тени солнца": func(on: bool) -> void: main.atmosphere.sun.shadow_caster_mask = SunShadow.LAYER if on else 0,
		"затенение углов": func(on: bool) -> void:
			main.atmosphere.set("_ssao", on)
			env.ssao_enabled = on,
		"ореол": func(on: bool) -> void:
			main.atmosphere.glow_allowed = on
			env.glow_enabled = on,
		"объёмный туман": func(on: bool) -> void: main.atmosphere.set("fog_off", not on),
		"море": func(on: bool) -> void: main.ocean.visible = on,
		"маяк": func(on: bool) -> void: main.station.visible = on,
		"пушка": func(on: bool) -> void: main.harpoon.visible = on,
		"комнаты": func(on: bool) -> void: main.rooms.visible = on,
		"лампы комнат (%d)" % lights.size(): func(on: bool) -> void: lights.map(func(l: Light3D) -> void: l.visible = on),
		"тени ламп (%d)" % shaded.size(): func(on: bool) -> void: shaded.map(func(l: Light3D) -> void: l.shadow_enabled = on),
		"отражения комнат (%d)" % probes.size(): func(on: bool) -> void: probes.map(func(l: Node3D) -> void: l.visible = on),
		"луч и лампа": func(on: bool) -> void: main.lamp.visible = on,
		"сглаживание TAA": func(on: bool) -> void: vp.use_taa = on,
		"MetalFX": func(on: bool) -> void: vp.scaling_3d_mode = mode if on else Viewport.SCALING_3D_MODE_BILINEAR,
		"поверхность: ламберт": func(on: bool) -> void: _recode("surface", [["diffuse_burley", "diffuse_lambert"]], on),
		"поверхность: без потёков": func(on: bool) -> void: _recode("surface", [["if (leak_k > 0.0)", "if (false)"], ["if (moss > 0.0)", "if (false)"], ["if (tide > 0.0)", "if (false)"]], on),
		"поверхность: без второго слоя": func(on: bool) -> void: _recode("surface", [["if (rust > 0.001 && k > 0.001 || primer_k > 0.0)", "if (false)"]], on),
		"поверхность: без снега и луж": func(on: bool) -> void: _recode("surface", [["if (snow_cover > 0.01 && wet_k > 0.5)", "if (false)"], ["if (puddle > 0.0)", "if (false)"]], on),
		"поверхность: один шум": func(on: bool) -> void: _recode("surface", [["vec4 nf = tri(noise, tp * mask_scale * 5.3 + 0.37, w, dx * mask_scale * 5.3, dy * mask_scale * 5.3);", "vec4 nf = nz.gbar;"]], on),
		"море: ламберт": func(on: bool) -> void: _recode("ocean", [["diffuse_burley", "diffuse_lambert"]], on),
		"море: без анизотропии ряби": func(on: bool) -> void: _recode("ocean", [["sampler2DArray ripple : repeat_enable, filter_linear_mipmap_anisotropic", "sampler2DArray ripple : repeat_enable, filter_linear_mipmap"]], on),
		"море: без анизотропии пены": func(on: bool) -> void: _recode("ocean", [["foam_tex : repeat_enable, filter_linear_mipmap_anisotropic", "foam_tex : repeat_enable, filter_linear_mipmap"]], on),
		"море: без отражения плиты": func(on: bool) -> void: _recode("ocean", [["if (rd.y > 0.01)", "if (false)"]], on),
		"море: без волн в точке": func(on: bool) -> void: _recode("ocean", [["for (int i = 0; i < WAVES; i++) {\n\t\tvec4 w = waves[i];\n\t\tfloat k = TAU / w.w;\n\t\tfloat a = w.z * (1.0 - smoothstep(w.w * 18.0, w.w * 60.0, dist));\n\t\tfloat ph = k * dot(w.xy, rest)", "for (int i = 0; i < 1; i++) {\n\t\tvec4 w = waves[i];\n\t\tfloat k = TAU / w.w;\n\t\tfloat a = w.z * (1.0 - smoothstep(w.w * 18.0, w.w * 60.0, dist));\n\t\tfloat ph = k * dot(w.xy, rest)"]], on),
		"море: без света ламп": func(on: bool) -> void: _recode("ocean", [["shadows_disabled;", "shadows_disabled, unshaded;"]], on),
		"углы: без": func(on: bool) -> void: main.atmosphere.set("_ssao", on); env.ssao_enabled = on,
		"углы: самые простые": func(on: bool) -> void: RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW if on else RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, 0.5, 2 if on else 1, 50.0, 300.0),
		"углы: простые, одно размытие": func(on: bool) -> void: RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 2 if on else 1, 50.0, 300.0),
		"отражения неба мельче": func(on: bool) -> void: env.sky.radiance_size = Sky.RADIANCE_SIZE_128 if on else Sky.RADIANCE_SIZE_32,
		"тени без мягкости": func(on: bool) -> void: RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if on else RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW),
		"прозрачный проход": func(on: bool) -> void: main.lamp._beam.scale = Vector3.ONE if on else Vector3.ZERO,
		"комната: окна": func(on: bool) -> void: main.rooms._windows.map(func(l: Light3D) -> void: l.visible = on),
		"комната: прожекторы": func(on: bool) -> void: shaded.map(func(l: Light3D) -> void: l.visible = on),
		"комната: шары": func(on: bool) -> void: lights.filter(func(l: Light3D) -> bool: return l is OmniLight3D).map(func(l: Light3D) -> void: l.visible = on),
		"комната: отражения": func(on: bool) -> void: probes.map(func(l: Node3D) -> void: l.visible = on),
		"комната: ламберт": func(on: bool) -> void: _recode("surface", [["diffuse_burley", "diffuse_lambert"]], on),
		"комната: свой свет": func(on: bool) -> void: _recode("surface", [["EMISSION = col * glow", "EMISSION = col * glow"], ["// Общий материал игры. Само", LIGHT_TRY]], on),
		"комната: блик выключен": func(on: bool) -> void: _recode("surface", [["specular_schlick_ggx", "specular_disabled"]], on),
		"проба: свет лампы на море": func(on: bool) -> void: main.lamp._sea.light_cull_mask = 1 if on else 0,
		"проба: свет тумана": func(on: bool) -> void: main.lamp._spill.light_cull_mask = (2 | 8) if on else 0,
		"проба: пятно лампы": func(on: bool) -> void: main.lamp._spot.light_cull_mask = 1 if on else 0,
		"проба: отражения без коробки": func(on: bool) -> void: probes.map(func(l: ReflectionProbe) -> void: l.box_projection = on),
		"проба: отражения без своего фона": func(on: bool) -> void: probes.map(func(l: ReflectionProbe) -> void: l.ambient_mode = ReflectionProbe.AMBIENT_COLOR if on else ReflectionProbe.AMBIENT_DISABLED),
		"проба: солнце": func(on: bool) -> void: main.atmosphere.sun.visible = on,
		"проба: окна без блика": func(on: bool) -> void: main.rooms._windows.map(func(l: Light3D) -> void: l.light_specular = 0.35 if on else 0.0),
		"контраст, раз": func(on: bool) -> void: env.adjustment_color_correction = Quality.curve(1.3) if not on else null,
		"контраст, два": func(on: bool) -> void: env.adjustment_color_correction = Quality.curve(1.3) if not on else null,
		"контраст, три": func(on: bool) -> void: env.adjustment_color_correction = Quality.curve(1.3) if not on else null,
		"надписи": func(on: bool) -> void: main.hud.visible = on,
		"туман у воды": func(on: bool) -> void: main.atmosphere._mist.visible = on,
		"пересчёт неба": func(on: bool) -> void: env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL if on else Sky.PROCESS_MODE_QUALITY,
		"дождь": func(on: bool) -> void: main.rain._drops.amount = 4200 if on else 1,
		"пусто: всё спрятано": func(on: bool) -> void: [main.rooms, main.station, main.harpoon, main.ocean, main.lamp, main.rain].map(func(n: Node3D) -> void: n.visible = on),
		"пусто: и без ламп": func(on: bool) -> void:
			[main.rooms, main.station, main.harpoon, main.ocean, main.lamp, main.rain].map(func(n: Node3D) -> void: n.visible = on)
			main.find_children("*", "Light3D", true, false).map(func(l: Light3D) -> void: l.layers = 1),
		"комната: без дымки лампы": func(on: bool) -> void: _recode("surface", [[" + col * lamp_haze(wp, world_n)", ""]], on),
		"комната: сетки грубее": func(on: bool) -> void: vp.mesh_lod_threshold = lod if on else 4.0,
		"комната: без мелочей": func(on: bool) -> void: main.shelves.visible = on; main.watch.visible = on,
		"комната: анизотропия 2": func(on: bool) -> void: vp.anisotropic_filtering_level = aniso if on else Viewport.ANISOTROPY_2X,
		"пусто: рама неба": func(on: bool) -> void:
			env.background_mode = Environment.BG_SKY if on else Environment.BG_COLOR
			env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if on else Environment.AMBIENT_SOURCE_COLOR
			env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if on else Environment.REFLECTION_SOURCE_DISABLED
			env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL if on else Sky.PROCESS_MODE_REALTIME,
		"весь мир": func(on: bool) -> void: vp.disable_3d = not on,
		"материал поверхностей": func(on: bool) -> void:
			for key: String in Materials._cache:
				var m: ShaderMaterial = Materials._cache[key] as ShaderMaterial
				if m and m.shader.resource_path.ends_with("surface.gdshader") or m and m == plain.get(key):
					if on:
						m.shader = load("res://shaders/surface.gdshader")
					else:
						plain[key] = m
						m.shader = simple,
		"освещение": func(on: bool) -> void: vp.debug_draw = Viewport.DEBUG_DRAW_DISABLED if on else Viewport.DEBUG_DRAW_UNSHADED,
		"отражение неба": func(on: bool) -> void: env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if on else Environment.REFLECTION_SOURCE_DISABLED,
		"небо целиком": func(on: bool) -> void:
			env.background_mode = Environment.BG_SKY if on else Environment.BG_COLOR
			env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if on else Environment.AMBIENT_SOURCE_COLOR,
		"половина точек": func(on: bool) -> void: vp.scaling_3d_scale = sc if on else sc * 0.7071,
	}
	if "modes" in OS.get_cmdline_user_args():
		for pair: Array in [["пространственный + TAA", 3, true], ["временной", 4, false], ["без MetalFX + TAA", 0, true], ["пространственный + FXAA", 3, false]]:
			for k: float in [0.81, 0.6, 0.5, 0.43]:
				vp.scaling_3d_mode = int(pair[1]) as Viewport.Scaling3DMode
				vp.use_taa = pair[2]
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if pair[0].contains("FXAA") else Viewport.SCREEN_SPACE_AA_DISABLED
				vp.scaling_3d_scale = k
				await wait(10)
				await _mark("%s %.2f" % [pair[0], k])
		get_tree().quit()
		return
	# Метки времени: считает tools/parts.sh по занятым тактам видеокарты, а не по времени кадра.
	var only: Array = []
	for one: String in OS.get_cmdline_user_args():
		if one.begins_with("only="):
			only = Array(one.trim_prefix("only=").split(","))
	await _mark("всё")
	for name_: String in parts:
		if not only.is_empty() and only.filter(func(o: String) -> bool: return name_.contains(o) and (":" in o or not ":" in name_)).is_empty():
			continue
		(parts[name_] as Callable).call(false)
		await _mark("-" + name_)
		(parts[name_] as Callable).call(true)
		await _mark("всё")
	get_tree().quit()


const LIGHT_TRY: String = "\nvoid light() {\n\tfloat nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);\n\tif (nl > 0.0) {\n\t\tDIFFUSE_LIGHT += LIGHT_COLOR * (ATTENUATION * nl / PI);\n\t\tvec3 h = normalize(LIGHT + VIEW);\n\t\tfloat nh = clamp(dot(NORMAL, h), 0.0, 1.0);\n\t\tfloat lh = clamp(dot(LIGHT, h), 0.0, 1.0);\n\t\tfloat a2 = ROUGHNESS * ROUGHNESS * ROUGHNESS * ROUGHNESS;\n\t\tfloat d = nh * nh * (a2 - 1.0) + 1.0;\n\t\tfloat sp = a2 / (4.0 * PI * d * d * max(lh * lh, 0.1) * (ROUGHNESS + 0.5));\n\t\tSPECULAR_LIGHT += LIGHT_COLOR * (ATTENUATION * SPECULAR_AMOUNT * nl * sp) * mix(vec3(0.04), ALBEDO, METALLIC);\n\t}\n}\n"
var _codes: Dictionary = {}
var _recoded: bool = false
## Временно меняет строки в шейдере, чтобы узнать их цену.
func _recode(id: String, pairs: Array, back: bool) -> void:
	var files: Array = ["res://shaders/%s.gdshader" % id]
	for path: String in files:
		var sh: Shader = load(path)
		if not _codes.has(path):
			_codes[path] = sh.code
		var code: String = _codes[path]
		if not back:
			if id == "surface":
				code = code.replace('#include "surface_body.gdshaderinc"', (load("res://shaders/surface_body.gdshaderinc") as ShaderInclude).code)
			for pair: Array in pairs:
				if not code.contains(pair[0]):
					print("пропуск, нет строки: ", str(pair[0]).left(60))
				code = code.replace(pair[0], pair[1])
			if pairs[-1][1] == LIGHT_TRY:
				code = code.replace(LIGHT_TRY, "//") + LIGHT_TRY
		sh.code = code
	_recoded = true


func _mark(id: String) -> void:
	await wait(150 if _recoded else 14)
	_recoded = false
	var t0: float = Time.get_unix_time_from_system()
	var n: int = 0
	while Time.get_unix_time_from_system() - t0 < 0.62:
		main.player.yaw = (Time.get_unix_time_from_system() - t0) / 0.62 * TAU
		if main.at_gun:
			main.harpoon.look_yaw = sin((Time.get_unix_time_from_system() - t0) / 0.62 * TAU) * 1.1
		n += 1
		await get_tree().process_frame
	print("МЕТКА %.3f %.3f %d %s" % [t0, Time.get_unix_time_from_system(), n, id])


func _median(n: int) -> float:
	await wait(15)
	var v: PackedFloat32Array = PackedFloat32Array()
	var last: int = Time.get_ticks_usec()
	for i: int in n:
		main.player.yaw = i * TAU / n
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		v.append((now - last) / 1000.0)
		last = now
	v.sort()
	return v[v.size() / 2]


func _avg(v: PackedFloat32Array) -> float:
	var s: float = 0.0
	for x: float in v:
		s += x
	return s / maxf(v.size(), 1.0)


## Причал целиком: починка, поездка в клети, удочка, лёгкий гарпун, сети, кран, винтовка. -- auto=dock [snap] [only=lift,rod,gun,nets,rifle]
func _dock() -> void:
	var m: Node = main
	var snap: bool = "snap" in OS.get_cmdline_user_args()
	var only: String = "lift,rod,gun,nets,rifle"
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("only="):
			only = x.get_slice("=", 1)
	var bad: Array[String] = []
	var ok: Callable = func(on: bool, what: String) -> void:
		say(("да   " if on else "НЕТ  ") + what)
		if not on:
			bad.append(what)
	if snap or is_processing():
		await _window(1200, 754)
	if snap:
		get_viewport().scaling_3d_scale = 1.0
	m.clock.minutes = 18.0
	m.weather.change_to("overcast", true)
	await wait(5)
	if not "lift" in only:
		m.state.stats["hoist"] = 1.0
		m.refit()
	var t: float = 0.0
	var got: int = 0
	if "lift" in only:
		# Подъёмник
		m.state.scrap = 100
		m.player.place(Vector3(-12.4, 1.55, 0.5), PI * 0.80)
		await wait(20)
		m.player.yaw = atan2(-(Dock.PANEL.x - m.player.global_position.x), -(Dock.PANEL.z - m.player.global_position.z))
		await wait(3)
		ok.call(str(m._spot().get("text", "")).begins_with("починить"), "у пульта предлагают починить: «%s»" % m._spot().get("text", ""))
		if snap:
			await _snap("dock_panel")
		m.use()
		ok.call(m.dock.fixed and m.state.scrap == 40, "подъёмник починен, лома %d" % m.state.scrap)
		m.player.place(Vector3(-11.85, 1.62, 1.08), -PI * 0.5)
		await wait(20)
		ok.call(m.dock.on_board(), "смотритель в клети")
		m.dock.press()
		t = 0.0
		while not m.dock.at_top() and t < 12.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
		ok.call(m.dock.at_top() and absf(m.player.global_position.y - 8.0) < 0.15, "поднялся за %.1f с, высота %.2f" % [t, m.player.global_position.y])
		if snap:
			await wait(10)
			await _snap("dock_top")
		ok.call(await _go(Vector3(-9.6, 8.0, 1.4), 4.0), "вышел из клети на плиту")
		ok.call(str(m._lift_spot(true).get("text", "")) != "", "наверху есть пульт")
		m.dock.call_to(false)
		await wait(300)
		ok.call(m.dock.at_bottom(), "клеть вернулась вниз")
	if "rod" in only:
		# Удочка
		m.player.place(Vector3(-15.9, 1.55, 0.9), PI * 0.5)
		await wait(10)
		m.player.pitch = 0.0
		await wait(3)
		ok.call(m._spot().get("text", "") == "забросить удочку", "у удочки подсказка «%s»" % m._spot().get("text", ""))
		m.use()
		await wait(150)
		ok.call(m.rod.phase == Rod.WAIT, "поплавок на воде")
		ok.call(m._spot().get("text", "") == "смотать удочку", "пока ждёт, подсказка «%s»" % m._spot().get("text", ""))
		m.use()
		await wait(200)
		ok.call(m.rod.phase == Rod.IDLE and not m.rod._line.visible, "удочка смотана")
		await wait(400)
		ok.call(m.rod.phase == Rod.IDLE, "сама не забрасывается")
		m.use()
		await wait(150)
		m.rod._t = 9999.0
		var rings: Array[int] = [0]
		var count: Callable = func(_at: Vector3) -> void: rings[0] += 1
		m.rod.rung.connect(count)
		await wait(60 * 25)
		ok.call(m.rod.phase == Rod.BITE and rings[0] == 3, "за 25 секунд звонков: %d" % rings[0])
		m.rod.rung.disconnect(count)
		ok.call(m._spot().has("other"), "рыбу можно отпустить")
		(m._spot()["other"] as Callable).call()
		await wait(200)
		ok.call(m.rod.phase == Rod.IDLE, "отпустил и смотал")
		m.use()
		await wait(150)
		if snap:
			await _snap("dock_float")
		for i: int in (1 if snap else 3):
			m.rod._t = 9999.0
			await wait(30)
			if m.rod.phase != Rod.BITE:
				break
			if snap and i == 0:
				await _snap("dock_bite")
			m.use()
			ok.call(m.fishing, "вываживание началось")
			t = 0.0
			var snapped: bool = false
			while m.rod.phase == Rod.FIGHT and t < 150.0:
				m.auto_fire = m.rod.fight.tension < lerpf(m.rod.fight.lo, m.rod.fight.hi, 0.6)
				await get_tree().process_frame
				t += get_process_delta_time()
				if snap and not snapped and m.rod.fight.left < 0.45:
					snapped = true
					await _snap("dock_fight%d" % i)
			var id: String = m.rod._roll["id"]
			while m.rod.phase == Rod.LAND:
				await get_tree().process_frame
			await wait(50)
			if snap:
				await _snap("dock_fish%d" % i)
			while m.fishing:
				await get_tree().process_frame
			ok.call(m.state.box.size() == i + 1, "в ящике %d: %s за %.0f с" % [m.state.box.size(), id, t])
			await wait(120)
			ok.call(m.rod.phase == Rod.IDLE, "после улова удочка ждёт смотрителя")
			m.use()
			while m.rod.phase != Rod.WAIT:
				await get_tree().process_frame
	if "gun" in only:
		# Лёгкий гарпун
		m.player.place(Vector3(-15.25, 1.55, -1.10), PI * 0.5)
		await wait(20)
		m.take_gun(m.light)
		await wait(50)
		if snap:
			await _snap("dock_stand")
			# В настоящем времени ждать попутного предмета долго, поэтому один уже рядом.
			while m.light.items.is_empty():
				await wait(5)
			m.light.items[0].global_position = m.light.mount + Vector3(-19.0, -2.0, 2.0)
		var tries: int = 0
		got = m.state.box.size()
		while m.state.box.size() == got and tries < 95:     # игра обещает цель не реже, чем раз в 40 с
			tries += 1
			var best: DriftItem = null
			for it: DriftItem in m.light.items:
				if not it.hooked and m._reachable(it.global_position):
					best = it
			if best == null or m.light.phase != Harpoon.READY:
				await wait(30)
				continue
			for k: int in 6:
				var e: Transform3D = m.light.eye()
				var to: Vector3 = best.global_position + Vector3.UP * best.radius * 0.3 + best.velocity * 0.2 - e.origin
				m.light.look_yaw = wrapf(atan2(-to.x, -to.z) - PI * 0.5, -PI, PI)
				m.light.look_pitch = atan2(to.y, Vector2(to.x, to.z).length())
			await wait(4)
			if snap and tries == 1:
				await _snap("dock_gun")
			m.fire()
			await wait(20)
			while m.light.phase != Harpoon.READY:
				await get_tree().process_frame
		ok.call(m.state.box.size() > got, "лёгкий гарпун положил улов в ящик")
		m.leave_gun()
		await wait(20)
		ok.call(m.player.global_position.y > 1.3 and m.player.global_position.y < 1.8, "после гарпуна стоит на причале")
		# Ящик наверх
		var before: int = m.state.scrap
		var sent: int = m.state.box.size()
		m.dock.press()
		await wait(330)
		ok.call(m.state.box.is_empty() and m.state.scrap > before, "ящик ушёл наверх: %d находок, +%d лома" % [sent, m.state.scrap - before])
		await wait(420)
		ok.call(m.dock.at_bottom(), "пустая клеть вернулась сама")
	if "reach" in only:
		# Сколько времени внизу не во что стрелять: шесть минут за лёгким гарпуном без выстрелов.
		m.player.place(Vector3(-15.25, 1.55, -1.10), PI * 0.5)
		await wait(20)
		m.take_gun(m.light)
		var gap: int = 0
		var longest: int = 0
		var none: int = 0
		var total: int = 0
		var sides: Array[int] = [0, 0, 0]
		for i: int in 21600 / 6:
			await wait(6)
			var near: Array = m.light.items.filter(func(it: DriftItem) -> bool: return not it.hooked and m._reachable(it.global_position))
			total += near.size()
			for it: DriftItem in near:
				var d: Vector3 = it.global_position - m.light.mount
				var turn: float = wrapf(atan2(-d.x, -d.z) - PI * 0.5, -PI, PI)
				sides[0 if turn > 0.8 else (2 if turn < -0.8 else 1)] += 1
			gap = gap + 1 if near.is_empty() else 0
			none += 1 if near.is_empty() else 0
			longest = maxi(longest, gap)
		say("внизу есть цель %.0f%% времени, в среднем %.1f, пусто не дольше %.0f с, слева/прямо/справа %s" % [100.0 - none / 36.0, total / 3600.0, longest / 10.0, sides])
		m.leave_gun()
	if "nets" in only:
		# Сети и кран
		for id: String in ["fishing.nets", "fishing.crane", "light.dock"]:
			m.state.upgrades[id] = 3
		m.refit()
		m.state.nets_at = Time.get_unix_time_from_system() - 3600.0 * 3.0
		ok.call(m.nets_count() == 24, "сети за 3 часа: %d" % m.nets_count())
		m.empty_nets()
		ok.call(m.state.box.size() == 24 and m.nets_count() == 0, "рыба из сетей в ящике: %d" % m.state.box.size())
		m.dock._crane_wait = 0.0
		got = m.state.box.size()
		t = 0.0
		m.player.place(Vector3(-15.6, 1.55, -0.6), -PI * 0.5)
		while m.state.box.size() == got and t < 40.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			if snap and absf(t - 11.0) < 0.012:
				await _snap("dock_crane")
		ok.call(m.state.box.size() == got + 1, "кран положил находку за %.0f с" % t)
		if snap:
			m.player.place(Vector3(-12.6, 1.55, 0.2), PI * 1.15)
			m.player.pitch = -0.35
			await wait(30)
			await _snap("dock_box")
	if "rifle" in only:
		# Винтовка
		m.player.place(Vector3(-15.6, 1.55, 0.1), PI * 0.5)
		for id: String in ["rifle.barrel", "rifle.sight"]:
			m.state.upgrades[id] = 1
		m.refit()
		m.rifle.take()
		await wait(40)
		ok.call(m.rifle.ready_to_fire(), "винтовка поднята")
		if snap:
			await _snap("dock_rifle")
		if snap:
			for lv: int in 4:
				m.state.upgrades["rifle.sight"] = lv
				m.refit()
				m.rifle.dev_aim = true
				await wait(45)
				await _snap("dock_sight%d" % lv)
			m.rifle.dev_aim = false
			await wait(30)
		var c: Creature = m.spawn_creature(-PI * 0.5, 34.0, "n1")
		c.rise = 0.0
		c.fade = 0.0
		await wait(90)
		var shots: int = 0
		var bullets: int = 0
		while is_instance_valid(c) and not c.dying and shots < 30:
			var p: Vector3 = c.body.point(0, int(c.body.count(0) * 0.55))
			var o: Vector3 = m.player.cam.global_position
			m.player.yaw = atan2(-(p.x - o.x), -(p.z - o.z))
			m.player.pitch = atan2(p.y - o.y, Vector2(p.x - o.x, p.z - o.z).length())
			await wait(3)
			if m.rifle.trigger():
				shots += 1
				if snap and shots == 2:
					await wait(28)
					await _snap("dock_bolt")
			elif m.rifle.reloading > 0.0:
				bullets += 1
		ok.call(not is_instance_valid(c) or c.dying, "чудище ушло после %d выстрелов" % shots)
		ok.call(bullets > 0 or shots <= int(m.st["r_rounds"]), "перезарядка проходит сама")
	say("ошибок %d" % bad.size())
	get_tree().quit()


## Находки рядами при дневном свете: -- auto=zoo group=fish|strange|parts|cargo|story ids=a,b turn=0 at=20 cols=5 wear=0.35
func _zoo() -> void:
	var opt: Dictionary = {}
	for a: String in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var list: Array = Data.all_finds.filter(func(f: Dictionary) -> bool: return str(opt["ids"]).split(",").has(f["id"]) if opt.has("ids") else f["group"] == opt.get("group", "fish"))
	list = list.slice(int(opt.get("from", "0")), int(opt.get("to", "999")))
	var cols: int = int(opt.get("cols", "5"))
	var rows: int = ceili(float(list.size()) / cols)
	var tall: float = float(opt.get("tall", "0.62"))
	_window(1500, int(1500.0 * rows / cols * tall))
	get_viewport().scaling_3d_scale = 1.0
	main.clock.minutes = float(opt.get("at", "20"))
	main.weather.change_to(str(opt.get("weather", "overcast")), true)
	main.set_process(false)
	main.hud.visible = false
	main.atmosphere.apply(main.clock.minutes, main.weather, 0.0)
	var cam: Camera3D = Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = cols * 0.5
	var at: Vector3 = Vector3(40, 9, 30)
	cam.look_at_from_position(at + Vector3(0, 0.5, 3), at, Vector3.UP)
	cam.make_current()
	for i: int in list.size():
		var hold: Node3D = Node3D.new()
		add_child(hold)
		var m: Node3D = Props.make_find(list[i], float(opt.get("wear", "0.35")))
		hold.add_child(m)
		m.rotation = Props.show_turn(list[i])
		var b: AABB = Props.bounds(hold)
		m.position = -b.get_center()
		hold.scale = Vector3.ONE * 0.44 / maxf(b.size.x, maxf(b.size.y * 1.5, b.size.z))
		hold.global_position = at + cam.global_basis * Vector3((i % cols - (cols - 1) * 0.5) * 0.5, ((rows - 1) * 0.5 - i / cols) * 0.5 * tall, 0)
		hold.rotation = Vector3(0.0, deg_to_rad(float(opt.get("turn", "0"))), 0.0)
	await wait(int(opt.get("frames", "40")))
	await _snap("zoo_" + str(opt.get("name", opt.get("group", "fish"))))
	get_tree().quit()


## Снимки верстака: -- auto=bench items=harpoon.barrel:5,light.lamp:4 at=20 ui
func _bench_shots() -> void:
	await _window(1200, 754)
	get_viewport().scaling_3d_scale = 1.0
	var opt: Dictionary = {}
	for a: String in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	main.clock.minutes = float(opt.get("at", "20"))
	main.weather.change_to("overcast", true)
	main.state.scrap = 99999
	var n: int = 0
	for pair: String in str(opt["items"]).split(","):
		var id: String = pair.get_slice(":", 0)
		main.state.upgrades = {}
		for it: Dictionary in Data.upgrades.items:
			main.state.upgrades[it["id"]] = mini(int(opt.get("all", "0")), (it["levels"] as Array).size())
		main.state.upgrades[id] = int(pair.get_slice(":", 1))
		main.refit()
		main.bench.item = id
		main.bench.branch = id.get_slice(".", 0)
		main.bench._just = id
		if not main.bench.visible:
			main.bench.open()
			main.bench._just = id
		main.bench._build()
		main.bench._go(true)
		main.bench._panel.visible = opt.has("ui")
		await wait(50)
		await _snap("bench_%02d" % n)
		n += 1
	if opt.has("ui"):
		main.bench.close()
		for f: int in Data.finds.size():
			main.state.collection[Data.finds[f]["id"]] = {"count": f + 1, "best_kg": 12.5, "best_condition": f % 4}
		main.state.records["catches"] = 260
		main.state.watches = 6
		main.hud.visible = true
		for d: Dictionary in Data.deeds.settle(main.state).slice(0, 2):
			main.hud.news(d["name"], d["text"])
		await wait(60)
		await _snap("news")
		for p: int in Journal.PAGES.size():
			main.journal.page = p
			main.journal.open()
			await wait(8)
			await _snap("journal_%d" % p)
	get_tree().quit()


## Вся отделка за монеты глазами верстака: -- auto=looks [slot=walls,dome] [at=18] [ui] [weather=]
func _try_looks() -> void:
	var m: Node = main
	var opt: Dictionary = {}
	for x: String in OS.get_cmdline_user_args():
		opt[x.get_slice("=", 0)] = x.get_slice("=", 1)
	await _window(960, 603)
	get_viewport().scaling_3d_scale = 1.0
	m.clock.minutes = float(opt.get("at", "18"))
	m.weather.change_to(opt.get("weather", "overcast"), true)
	await wait(5)
	for it: Dictionary in Data.upgrades.items:
		m.state.upgrades[it["id"]] = 1 if it["id"] in ["rifle.barrel", "fishing.rod", "home.shelves"] else 0
	m.refit()
	m.state.coins = 99999
	if opt.has("done"):
		for it: Dictionary in Data.upgrades.items:
			m.state.upgrades[it["id"]] = (it["levels"] as Array).size()
		m.state.scrap = 9000000
		m.refit()
		m.bench.branch = "light"
		m.bench.item = Data.upgrades.endless["id"]
		m.use_bench()
		for i: int in 3:
			m.bench.buy(Data.upgrades.endless["id"])
			await wait(150)
			await _snap("endless_%d" % i)
		say("бесконечная ветка: уровень %d, лома %d" % [Upgrades.level(m.state, Data.upgrades.endless["id"]), m.state.scrap])
		m.bench.close()
	m.bench.branch = "look"
	m.use_bench()
	var only: PackedStringArray = str(opt.get("slot", "")).split(",", false)
	for id: String in Data.decor.slots:
		if only.size() > 0 and not only.has(id):
			continue
		m.bench.choose(id)
		m.bench._go(true)
		m.bench._build()
		m.bench._panel.visible = opt.has("ui")
		for o: Dictionary in [{"id": ""}] + (Data.decor.slots[id]["options"] as Array):
			m.bench.try_on(o["id"])
			if opt.has("ui"):
				m.bench._build()
			await wait(14 if o["id"] != "" else 40)
			await _snap("look_%s_%s" % [id, o["id"] if o["id"] != "" else "0"])
	get_tree().quit()


## Как верстак показывает детали ветки: по снимку на уровень. -- auto=views branch=rifle
func _views() -> void:
	var m: Node = main
	var branch: String = "rifle"
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("branch="):
			branch = x.get_slice("=", 1)
	await _window(960, 603)
	get_viewport().scaling_3d_scale = 1.0
	m.clock.minutes = 18.0
	m.weather.change_to("overcast", true)
	await wait(5)
	m.state.stats["hoist"] = 1.0
	for it: Dictionary in Data.upgrades.items:
		if it["branch"] == branch:
			m.state.upgrades[it["id"]] = 1 if it["id"] in ["rifle.barrel", "fishing.rod"] else 0
	m.refit()
	m.bench.branch = branch
	m.bench.item = ""
	m.use_bench()
	for it: Dictionary in Data.upgrades.items:
		if it["branch"] != branch:
			continue
		var all: int = (it["levels"] as Array).size()
		for lv: int in range(1, all + 1):
			m.state.upgrades[it["id"]] = lv
			m.refit()
			m.bench.item = it["id"]
			m.bench._just = it["id"]
			m.bench._go(true)
			m.bench._build()
			m.bench._just = ""
			await wait(12)
			await _snap("view_%s_%d" % [(it["id"] as String).replace(".", "_"), lv])
	get_tree().quit()


## Проверка покупок в настоящей игре: подойти к верстаку, купить все 85 улучшений, поставить детали. -- auto=buy
func _buy_all() -> void:
	await wait(5)
	var m: Node = main
	m.player.place(Vector3(-0.3, 8.08, -4.75), 0.0)
	m.set_space("shop")
	await wait(20)
	m.player.pitch = -0.55
	await wait(3)
	say("у верстака подсказка «%s»" % m._spot().get("text", ""))
	m.use()
	await wait(3)
	var bad: int = 0 if m.bench.visible else 1
	m.state.scrap = 10000000
	var guard: int = 0
	while Data.upgrades.total(m.state) < Data.upgrades.count_all() and guard < 400:
		guard += 1
		for it: Dictionary in Data.upgrades.items:
			var had: int = Upgrades.level(m.state, it["id"])
			m.bench.buy(it["id"])
			await wait(1)
			if Upgrades.level(m.state, it["id"]) == had:
				continue
			var left: int = 300
			while m.gear.busy() and left > 0:
				left -= 1
				await wait(1)
			var shown: int = m.gear.nodes(it["id"], had + 1).filter(func(n: Node3D) -> bool: return n.is_visible_in_tree()).size()
			if left == 0 or (shown == 0 and it["id"] != "rifle.x"):
				bad += 1
				say("нет видимой детали: %s уровень %d (деталей %d)" % [it["id"], had + 1, m.gear.nodes(it["id"], had + 1).size()])
	for p: Dictionary in Data.all_finds.filter(func(f: Dictionary) -> bool: return f.has("slot")):
		m.state.collection[p["id"]] = {"count": 1, "best_kg": 1.0, "best_condition": 0}
		if not Data.upgrades.fit(m.state, p["slot"], p["id"]):
			bad += 1
		m.refit()
	await wait(5)
	m.bench.close()
	await wait(5)
	if m.bench.visible or m.player.frozen or not m.player.cam.current:
		bad += 1
		say("после верстака управление не вернулось")
	m.save()
	say("куплено %d из %d, ошибок %d" % [Data.upgrades.total(m.state), Data.upgrades.count_all(), bad])
	get_tree().quit()


## Существа по кадрам: -- auto=beasts ids=d1,d2 times=8,11 dist=26 span=9 at=20 weather=haze lamp=0 name=x
func _beasts() -> void:
	var opt: Dictionary = {}
	for x: String in OS.get_cmdline_user_args():
		opt[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var ids: PackedStringArray = str(opt.get("ids", "d1")).split(",")
	var times: PackedFloat64Array = str(opt.get("times", "8,10,12")).split_floats(",")
	var win: Window = get_window()
	win.mode = Window.MODE_WINDOWED
	win.size = Vector2i(int(opt.get("w", "820")), int(opt.get("h", "540")))
	main.set_process(false)
	main.hud.visible = false
	main.ocean.set_process(false)
	var cam: Camera3D = Camera3D.new()
	cam.far = 2500.0
	cam.fov = 38.0
	add_child(cam)
	cam.make_current()
	main.weather.change_to(str(opt.get("weather", "haze")), true)
	main.clock.minutes = float(opt.get("at", "20"))
	main.atmosphere.apply(main.clock.minutes, main.weather, 0.0)
	main.ocean.set_state(main.atmosphere.sea_state)
	main.shot_setup("", {"lamp": int(opt.get("lamp", "0")), "bought": 0})
	await wait(20)
	var cell: Vector2i = Vector2i(800, 502)
	var sheet: Image = Image.create(cell.x * times.size(), cell.y * ids.size(), false, Image.FORMAT_RGB8)
	for row: int in ids.size():
		var c: Creature = main.spawn_creature(float(opt.get("angle", "0.0")), float(opt.get("dist", "26")), ids[row])
		if c == null:
			say("ОШИБКА: нет существа " + ids[row])
			continue
		c.set_process(false)
		var span: float = float(opt.get("span", c.data.get("span", 7.0)))
		for col: int in times.size():
			var least: float = 1e9
			while c.age < times[col] and not c.gone:
				main.ocean._process(1.0 / 30.0)
				c.lamp_on = float(opt.get("lit", "0"))
				c.beam = -c.to_lamp()
				var t0: int = Time.get_ticks_usec()
				c._process(1.0 / 30.0)
				c.set_meta("cost", float(c.get_meta("cost", 0.0)) + Time.get_ticks_usec() - t0)
				if opt.has("kill") and c.age > float(opt["kill"]) and not c.dying:
					c.wound(1e5, c.body.along(0, 0.6), -c.to_lamp())
			var at: Vector3 = c.focus()
			main.lamp.heading = atan2(-at.x, -at.z)
			main.lamp.dip = -atan2(Lamp.HEIGHT - 3.0, Vector2(at.x, at.z).length()) if at.y < 9.0 else -atan2(Lamp.HEIGHT - at.y, Vector2(at.x, at.z).length())
			var out: Vector3 = Vector3(at.x, 0, at.z).normalized()
			var from: Vector3 = at - out.rotated(Vector3.UP, deg_to_rad(float(opt.get("turn", "35")))) * span * 1.55 + Vector3.UP * span * float(opt.get("up", "0.5"))
			if opt.has("gun"):
				from = main.harpoon.eye().origin
				cam.fov = float(opt["gun"])
			from.y = maxf(from.y, 1.6)
			cam.look_at_from_position(from, at, Vector3.UP)
			for i: int in 9:
				main.lamp.tick(1.0 / 60.0, main.clock.night_amount(), main.lamp.heading, float(main.atmosphere.now["density"]), main.atmosphere.rain)
				main.lamp.dip = -atan2(Lamp.HEIGHT - (3.0 if at.y < 9.0 else at.y), Vector2(at.x, at.z).length())
				main.ocean._process(0.0)
				c._process(1e-5)
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img: Image = get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * col, cell.y * row))
			for i: int in 12:
				var q: Vector3 = c.body.along(0, i / 11.0)
				least = minf(least, q.y - main.ocean.height(q.x, q.z))
			var eye: Vector3 = main.harpoon.eye().origin
			var h: Dictionary = c.hit_test(eye, eye + (c.body.along(0, 0.5) - eye) * 1.4)
			say("%s t=%.0f расстояние %.0f, над водой до %.1f, под %.1f, попадание %s, расчёт %.2f мс" % [ids[row], c.age, c.distance(), at.y, least, h["hit"], float(c.get_meta("cost", 0.0)) / 1000.0 / maxf(1.0, c.age * 30.0)])
		main.harpoon.creatures.erase(c)
		c.queue_free()
		sheet.save_png("res://docs/shots/tmp/auto_beasts_%s.png" % opt.get("name", "x"))
	get_tree().quit()


## Чудища у причала: приходят, берут улов, уходят, а прогнанные возвращают. -- auto=guests [snap] [ids=n2,n5]
func _guests() -> void:
	var m: Node = main
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var snap: bool = "snap" in args
	var ids: PackedStringArray = []
	for c: Dictionary in Data.creatures:
		if c.get("dock", false):
			ids.append(c["id"])
	for x: String in args:
		if x.begins_with("ids="):
			ids = x.get_slice("=", 1).split(",")
	var bad: int = 0
	m.clock.minutes = 50.0
	m.weather.change_to("overcast", true)
	m.lamp.set_level(1, true)
	m.state.stats["hoist"] = 1.0
	m.refit()
	var cam: Camera3D = Camera3D.new()
	cam.fov = 62.0
	cam.far = 2000.0
	add_child(cam)
	for id: String in ids:
		for kill: bool in ([false] if snap else [false, true]):
			for c: Creature in m.harpoon.creatures:
				c.queue_free()
			m.harpoon.creatures.clear()
			m.state.box = []
			for i: int in 7:
				m._to_box(m.table.roll("day", 1.0, m._recent_fish, "rod", m.st, {}), 1.0)
			m.player.place(Vector3(-12.9, 1.56, 1.25), PI * 0.5)
			await wait(10)
			var v: Visitor = m.spawn_creature(-PI * 0.5, 26.0, id)
			v._wait = 2.0
			var t: float = 0.0
			var most: float = 0.0
			var where: Vector3 = Vector3.ZERO
			var shot: int = 0
			while t < 110.0 and is_instance_valid(v) and not v.gone:
				await get_tree().process_frame
				t += get_process_delta_time()
				if not is_instance_valid(v):
					break
				if v.on_deck():
					most = maxf(most, m.player.shove.length())
					where = m.player.global_position
				if snap and v.phase == Visitor.TAKE and shot < 2 and v.hold < [2.5, 1.2][shot]:
					cam.make_current()
					cam.look_at_from_position([Vector3(-15.6, 3.9, -5.6), Vector3(-10.6, 3.4, 4.4)][shot], Vector3(-13.4, 2.4, 1.2), Vector3.UP)
					await wait(4)
					await _snap("guest_%s_%d" % [id, shot])
					shot += 1
				if kill and not v.loot.is_empty() and not v.dying:
					m._on_creature_hit(v, v.wound(1e5, v.body.along(0, 0.5), Vector3.LEFT), "gun")
			var left: int = m.state.box.size()
			var good: bool = left == (7 if kill else 4) and most > 0.5 and where.distance_to(Vector3(-12.9, 1.56, 1.25)) > 0.8
			bad += 0 if good else 1
			say("%s %s %s: в ящике %d из 7, толчок %.1f, смотритель отошёл на %.1f, ушёл за %.0f с" % ["да  " if good else "НЕТ ", id, "прогнан" if kill else "ушёл с уловом", left, most, where.distance_to(Vector3(-12.9, 1.56, 1.25)), t])
	say("чудища: ошибок %d" % bad)
	get_tree().quit()


## Вся жизнь каждого существа без картинки: пришло, было в досягаемости, подало голос, ушло само; второе такое же погибло и исчезло.
## -- auto=lives part=0 of=3
func _lives() -> void:
	var m: Node = main
	var part: int = 0
	var of: int = 1
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("part="):
			part = int(x.get_slice("=", 1))
		elif x.begins_with("of="):
			of = int(x.get_slice("=", 1))
	m.weather.change_to("overcast", true)
	m.lamp.set_level(2, true)
	var runs: Array[Dictionary] = []
	var k: int = 0
	for d: Dictionary in Data.creatures:
		k += 1
		if k % of != part:
			continue
		m.clock.minutes = 50.0 if d["time"] == "night" else 20.0
		for kill: bool in [false, true]:
			var c: Creature = m.spawn_creature(NAN, NAN, d["id"])
			var r: Dictionary = {"c": c, "id": d["id"], "kill": kill, "near": 1e9, "voice": 0, "hit": 0.0, "end": -1.0, "at": -1.0, "bad": false, "stay": float(d["stay_seconds"])}
			c.voiced.connect(func(_i: String, _p: Vector3, _v: float) -> void: r["voice"] += 1)
			runs.append(r)
	var t: float = 0.0
	var left: int = runs.size()
	while left > 0 and t < 190.0:
		await get_tree().process_frame
		var dt: float = 1.0 / 60.0
		t += dt
		for r: Dictionary in runs:
			if r["end"] >= 0.0:
				continue
			var c: Creature = r["c"] if is_instance_valid(r["c"]) else null
			if c == null or c.gone:
				r["end"] = t
				left -= 1
				continue
			if not c.position.is_finite() or not c.body.along(0, 0.5).is_finite():
				r["bad"] = true
			var f: Vector3 = c.focus()
			r["near"] = minf(r["near"], c.distance())
			if f.y > ocean_height(f) - 0.3 and c.fade < 0.3 and not c.dying:
				r["hit"] += dt
			if r["kill"] and t > 14.0 and not c.dying and fmod(t, 1.0) < dt:
				r["at"] = t
				m._on_creature_hit(c, c.wound(100.0, c.body.along(0, 0.5), Vector3.FORWARD), "gun")
	var bad: int = 0
	for r: Dictionary in runs:
		var good: bool = r["end"] > 0.0 and not r["bad"] and r["voice"] > 0
		if r["kill"]:
			good = good and r["end"] - r["at"] < 16.0
		else:
			good = good and r["hit"] > r["stay"] * 0.4
		bad += 0 if good else 1
		say("%s %-4s %s: конец на %.0f с (срок %.0f), ближе всего %.0f м, над водой %.0f с, голос %d%s" % ["да  " if good else "НЕТ ", r["id"], "сбит " if r["kill"] else "ушёл ", r["end"], r["stay"], r["near"], r["hit"], r["voice"], ", исчез за %.1f с" % (r["end"] - r["at"]) if r["kill"] else ""])
	say("жизни: ошибок %d" % bad)
	get_tree().quit()


## Честная охота: каждого из пятнадцати прогоняют настоящими выстрелами, сперва гарпуном, потом винтовкой,
## и после каждого раза сверяются все счётчики, в том числе прочитанные заново из сохранения. -- auto=hunt part=0 of=4
func _hunt() -> void:
	var m: Node = main
	var part: int = 0
	var of: int = 1
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("part="):
			part = int(x.get_slice("=", 1))
		elif x.begins_with("of="):
			of = int(x.get_slice("=", 1))
	m.weather.change_to("overcast", true)
	m.state.stats["hoist"] = 1.0
	var bad: int = 0
	var k: int = 0
	var store: SaveStore = SaveStore.new(SaveStore.place("hunt%d.json" % part), 1)
	for d: Dictionary in Data.creatures:
		k += 1
		if k % of != part:
			continue
		for how: String in ["gun", "rifle"]:
			m.clock.minutes = 50.0 if d["time"] == "night" else 20.0
			m.lamp.set_level(maxi(int(d["from_level"]), 1), true)
			for it: Dictionary in Data.upgrades.items:
				m.state.upgrades[it["id"]] = clampi(int(d["tier"]), 1 if how == "rifle" or it["branch"] == "harpoon" else 0, (it["levels"] as Array).size())
			m.refit()
			for c: Creature in m.harpoon.creatures:
				c.queue_free()
			m.harpoon.creatures.clear()
			var s: GameState = m.state
			var was: Dictionary = {"раз": int(s.creatures.get(d["id"], 0)), "всего": Data.deeds.value(s, "beasts"), "видов": s.creatures.size(), "счёт": s.stat(how + "_kills"), "лом": s.scrap, "собрано": s.stat("scrap")}
			var c: Creature = m.spawn_creature(randf_range(-0.7, 0.7), NAN, d["id"])
			var shots: int = 0
			var hits: int = 0
			var far: float = 0.0
			var old: Vector3 = Vector3.ZERO
			if how == "gun":
				m.take_gun()
			else:
				if m.at_gun:
					m.leave_gun()
				m.player.place(Vector3(0.0, 24.05, -4.0), 0.0)
				m.rifle.take()
			var hp: float = c.hp
			var t: float = 0.0
			while is_instance_valid(c) and not c.gone and not c.dying and t < 170.0:
				await get_tree().process_frame
				t += 1.0 / 60.0
				if not is_instance_valid(c):
					break
				if c.hp < hp:
					hits += 1
					hp = c.hp
				var p: Vector3 = _bulk(c)
				var v: Vector3 = (p - old) * 60.0 if old != Vector3.ZERO else Vector3.ZERO
				old = p
				if p.y < ocean_height(p) - 0.1 or c.fade > 0.5:
					old = Vector3.ZERO
					continue
				far = maxf(far, p.distance_to(m.player.cam.global_position))
				if v.length() > 12.0:
					continue
				if how == "gun":
					var lead: float = p.distance_to(m.harpoon.muzzle()) / float(Data.balance["harpoon"]["speed"])
					_aim_at(p + v * lead)
					if m.harpoon.phase == Harpoon.READY and int(t * 60.0) % 20 == 0:
						m.fire()
						shots += 1
				else:
					var o: Vector3 = m.player.cam.global_position
					m.player.yaw = atan2(-(p.x - o.x), -(p.z - o.z))
					m.player.pitch = atan2(p.y - o.y, Vector2(p.x - o.x, p.z - o.z).length())
					if int(t * 60.0) % 6 == 0 and m.rifle.trigger():
						shots += 1
			await wait(5)
			var fell: bool = is_instance_valid(c) and c.dying
			m.settle()
			store.write(s.to_dict())
			var again: GameState = GameState.from_dict(store.read())
			var same: bool = again.creatures.size() == s.creatures.size() and int(again.creatures.get(d["id"], 0)) == int(s.creatures.get(d["id"], 0)) and again.stat(how + "_kills") == s.stat(how + "_kills") and again.scrap == s.scrap
			var good: bool = fell and int(s.creatures.get(d["id"], 0)) == was["раз"] + 1 and Data.deeds.value(s, "beasts") == was["всего"] + 1 \
				and s.creatures.size() == was["видов"] + (1 if was["раз"] == 0 else 0) and s.stat(how + "_kills") == was["счёт"] + 1 and s.scrap - was["лом"] > 0 and s.scrap - was["лом"] == int(s.stat("scrap") - was["собрано"]) and same
			bad += 0 if good else 1
			say("%s %-4s %-5s: выстрелов %d, попаданий %d, за %.0f с, дальше всего %.0f м, прогнано раз %d, видов %d, +%d лома" % ["да  " if good else "НЕТ ", d["id"], how, shots, hits, t, far, int(s.creatures.get(d["id"], 0)), s.creatures.size(), s.scrap - was["лом"]])
			if how == "rifle":
				m.rifle.put()
	say("охота: ошибок %d" % bad)
	get_tree().quit()


## Самая заметная точка тела над водой.
func _bulk(c: Creature) -> Vector3:
	var best: Vector3 = c.body.along(0, 0.5)
	var k: float = -1.0
	for i: int in c.body.chains.size():
		if (c.body.chains[i]["r"] as Array).is_empty():
			continue
		for j: int in c.body.count(i):
			var p: Vector3 = c.body.point(i, j)
			var up: float = p.y - ocean_height(p)
			var w: float = c.body.radius(i, j) * clampf(up * 2.0, 0.0, 1.0)
			if w > k:
				k = w
				best = p
	return best


func ocean_height(p: Vector3) -> float:
	return main.ocean.height(p.x, p.z)


## Погода в живой игре: -- auto=sky weather=storm at=20 place=dock|gallery|stairs secs=20 lamp=0 yaw=90 pitch=-5 name=x every=5
func _sky() -> void:
	var m: Node = main
	var opt: Dictionary = {}
	for x: String in OS.get_cmdline_user_args():
		opt[x.get_slice("=", 0)] = x.get_slice("=", 1)
	await _window(1200, 754)
	m.clock.minutes = float(opt.get("at", "20"))
	m.weather.change_to(str(opt.get("weather", "storm")), true)
	m.weather.hold_left = 9999.0
	m.lamp.set_level(int(opt.get("lamp", "0")), true)
	m.atmosphere.apply(m.clock.minutes, m.weather, 0.0)
	m.player.place({"dock": Vector3(-14.2, 1.56, -0.4), "gallery": Vector3(1.6, 24.05, -2.9), "slab": Vector3(6.5, 8.05, -5.5)}[opt.get("place", "dock")], deg_to_rad(float(opt.get("yaw", "90"))))
	m.player.pitch = deg_to_rad(float(opt.get("pitch", "-4")))
	if opt.has("hours"):
		m.story.preview(float(opt["hours"]))
		m.story.show_every = opt.has("lights")
	if opt.has("event"):
		for e: Dictionary in m.events.model.all() + [m.story.meet]:
			if e["id"] == opt["event"]:
				m.weather.change_to(e["weather"], true)
				m.events.model.start(e, m.weather)
				m.events.model.k = 1.0
				if m.events._act and opt.has("skip"):
					m.events._act.age = float(opt["skip"])
	if opt.has("free"):
		var f: PackedFloat64Array = str(opt["free"]).split_floats(",")
		var cam: Camera3D = Camera3D.new()
		cam.far = 2200.0
		cam.fov = float(opt.get("zoom", "62"))
		m.add_child(cam)
		cam.look_at_from_position(Vector3(f[0], f[1], f[2]), Vector3(f[3], f[4], f[5]), Vector3.UP)
		cam.make_current()
	if opt.has("zoom"):
		m.player.cam.fov = float(opt["zoom"])
	var hits: Array[int] = [0]
	m.elements.struck.connect(func(_p: Vector3, _f: float) -> void: hits[0] += 1)
	var t: float = 0.0
	var next: float = 1.0
	var n: int = 0
	var secs: float = float(opt.get("secs", "20"))
	while t < secs:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= next:
			next += float(opt.get("every", "4"))
			await _snap("sky_%s_%d" % [opt.get("name", "a"), n])
			n += 1
	say("снимков %d, ударов волн %d за %.0f с, море у причала до %.1f" % [n, hits[0], t, m.ocean.height(-14.0, 0.0)])
	get_tree().quit()


## Выход из игры с уловом на обоих гарпунах и на удочке: всё должно засчитаться один раз.
func _leave() -> void:
	var m: Node = main
	await wait(20)
	var bad: int = 0
	var was: Dictionary = {}
	var box: int = m.state.box.size()
	var keys: Array[String] = ["light_finds", "rod_fish", "gun_kg", "fish_kg"]
	for k: String in keys:
		was[k] = m.state.stat(k)
	var had: int = int(m.state.records["catches"])
	var none: Array[String] = []
	for g: Harpoon in [m.harpoon, m.light]:
		var it: DriftItem = DriftItem.new()
		it.setup(m.table.roll("day", 1.0, none, "drift", m.st, {}), m.ocean, m.fx, Vector3(0, 0, -26), Vector3.ZERO, 105.0)
		m.add_child(it)
		g.caught = it
	m.rod.set("_roll", m._roll_fish())
	m.rod.phase = Rod.SHOW
	m.keep_catch()
	m.keep_catch()
	var got: Dictionary = {"на полках": int(m.state.records["catches"]) - had, "в ящике": m.state.box.size() - box,
		"лёгким": int(m.state.stat("light_finds") - was["light_finds"]), "рыбы": int(m.state.stat("rod_fish") - was["rod_fish"])}
	for pair: Array in [["на полках", 1], ["в ящике", 2], ["лёгким", 1], ["рыбы", 1]]:
		if got[pair[0]] != pair[1]:
			bad += 1
	if m.state.stat("gun_kg") <= was["gun_kg"] or m.state.stat("fish_kg") <= was["fish_kg"]:
		bad += 1
	say("выход с уловом: %s" % got)
	say("ошибок %d" % bad)
	get_tree().quit(bad)
