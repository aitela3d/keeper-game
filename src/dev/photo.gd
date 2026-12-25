extends Node
## Парадные снимки с настройками игрока: -- photo=список.json out=папка cfg=settings.cfg [size=1200x753|full] [only=начало,имени] [part=0 of=4]
## Список: {"имя": {"pos", "look", "fov", "at", "weather", "lamp", "beam", "gun", "looks": {место: вид}, "bought", "event", "space", "hours", "drops"}}
## С полем "aim": [поворот, наклон] кадр снимается из-за гарпуна живой игрой, с прицелом. "who", "age", "from": чудище, его возраст и откуда пришло.

var main: Node
var opt: Dictionary = {}
var cam: Camera3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a: String in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_run.call_deferred()


func wait(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


## Настройки игрока, как он их выставил. Его файл только читается.
static func like_player(path: String) -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(path) == OK:
		for key: String in Settings.values:
			Settings.values[key] = cfg.get_value("settings", key, Settings.values[key])


func _run() -> void:
	like_player(str(opt.get("cfg", "")))
	var win: Window = get_window()
	var size: PackedStringArray = str(opt.get("size", "1200x753")).split("x")
	if size.size() == 2:
		win.mode = Window.MODE_WINDOWED
		win.size = Vector2i(int(size[0]), int(size[1]))
	else:
		for i: int in 8:
			win.mode = Window.MODE_FULLSCREEN
			await wait(20)
			if win.size.x > 2000:
				break
			win.mode = Window.MODE_WINDOWED
			await wait(10)
	await wait(5)
	main._apply_settings()
	Quality.apply(get_viewport(), main.atmosphere, main.ocean, true)
	print("окно %s, внутри %s" % [win.size, Quality.inside(get_viewport().get_visible_rect().size)])
	cam = Camera3D.new()
	cam.far = 2500.0
	cam.near = 0.05
	add_child(cam)
	main.weather.hold_left = 99999.0
	var list: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(opt["photo"])))
	var names: Array = list.keys()
	if opt.has("only"):
		names = names.filter(func(n: String) -> bool: return Array(str(opt["only"]).split(",")).any(func(p: String) -> bool: return n.begins_with(p)))
	var of: int = int(opt.get("of", "1"))
	for i: int in names.size():
		if i % of == int(opt.get("part", "0")):
			await _shoot(names[i], list[names[i]])
	print("снято: ", names.size())
	get_tree().quit()


func _dress(s: Dictionary) -> void:
	var looks: Dictionary = s.get("looks", {})
	for id: String in Data.decor.slots:
		main.looks.put(id, str(looks.get(id, "")))
	for it: Dictionary in Data.upgrades.items:
		main.state.upgrades[it["id"]] = mini(int(s.get("bought", 1)), (it["levels"] as Array).size())
	main.refit()


func _shoot(id: String, s: Dictionary) -> void:
	_dress(s)
	var live: bool = s.has("aim")
	main.events.model.active = {}
	main.atmosphere.mood = {}
	if main.events._act:
		main.events._act.queue_free()
		main.events._act = null
	main.weather.change_to(str(s.get("weather", "overcast")), true)
	main.weather.hold_left = 99999.0
	main.clock.minutes = float(s.get("at", 20))
	main.atmosphere.apply(main.clock.minutes, main.weather, 0.0)
	main.ocean.set_state(main.atmosphere.sea_state)
	main.shot_setup(id, s)
	# Полки только с обычными вещами: странные находки в кадр не попадают.
	main.state.collection = {}
	if s.get("found", false):
		for f: Dictionary in Data.finds:
			if not str(f.get("group", "")) in ["strange", "story"]:
				main.state.collection[f["id"]] = {"count": 1, "best_kg": 1.0, "best_condition": hash(f["id"]) % 4}
	main.shelves.refresh(main.state)
	if s.has("event"):
		for e: Dictionary in main.events.model.all():
			if e["id"] == s["event"]:
				main.events.model.start(e, main.weather)
				main.events.model.k = 1.0
				if main.events._act:
					main.events._act.age = float(s.get("skip", 20.0))
	main.set_process(live)
	main.hud.visible = live and s.get("hud", true)
	main.lens.visible = float(s.get("drops", 0.0)) > 0.0 or live
	if live:
		main.player.cam.make_current()
		main.gun = main.harpoon
		main.at_gun = true
		main.gun_blend = 1.0
		main.player.mounted = true
		main.visits = VisitsModel.new(Data.balance["visits"], main.rng, {})
		main.aiming = s.get("near", false)
		main.zoom = 1.0 if main.aiming else 0.0
		main.lamp.low = float(s.get("low", -0.47))
		main.lamp.dip = main.lamp.low
		main.lamp.heading = deg_to_rad(float(s["aim"][0]))
	else:
		main.at_gun = false
		cam.make_current()
		cam.fov = float(s.get("fov", 60))
		var pos: Vector3 = Vector3(s["pos"][0], s["pos"][1], s["pos"][2])
		var look: Vector3 = Vector3(s["look"][0], s["look"][1], s["look"][2])
		if s.has("space"):
			var room: Node3D = main.rooms.card if s["space"] == "card" else main.rooms.shop
			pos = room.to_global(pos)
			look = room.to_global(look)
		cam.look_at_from_position(pos, look, Vector3.UP)
		if float(s.get("drops", 0.0)) > 0.0:
			main.lens.splash(float(s["drops"]))
	var who: Creature = null
	if s.has("who"):
		for c: Creature in main.harpoon.creatures:
			c.queue_free()
		main.harpoon.creatures.clear()
		who = main.spawn_creature(deg_to_rad(float(s.get("from", [0, 34])[0])), float(s.get("from", [0, 34])[1]), str(s["who"]))
		var until: float = float(s.get("age", 14))
		while who.age < until and not who.gone:
			main.ocean._process(1.0 / 30.0)
			who.lamp_on = main.clock.night_amount()
			who.beam = Vector3(-sin(main.lamp.heading), 0, -cos(main.lamp.heading))
			who._process(1.0 / 30.0)
		print("   %s: %s, расстояние %.0f" % [id, who.focus(), who.distance()])
	for i: int in int(s.get("frames", 50)):
		if live:
			var h: Harpoon = main.harpoon
			h.look_yaw = deg_to_rad(float(s["aim"][0]))
			h.look_pitch = deg_to_rad(float(s["aim"][1]))
			if who and s.get("track", false):
				var to: Vector3 = who.focus() + Vector3(float(s.get("off", [0, 0])[0]), float(s.get("off", [0, 0])[1]), 0) - h.eye().origin
				h.look_yaw = clampf(atan2(-to.x, -to.z), -Harpoon.YAW_LIMIT, Harpoon.YAW_LIMIT)
				h.look_pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), Harpoon.PITCH_MIN, Harpoon.PITCH_MAX)
			main.hud.hint("", 0.0)
		await get_tree().process_frame
		if not live:
			var d: float = 1.0 / 60.0
			main.events.tick(d)
			main.atmosphere.apply(main.clock.minutes, main.weather, d)
			main.shot_tick(cam, s, d)
			if s.has("dip"):
				main.lamp.dip = deg_to_rad(float(s["dip"]))
			var air: Atmosphere = main.atmosphere
			air.env.glow_enabled = air.glow_allowed and (s.has("space") or main.clock.night_amount() > 0.01 or (air.now["glow"] as Vector3).x > 0.4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [opt["out"], id])
