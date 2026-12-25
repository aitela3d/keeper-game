extends Node3D
## Сборка мира, управление и главный цикл.

var clock: DayClock
var weather: WeatherModel
var state: GameState
var store: SaveStore
var table: FindsTable
var drift: DriftModel
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var atmosphere: Atmosphere
var ocean: Ocean
var station: Station
var harpoon: Harpoon
var rooms: Rooms
var lamp: Lamp
var elements: Elements
var events: EventStage
var watch: Watch
## Дальние огни, карта и то, что с ними связано. Устройство: docs/secret.
var story: Node3D
var tally: Tally
var _feet: float = 0.0
var lens: LensDrops
var rain: Rain
var fx: Fx
var player: Player
var sound: Sound
var hud: Hud
var menu: Menu
var gear: Gear
var looks: Looks
var dock: Dock
var rod: Rod
var rifle: Rifle
## Лёгкий гарпун на причале и то орудие, за которым стоит смотритель.
var light: Harpoon
var gun: Harpoon
var helpers: Helpers
var shelves: Shelves
var bench: Workbench
var journal: Journal
## Все числа с учётом улучшений и сменных деталей.
var st: Dictionary = {}
## Что показывает верстак: "" снаружи, "shop" сама мастерская.
var bench_space: String = ""

var at_gun: bool = false
## Смотритель вываживает рыбу.
var fishing: bool = false
var gun_blend: float = 0.0
var space: String = ""
## Автопрогон и снимки: сохранение игрока не трогаем.
var sandbox: bool = false
## Прочитанные повадки чудищ: без этой ссылки движок забывал бы их с уходом последнего.
var _minds: Dictionary = {}
## Проверка ровности кадров: сохраняться как в настоящей игре, но в отдельную папку.
var rehearse: bool = false
var auto_fire: bool = false
## Левая кнопка удерживается: приближение перед выстрелом.
var aiming: bool = false
var zoom: float = 0.0
## Для замера цены ореола.
var glow_off: bool = false

var _shots: int = 0
var _sleeping: bool = false
var _warming: bool = false
var _phase_before: String = ""
var _save_left: float = 30.0
var _recent: Array[String] = []
var _recent_fish: Array[String] = []
var visits: VisitsModel
var _empty: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	sandbox = not args.is_empty()
	clock = DayClock.new(Data.balance["day"])
	weather = WeatherModel.new(Data.balance["weather"], rng)
	table = FindsTable.new(Data.finds, Data.balance["conditions"], rng, Data.balance["economy"]["fade_old"])
	drift = DriftModel.new(Data.balance["drift"], rng)
	# Проверка сборки: какое сохранение видит эта программа. Само сохранение при этом не читается и не пишется.
	if "where" in args:
		print("сохранение: ", SaveStore.place("save.json"))
		get_tree().quit()
	store = SaveStore.new(SaveStore.place("save.json"), int(Data.balance["save"]["copies"]))
	state = GameState.new()
	if not sandbox:
		var saved: Dictionary = store.read()
		if not saved.is_empty():
			state = GameState.from_dict(saved)
	visits = VisitsModel.new(Data.balance["visits"], rng, state.visits)
	if state.clock_minutes >= 0.0:
		clock.minutes = state.clock_minutes
		clock.day_index = state.day_index
	if state.weather in weather.types():
		weather.change_to(state.weather, true)
		weather.away = state.weather_away.duplicate()

	tally = Tally.new(state)
	atmosphere = Atmosphere.new()
	ocean = Ocean.new()
	station = Station.new()
	harpoon = Harpoon.new()
	rooms = Rooms.new()
	lamp = Lamp.new()
	rain = Rain.new()
	fx = Fx.new()
	elements = Elements.new()
	elements.ocean = ocean
	elements.fx = fx
	elements.atmosphere = atmosphere
	player = Player.new()
	sound = Sound.new()
	add_child(Tap.new())
	gear = Gear.new()
	gear.gun = harpoon
	gear.station = station
	gun = harpoon
	light = Harpoon.new()
	light.spec = Harpoon.LIGHT
	light.items = harpoon.items
	light.creatures = harpoon.creatures
	light.ocean = ocean
	dock = Dock.new()
	dock.player = player
	rifle = Rifle.new()
	rifle.player = player
	dock.roll_crane = func() -> Dictionary: return table.roll(clock.phase(), 1.0, _recent, "drift", st, state.collection)
	rod = Rod.new()
	rod.roll_fish = _roll_fish
	for n: Node3D in [dock, rod, rifle]:
		n.set("ocean", ocean)
		n.set("fx", fx)
		n.set("gear", gear)
	events = EventStage.new()
	events.main = self
	events.model = EventsModel.new(Data.events, Data.secret_events, rng, state.event_wait)
	helpers = Helpers.new()
	helpers.gear = gear
	helpers.station = station
	for n: Node in [atmosphere, ocean, station, harpoon, rooms, lamp, rain, fx, elements, player, sound, gear, light, dock, rod, rifle, helpers, events]:
		n.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(n)
	sound.process_mode = Node.PROCESS_MODE_ALWAYS
	watch = Watch.new()
	watch.count = state.watches
	rooms.card.add_child(watch)
	watch.rang.connect(func(at: Vector3) -> void: sound.play("watch_bell", at, -10.0, 0.0, 9.0))
	story = (load("res://docs/secret/src/story.gd") as GDScript).new()
	story.main = self
	story.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(story)
	shelves = Shelves.new()
	rooms.shop.add_child(shelves)
	looks = Looks.new()
	looks.main = self
	add_child(looks)
	for n: Node in station.find_children("*", "VisualInstance3D", true, false) + gear.find_children("*", "VisualInstance3D", true, false) + harpoon.find_children("*", "VisualInstance3D", true, false) + lamp.lever.find_children("*", "VisualInstance3D", true, false) + light.find_children("*", "VisualInstance3D", true, false) + dock.find_children("*", "VisualInstance3D", true, false) + rod.find_children("*", "VisualInstance3D", true, false):
		if not n is Light3D:
			(n as VisualInstance3D).layers = 2
	station.mark_shell()
	SunShadow.mark(station, "station")
	SunShadow.mark(harpoon, "harpoon")
	looks.all(state)
	SunShadow.mark(light, "lightgun")
	SunShadow.mark(dock, "dock_gear")
	for n: Node in [gear, rod, lamp.lever]:
		SunShadow.mark(n)
	harpoon.ocean = ocean
	lamp.set_level(state.lamp_level, true)
	var ui: CanvasLayer = CanvasLayer.new()
	add_child(ui)
	add_child(Crisp.new())
	lens = LensDrops.new()
	ui.add_child(lens)
	hud = Hud.new()
	menu = Menu.new()
	menu.main = self
	bench = Workbench.new()
	bench.main = self
	bench.process_mode = Node.PROCESS_MODE_PAUSABLE
	journal = Journal.new()
	journal.main = self
	journal.process_mode = Node.PROCESS_MODE_PAUSABLE
	ui.add_child(hud)
	ui.add_child(bench)
	ui.add_child(journal)
	ui.add_child(menu)
	gear.adopt(rooms.kit, "light.")
	refit()
	shelves.refresh(state)
	dock.fill(state.box)
	_wire()
	atmosphere.apply(clock.minutes, weather, 0.0)
	ocean.set_state(atmosphere.sea_state)
	_phase_before = clock.phase()
	for i: int in int(Data.balance["drift"]["start_count"]):
		_spawn_item(true)
	_apply_settings()
	Settings.changed.connect(_apply_settings)
	set_space("")
	if args.is_empty():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_tree().auto_accept_quit = false
		await _warm()
		create_tween().tween_method(hud.shade, 1.0, 0.0, 2.2)
		if OS.has_environment("SMOTRITEL_PROBE") and ResourceLoader.exists("res://src/dev/probe.gd"):
			var probe: Node = (load("res://src/dev/probe_keys.gd" if OS.get_environment("SMOTRITEL_PROBE").begins_with("keys") else "res://src/dev/probe.gd") as GDScript).new()
			probe.set("main", self)
			add_child(probe)
	else:
		var tool_path: String = "res://src/dev/bench.gd" if args[0].begins_with("bench") or args[0].begins_with("auto") else "res://src/dev/shots.gd"
		if args[0].begins_with("photo") or args[0].begins_with("film"):
			tool_path = "res://src/dev/%s.gd" % args[0].get_slice("=", 0)
		var shots: Node = (load(tool_path) as GDScript).new()
		shots.set("main", self)
		add_child(shots)


## Показывает под чёрным экраном всё, что появится в игре позже: тогда первый выстрел и первая ночь идут без заминки.
func _warm() -> void:
	_warming = true
	player.frozen = true
	hud.title(true)
	hud.shade(1.0)
	hud.letters(true)
	await _frames(3)
	hud.letters(false)
	var kept: Array = [clock.minutes, weather.target]
	var cam: Camera3D = Camera3D.new()
	cam.far = 2200.0
	cam.fov = 75.0
	add_child(cam)
	cam.make_current()
	var show: Node3D = Node3D.new()
	add_child(show)
	for i: int in Data.all_finds.size():
		if Data.all_finds[i].get("late", false):
			continue
		var it: DriftItem = DriftItem.new()
		it.setup({"id": Data.all_finds[i]["id"], "kg": 5.0, "condition": i % 4, "scrap": 0}, ocean, fx, Vector3((i % 14) * 2.0 - 13.0, 0, -18.0 - floorf(i / 14.0) * 3.0), Vector3.ZERO, 105.0)
		show.add_child(it)
	for d: Dictionary in Data.creatures:
		if d.has("model"):
			ChainBody.prepare(d["model"])
	for look: Array in [[20.0, "snow", 0], [47.0, "storm", 2], [36.5, "haze", 1]]:
		clock.minutes = look[0]
		weather.change_to(look[1], true)
		lamp.set_level(look[2], true)
		# Все виды сразу: иначе первое появление каждого собиралось бы на ходу и съедало кадр.
		var met: Array = state.recent.duplicate()
		var beasts: Array[Creature] = []
		for i: int in Data.creatures.size():
			beasts.append(spawn_creature(lerpf(-0.5, 0.5, float(i) / Data.creatures.size()), 30.0 + 4.0 * (i % 3), Data.creatures[i]["id"]))
		state.recent.assign(met)
		harpoon.warm(true)
		hud.title(true, Time.get_ticks_msec() > 4000)
		for f: int in 9:
			atmosphere.apply(clock.minutes, weather, 0.016)
			atmosphere.env.glow_enabled = f % 2 == 0
			lamp.tick(0.016, clock.night_amount(), 0.0, 0.0125, atmosphere.rain)
			if f == 1:
				fx.splash(Vector3(1, 0.5, -20), 1.0)
				fx.smoke(Vector3(0, 24, -9), Vector3.FORWARD)
				fx.drip(Vector3(-1, 6, -20))
				fx.ink(Vector3(-3, 1, -20), 1.0)
			cam.look_at_from_position(Vector3(0, 26.4, -1.2) if f < 5 else Vector3(2.0, 3.0, 24.0), Vector3(0, 1, -24) if f < 5 else Vector3(0, 12, 0))
			rain.tick(cam.global_position, atmosphere.rain, atmosphere.snow, atmosphere.gale, false)
			elements.tick(0.016, true)
			lens.splash(0.5)
			lens.tick(0.016, 0.0, false)
			await _frames(1)
		cam.look_at_from_position(Vector3(-10.6, 3.6, -2.0), Vector3(-15.0, 2.2, 0.8))
		rifle.warm(cam)
		await _frames(4)
		rifle.warm(null)
		harpoon.warm(false)
		for c: Creature in beasts:
			if c:
				harpoon.creatures.erase(c)
				c.queue_free()
		for id: String in ["card", "shop"]:
			set_space(id)
			var room: Node3D = rooms.card if id == "card" else rooms.shop
			rooms.tick(0.016, atmosphere.now["mid"])
			cam.look_at_from_position(room.to_global(Vector3(0, 1.7, 2.2)), room.to_global(Vector3(0.4, 1.0, -1.0)))
			await _frames(4)
		set_space("")
	show.queue_free()
	clock.minutes = kept[0]
	weather.change_to(kept[1], true)
	lamp.set_level(state.lamp_level, true)
	atmosphere.apply(clock.minutes, weather, 0.0)
	player.cam.make_current()
	cam.queue_free()
	await _frames(20)
	hud.title(false)
	player.frozen = false
	_warming = false
	print("Готово через %.1f с, окно %s" % [Time.get_ticks_msec() / 1000.0, get_window().size])
	if not sandbox:
		# Разрешение считается от настоящего размера окна: сменилось окно, пересчитываем.
		get_window().size_changed.connect(_refit_picture)
		_settle_window()
	if not get_window().has_focus() and DisplayServer.get_name() != "headless":
		_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)


## Если в момент запуска Mac сворачивал чужое полноэкранное окно, просьба о полном экране теряется. Повторяем её.
func _settle_window() -> void:
	for pause: float in [1.0, 3.0]:
		await get_tree().create_timer(pause).timeout
		var w: Window = get_window()
		if Settings.values["fullscreen"] and w.has_focus() and w.size.x < DisplayServer.screen_get_size(w.current_screen).x - 8:
			print("окно %s осталось маленьким, прошу полный экран снова" % w.size)
			w.mode = Window.MODE_WINDOWED
			await _frames(2)
			w.mode = Window.MODE_FULLSCREEN


var _shown: Vector2i = Vector2i.ZERO


func _refit_picture() -> void:
	if get_window().size != _shown:
		_shown = get_window().size
		Quality.apply(get_viewport(), atmosphere, ocean, true)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func _wire_gun(g: Harpoon) -> void:
	var big: bool = g == harpoon
	g.fired.connect(func() -> void:
		_shots += 1
		tally.shot()
		player.jolt(1.0 if big else 0.6, Vector2(randf_range(-0.004, 0.004), 0.020 if big else 0.012), 5.0 if big else 3.0)
		fx.smoke(g.muzzle(), -g.part("pitch").global_basis.z)
		sound.play("shot", g.muzzle(), 0.0 if big else -5.0)
		sound.play("rope_out", g.muzzle(), -3.0))
	g.splashed.connect(func(at: Vector3, size: float) -> void:
		fx.splash(at, size)
		sound.play("splash", at, 3.0 if size > 0.9 else -1.0, 0.0, 26.0))
	g.hit_item.connect(func(it: DriftItem) -> void:
		player.jolt(0.45)
		tally.hit()
		tally.far(g.shot_m, true)
		sound.play(_knock(it), it.global_position, 5.0, 0.0, 26.0)
		sound.play("twang", g.muzzle(), -5.0))
	g.hit_creature.connect(func(c: Creature, _head: bool, killed: bool) -> void:
		sound.play("twang", g.muzzle(), -3.0)
		tally.hit()
		tally.far(g.shot_m, true)
		_on_creature_hit(c, killed, "gun"))
	g.shown.connect(func(it: DriftItem) -> void: _show_roll(it.roll))
	g.delivered.connect(_on_delivered.bind(big))
	g.reloaded.connect(func() -> void: sound.play("breech", g.global_position, -7.0))
	g.clicked.connect(func() -> void: sound.play("click", g.global_position, -14.0))
	g.knocked.connect(func(at: Vector3) -> void: sound.play("hit_metal", at, 1.0, 0.0, 26.0))


func _knock(it: DriftItem) -> String:
	return "hit_metal" if not it.find.get("wood", it.find.get("raft", false)) else "hit_wood"


func _wire() -> void:
	elements.struck.connect(_on_struck)
	elements.thunder.connect(func(at: Vector3, volume: float) -> void: sound.play("thunder", at, linear_to_db(volume) + 4.0, 0.10, 60.0))
	elements.crack.connect(func(at: Vector3) -> void: sound.play("ice", at, -4.0, 0.12, 22.0))
	_wire_gun(harpoon)
	_wire_gun(light)
	rod.rung.connect(func(at: Vector3) -> void: sound.play("rod_bell", at, 2.0, 0.02, 20.0))
	rod.cast.connect(func(at: Vector3) -> void: sound.play("cast", at, -3.0))
	rod.plopped.connect(func(at: Vector3) -> void:
		fx.splash(at, 0.3, 0.0)
		sound.play("plop", at, 0.0, 0.05, 14.0))
	rod.shown.connect(_show_roll)
	rod.caught.connect(func(roll: Dictionary) -> void:
		hud.hide_catch()
		tally.fish(roll, rod.fight == null or rod.fight.clean, clock.phase() == "night", weather.main_kind())
		tally.caught(roll, false, _night_no(), weather.main_kind())
		_to_box(roll, float(st["dock_k"]))
		save())
	dock.sent.connect(func() -> void: sound.play("clank", dock.lift_at(), -6.0))
	dock.arrived.connect(func(up: bool) -> void:
		if dock.on_board():
			state.bump("rides")
		if up:
			_unload())
	dock.thumped.connect(func(at: Vector3) -> void: sound.play("clank", at, -8.0, 0.08, 6.0))
	dock.landed.connect(func(roll: Dictionary) -> void:
		state.bump("crane_finds")
		_to_box(roll, 1.0))
	rifle.fired.connect(_on_rifle)
	rifle.cycled.connect(func(at: Vector3) -> void: sound.play("bolt", at, -5.0))
	rifle.rang.connect(func(at: Vector3) -> void: sound.play("shell", at, -9.0, 0.10, 4.0))
	rifle.clicked.connect(func(at: Vector3) -> void: sound.play("click", at, -8.0))
	rifle.loaded.connect(func(at: Vector3) -> void: sound.play("magazine", at, -5.0))
	lamp.clunk.connect(func() -> void: sound.play("lever", Lamp.LEVER_AT, -2.0))
	lamp.settled.connect(func() -> void: player.jolt(0.25))
	station.door_moved.connect(func(id: String, opening: bool) -> void: sound.play(("door_iron" if id == "card" else "door_wood") + ("_open" if opening else "_shut"), station.doors[id]["at"] + Vector3.UP, -7.0))
	player.stepped.connect(func(surface: String, running: bool) -> void:
		var wet: bool = atmosphere.wetness > 0.6 and space == "" and not player.in_well()
		sound.step(surface, wet, running))
	gear.settled.connect(func(_at: Vector3) -> void: bench.seated())
	bench.closed.connect(_leave_bench)
	journal.closed.connect(func() -> void:
		player.frozen = false
		hud.visible = true)
	menu.resumed.connect(_resume)
	menu.quit_asked.connect(_quit)
	menu.wipe_asked.connect(wipe)


## Язык меняется на ходу: надписи, табличка и имя окна.
func _language() -> void:
	if T.lang != str(Settings.values["language"]):
		T.use(Settings.values["language"])
		rooms.words()
		(load("res://docs/secret/src/look.gd") as GDScript).words()
	DisplayServer.window_set_title(T.t("Смотритель"))


## Яркость и контраст: одна правка готовой картинки, нагрузки почти не добавляет.
func grade() -> void:
	var contrast: float = Quality.row("contrast")["k"]
	atmosphere.env.adjustment_enabled = absf(Settings.num("brightness") - 1.0) > 0.01 or contrast != 1.0
	atmosphere.env.adjustment_color_correction = Quality.curve(contrast)
	atmosphere.env.adjustment_brightness = Settings.num("brightness")


func _apply_settings() -> void:
	_language()
	clock.speed = 60.0 / float(Settings.values["day_minutes"])
	sound.volumes()
	grade()
	Quality.apply(get_viewport(), atmosphere, ocean, not sandbox)
	if not sandbox:
		var want: Window.Mode = Window.MODE_FULLSCREEN if Settings.values["fullscreen"] else Window.MODE_WINDOWED
		if get_window().mode != want:
			get_window().mode = want
			if want == Window.MODE_WINDOWED:
				get_window().size = Vector2i(1728, 1080)
				get_window().move_to_center()


# --- Ввод

func _input(event: InputEvent) -> void:
	if menu.visible or bench.visible or journal.visible or sandbox or _warming:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var rel: Vector2 = (event as InputEventMouseMotion).relative
		if at_gun:
			gun.look(rel, Settings.num("mouse"), player.cam.fov)
		elif not fishing:
			player.look(rel)
			rifle.look(rel)
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("pause"):
		_pause()
	elif event.is_action_pressed("use"):
		# Иначе то же нажатие дойдёт до открывшегося верстака и закроет его.
		get_viewport().set_input_as_handled()
		use()
	elif event.is_action_pressed("journal") and not _sleeping:
		aiming = false
		player.frozen = true
		journal.open()
		hud.visible = false
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("fire") and at_gun:
		aiming = true
	elif event.is_action_pressed("fire") and not fishing and rifle.out:
		rifle.trigger()
	elif event.is_action_pressed("reload"):
		var busy: bool = rifle.active() or at_gun or fishing or _sleeping
		var other: Callable = Callable() if busy else _spot().get("other", Callable())
		if other.is_valid():
			other.call()
		else:
			rifle.reload()
	elif event.is_action_pressed("rifle") and rifle.have() and not at_gun and not fishing:
		if rifle.out:
			rifle.put()
		elif space == "" and not player.in_well():
			rifle.take()
		sound.play("mount", player.cam.global_position, -14.0)
	elif event.is_action_released("fire") and aiming:
		aiming = false
		if at_gun:
			fire()


func fire() -> void:
	if gun.phase == Harpoon.READY:
		gun.trigger(gun.eye())


func use() -> void:
	if _sleeping:
		return
	if at_gun:
		leave_gun()
		return
	if fishing:
		if rod.phase == Rod.FIGHT:
			rod.let_go()
			_leave_rod()
		return
	var spot: Dictionary = _spot()
	if spot.has("act"):
		(spot["act"] as Callable).call()


func take_gun(which: Harpoon = null) -> void:
	gun = which if which else harpoon
	at_gun = true
	player.mounted = true
	sound.play("mount", gun.global_position, -8.0)
	if state.tell("gun"):
		hud.hint("Зажми левую кнопку, чтобы прицелиться. Отпусти, и гарпун выстрелит", 7.0)


func leave_gun() -> void:
	hud.hint("", 0.0)
	at_gun = false
	aiming = false
	zoom = 0.0
	hud.zoom = 0.0
	player.mounted = false
	var back: Vector3 = Vector3(sin(gun.look_yaw) * 0.5 - 1.05, 24.05, -3.15) if gun == harpoon else Vector3(-15.25, 1.55, -1.10)
	player.place(back, gun.heading())
	player.pitch = gun.look_pitch


# --- Причал

func _roll_fish() -> Dictionary:
	var roll: Dictionary = table.roll(clock.phase(), float(st["fish_rare"]), _recent_fish, "rod", st, state.collection)
	if not roll.is_empty():
		_recent_fish.append(roll["id"])
		if _recent_fish.size() > 2:
			_recent_fish.pop_front()
	return roll


func use_rod() -> void:
	if rod.phase == Rod.IDLE:
		rod.throw()
		if state.tell("bite"):
			hud.hint("Когда рыба клюнет, зазвенит колокольчик. Можно не спешить, она не сорвётся", 5.0)
	elif rod.phase == Rod.WAIT:
		rod.wind()
	elif rod.phase == Rod.BITE:
		rod.strike()
		fishing = true
		player.mounted = true
		_rod_blend = 0.0
		if state.tell("reel"):
			hud.hint("Зажми левую кнопку и тяни рыбу. Стрелка ушла вправо: отпусти", 8.0)


func _leave_rod() -> void:
	fishing = false
	player.mounted = false
	var f: Vector3 = -player.cam.global_basis.z
	player.place(Vector3(-15.62, 1.55, 1.02), atan2(-f.x, -f.z))
	player.pitch = asin(clampf(f.y, -1.0, 1.0))


## Улов с причала ждёт в ящике. Полный ящик ничего не теряет: лишнее сразу уходит наверх.
func _to_box(roll: Dictionary, k: float) -> void:
	roll["scrap"] = maxi(1, roundi(float(roll["scrap"]) * k))
	if state.box.size() >= int(st["box"]):
		_credit([roll])
		return
	state.box.append(roll)
	dock.fill(state.box)
	if state.box.size() == int(st["box"]) and player.global_position.y < 4.0 and state.tell("box"):
		hud.hint("Ящик полон. Отправь его наверх подъёмником", 5.0)


func _credit(rolls: Array) -> int:
	var could: Array[String] = _affordable()
	var sum: int = 0
	for r: Dictionary in rolls:
		state.add_find(r)
		sum += int(r["scrap"])
	shelves.refresh(state)
	_tell_affordable(could)
	return sum


func _unload() -> void:
	if state.box.is_empty():
		return
	var n: int = state.box.size()
	var fresh: int = 0
	var seen: Array = []
	for r: Dictionary in state.box:
		if not state.collection.has(r["id"]) and not seen.has(r["id"]):
			fresh += 1
			seen.append(r["id"])
	var sum: int = _credit(state.box)
	state.box = []
	dock.fill(state.box)
	sound.play("chute", dock.lift_at(), -4.0)
	hud.hint(T.t("Отправлено в мастерскую: %d, +%s лома%s") % [n, Style.number(sum), T.t(", новых находок %d") % fresh if fresh > 0 else ""], 4.5)
	save()


func nets_count() -> int:
	return NetsModel.count(state.nets_at, Time.get_unix_time_from_system(), st["nets_hour"], st["nets_cap_hours"])


func empty_nets() -> void:
	var n: int = nets_count()
	if n <= 0:
		return
	state.nets_at = NetsModel.after(state.nets_at, Time.get_unix_time_from_system(), st["nets_hour"], st["nets_cap_hours"])
	for i: int in n:
		var roll: Dictionary = table.roll(clock.phase(), 1.0, [], "rod", st, state.collection)
		if not roll.is_empty():
			_to_box(roll, float(Data.balance["fishing"]["net_value_k"]))
	state.bump("net_fish", n)
	sound.play("splash", Dock.NETS_AT + Vector3(0, -1.0, 1.7), -4.0)
	hud.hint(T.t("Из сетей в ящик: %d %s") % [n, Style.plural(n, "рыба", "рыбы", "рыб")], 4.0)
	save()


func fix_hoist() -> void:
	state.scrap -= int(Data.balance["hoist"]["price"])
	state.stats["hoist"] = 1.0
	Tap.play("cash")
	sound.play("clank", Dock.PANEL, 0.0)
	sound.play("whirr", Dock.PANEL, -8.0)
	refit()
	hud.hint("Подъёмник снова работает. На нём можно ездить и самому", 6.0)
	save()


## Что написано у пульта подъёмника. up: пульт на плите.
func _lift_spot(up: bool) -> Dictionary:
	var spot: Dictionary = {"at": Dock.PANEL_UP if up else Dock.PANEL, "r": 1.7, "text": ""}
	var price: int = int(Data.balance["hoist"]["price"])
	if not dock.fixed:
		spot["text"] = T.t("починить подъёмник: %d лома") % price if state.scrap >= price else T.t("подъёмник сломан: на починку нужно %d лома") % price
		if state.scrap >= price:
			spot["act"] = fix_hoist
	elif dock.moving > 0.02:
		return {}
	elif (dock.height > 0.5) != up:
		spot["text"] = "вызвать подъёмник"
		spot["act"] = dock.call_to.bind(up)
	else:
		var n: int = state.box.size()
		spot["text"] = "спуститься" if up else ("подняться" if dock.on_board() else (T.t("отправить ящик наверх: %d") % n if n > 0 else "подъёмник: сначала встань в клеть"))
		if up or n > 0 or dock.on_board():
			spot["act"] = dock.press
		if up and not dock.on_board():
			spot["text"] = "чтобы спуститься, встань в клеть"
			spot.erase("act")
	return spot


# --- Винтовка

func _on_rifle(at: Vector3) -> void:
	var heavy: bool = state.heavy > 0
	if heavy:
		state.heavy -= 1
	state.bump("rifle_shots")
	player.jolt(0.55 * float(st["r_kick"]), Vector2(randf_range(-0.006, 0.006), 0.030) * float(st["r_kick"]), 3.0)
	fx.smoke(at, -player.cam.global_basis.z)
	sound.play("rifle", at, 2.0)
	var cfg: Dictionary = Data.balance["rifle"]
	var cam: Transform3D = player.cam.global_transform
	var h: Dictionary = rifle.trace(cam, harpoon.items, harpoon.creatures, cfg["range"])
	var p: Vector3 = h["point"]
	match str(h["kind"]):
		"creature":
			var dmg: float = float(st["r_damage"]) * (float(Data.balance["harpoon"]["head_multiplier"]) if h["head"] else 1.0) * (float(cfg["heavy_damage"]) if heavy else 1.0)
			var c: Creature = h["creature"]
			state.peak("rifle_m", h["dist"])
			tally.far(h["dist"], false)
			_on_creature_hit(c, c.wound(dmg, p, -cam.basis.z), "rifle")
		"item":
			tally.far(h["dist"], false)
			sound.play(_knock(h["item"]), p, 3.0, 0.1, 26.0)
			fx.splash(p, 0.35, 0.0)
		"water":
			fx.splash(p, 0.55, 1.0)
			sound.play("splash", p, -4.0, 0.15, 22.0)
		"wall":
			sound.play("hit_metal", p, -8.0, 0.2, 9.0)


## Тяжёлые патроны собираются на верстаке из лома.
func make_heavy() -> void:
	var cfg: Dictionary = Data.balance["rifle"]
	if state.scrap < int(cfg["heavy_price"]):
		return
	state.scrap -= int(cfg["heavy_price"])
	state.heavy += int(cfg["heavy_count"])
	Tap.play("cash")
	sound.play("shell", bench.cam.global_position, -14.0)
	save()


## Пересчитывает числа и показывает купленные детали.
func refit() -> void:
	st = Data.upgrades.stats(state)
	harpoon.apply(st)
	light.apply(st)
	rod.st = st
	rifle.apply(st, state)
	dock.apply(st, state)
	lamp.apply(st)
	var now: float = Time.get_unix_time_from_system()
	if float(st["nets_hour"]) > 0.0 and (state.nets_at <= 0.0 or state.nets_at > now):
		state.nets_at = now
	gear.refresh(state)
	light.wide = Upgrades.level(state, "light.dock") >= 4
	station.improve(state)
	helpers.apply(st, state)
	RenderingServer.global_shader_parameter_set("care", float(st["bought"]) / float(Data.upgrades.count_all()))


func bought(_id: String) -> void:
	state.bump("bought")
	save()


func use_bench() -> void:
	player.frozen = true
	hud.visible = false
	bench.open()


func _leave_bench() -> void:
	bench_space = ""
	hud.visible = true
	player.cam.make_current()
	player.frozen = false
	set_space("shop")


## Ближайшее место, где можно что-то сделать.
func _spot() -> Dictionary:
	var p: Vector3 = player.global_position
	var out: Array[Dictionary] = [
		{"at": Harpoon.MOUNT, "r": 2.5, "text": "встать к гарпуну", "act": take_gun},
		{"at": light.mount - Vector3.UP * 0.1, "r": 2.2, "text": "встать к лёгкому гарпуну", "act": take_gun.bind(light)},
		_lift_spot(false),
		_lift_spot(true),
		{"at": Lamp.LEVER_AT, "r": 1.7, "text": T.t("рычаг лампы: %s") % T.low(Data.balance["lamp"]["levels"][lamp.level]["name"]), "act": pull_lever},
	]
	if space == "shop":
		out.append({"at": Rooms.SHOP_AT + Vector3(2.0, 0.8, 1.5), "r": 1.9, "text": T.t("поспать до %s") % T.t("заката" if clock.minutes < clock.phase_start("dusk") else "рассвета"), "act": sleep})
		out.append({"at": Rooms.SHOP_AT + Vector3(-0.25, 0.95, -1.10), "r": 1.9, "text": "верстак", "act": use_bench})
	if space == "card":
		out.append({"at": watch.spot(), "r": 1.5, "text": "нажать кнопку и принять вахту" if watch.due else T.t("вахт отстояно: %d") % state.watches})
		if watch.due:
			out[-1]["act"] = stand_watch
	out.append_array(story.spots())
	if rod.prompt() != "":
		out.append({"at": Rod.BUTT + Vector3(-0.05, 0.9, 0), "r": 1.8, "text": rod.prompt()})
		out[-1]["act"] = use_rod
		if rod.phase == Rod.BITE:
			out[-1]["other"] = rod.wind
			out[-1]["other_text"] = "отпустить"
	if float(st["nets_hour"]) > 0.0:
		var fish: int = nets_count()
		out.append({"at": Dock.NETS_AT, "r": 1.9, "text": T.t("собрать сети: %d %s") % [fish, Style.plural(fish, "рыба", "рыбы", "рыб")] if fish > 0 else "сети пока пустые"})
		if fish > 0:
			out[-1]["act"] = empty_nets
	var best: Dictionary = {}
	var best_k: float = 0.35
	var eye: Vector3 = player.cam.global_position
	var fwd: Vector3 = -player.cam.global_basis.z
	for s: Dictionary in out:
		if s.is_empty():
			continue
		var to: Vector3 = (s["at"] as Vector3) - eye
		if Vector2(to.x, to.z).length() > float(s["r"]) or absf((s["at"] as Vector3).y - p.y - 1.0) > 1.6:
			continue
		var k: float = to.normalized().dot(fwd)
		if k > best_k:
			best_k = k
			best = s
	return best


func stand_watch() -> void:
	var got: Dictionary = WatchModel.stand(state, clock, Data.balance["watch"], story.watch_times())
	if got.is_empty():
		return
	watch.due = false
	watch.count = state.watches
	watch.press()
	story.watched()
	tally.watch(clock, weather.main_kind())
	sound.play("watch_press", watch.spot(), -2.0)
	hud.hint(T.t("Вахта принята, +%d %s") % [got["coins"], Style.plural(int(got["coins"]), "монета", "монеты", "монет")], 4.0)
	save()


## Номер текущей ночи, -1 днём.
func _night_no() -> int:
	return clock.day_index if clock.phase() == "night" else -1


func pull_lever() -> void:
	lamp.use()
	state.bump("lever")
	state.lamp_level = lamp.level
	hud.hint(str(Data.balance["lamp"]["levels"][lamp.level]["name"]), 1.6)


func sleep() -> void:
	_sleeping = true
	player.frozen = true
	var t: Tween = create_tween()
	t.tween_method(hud.shade, 0.0, 1.0, 1.1)
	t.tween_callback(func() -> void:
		clock.sleep()
		events.model.slept(clock.phase())
		tally.slept()
		atmosphere.apply(clock.minutes, weather, 0.0)
		save())
	t.tween_interval(0.7)
	t.tween_method(hud.shade, 1.0, 0.0, 1.6)
	t.tween_callback(func() -> void:
		_sleeping = false
		player.frozen = false)


func _pause() -> void:
	aiming = false
	save()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.open()
	hud.visible = false
	sound.hush(true)


func _resume() -> void:
	get_tree().paused = false
	hud.visible = not (bench.visible or journal.visible)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	sound.hush(false)


## Удалить прогресс и начать заново. Настройки остаются, прежняя игра ложится в папку backup.
func wipe() -> void:
	save(true)
	if store.retire([(load("res://docs/secret/src/look.gd") as GDScript).get("NOW")]) == "":
		push_error("Прежнее сохранение не удалось убрать, прогресс не тронут")
		return
	# С этой строки прежняя игра больше ничего не записывает.
	_warming = true
	hud.visible = true
	hud.shade(1.0)
	hud.title(true)
	menu.visible = false
	bench.visible = false
	journal.visible = false
	await _frames(3)
	get_tree().paused = false
	get_tree().reload_current_scene()


## То, что уже на тросе, на удочке или висит перед глазами, засчитывается и при выходе, со всеми счётчиками.
func keep_catch() -> void:
	for g: Harpoon in [harpoon, light]:
		if is_instance_valid(g.caught):
			if g == harpoon:
				state.add_find(g.caught.roll, g.shot_m)
			else:
				state.bump("light_finds")
				_to_box(g.caught.roll, float(st["dock_k"]))
			tally.caught(g.caught.roll, true, _night_no(), weather.main_kind())
			g.caught = null
	if rod.phase == Rod.LAND or rod.phase == Rod.SHOW:
		var fish: Dictionary = rod.take_roll()
		tally.fish(fish, rod.fight == null or rod.fight.clean, clock.phase() == "night", weather.main_kind())
		tally.caught(fish, false, _night_no(), weather.main_kind())
		_to_box(fish, float(st["dock_k"]))


func _quit() -> void:
	if not sandbox and not _warming:
		keep_catch()
	save(true)
	get_tree().quit()


func _notification(what: int) -> void:
	# Просьба закрыться во время загрузки и заставки выполняется сразу, без записи.
	if what == NOTIFICATION_WM_CLOSE_REQUEST and (hud == null or _warming):
		get_tree().quit()
		return
	if hud == null or sandbox or _warming:
		return
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			_quit()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			Engine.max_fps = 10
			save(true)
			get_tree().paused = true
			sound.hush(true, true)
		NOTIFICATION_APPLICATION_FOCUS_IN:
			Engine.max_fps = int(Settings.values["fps"])
			if not menu.visible:
				_resume()
				if bench.visible or journal.visible:
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			else:
				sound.hush(true)


# --- Мир

func _exit_tree() -> void:
	store.finish()


func _process(delta: float) -> void:
	store.tick()
	if get_tree().paused or _warming:
		return
	step(minf(delta, 0.1))


func step(delta: float) -> void:
	clock.advance(delta)
	weather.advance(delta)
	state.played_seconds += delta
	events.tick(delta)
	atmosphere.apply(clock.minutes, weather, delta)
	ocean.set_state(atmosphere.sea_state)
	# Ореол нужен только лампам и низкому солнцу, пасмурным днём он ничего не даёт.
	atmosphere.env.glow_enabled = atmosphere.glow_allowed and not glow_off and (space != "" or clock.night_amount() > 0.01 or (atmosphere.now["glow"] as Vector3).x > 0.4)
	_camera(delta)
	_drift(delta)
	_creatures(delta)
	harpoon.tick(delta, harpoon.eye(), at_gun and gun == harpoon)
	light.tick(delta, light.eye(), at_gun and gun == light)
	rod.mood = weather.value("bite", 1.0) * events.model.value("bite", 1.0)
	rod.hold = auto_fire if sandbox else Input.is_action_pressed("fire")
	rod.tick(delta, player.cam.global_transform)
	if fishing and rod.phase == Rod.IDLE:
		_leave_rod()
	dock.tick(delta, clock.night_amount(), space == "" and not player.in_well())
	rifle.usable = space == "" and not player.in_well() and not at_gun and not fishing and not bench.visible and not _sleeping
	rifle.want_aim = Input.is_action_pressed("aim") and not sandbox
	player.times = rifle.zoom_times() if rifle.active() else 1.0
	player.drift = rifle.sway(1.0) if rifle.active() else Basis.IDENTITY
	for group: String in ["cargo", "parts", "strange"]:
		table.mood[group] = weather.loot(group) * events.model.loot(group)
	table.veil = weather.value("veil", 0.0)
	drift.supply = weather.value("supply", 1.0) * events.model.value("supply", 1.0) * float(st["supply"]) * (float(st["supply_night"]) if clock.night_amount() > 0.5 else 1.0)
	var night: float = clock.night_amount()
	lamp.indoors = indoors()
	atmosphere.far_look(gun_blend > 0.99)
	lamp.tick(delta, maxf(night, 0.35 * weather.share("haze") + 0.25 * weather.share("rain") + 0.7 * weather.share("fog") + 0.5 * weather.share("storm") + 0.4 * weather.share("snow")), _beam_to(night), float(atmosphere.now["density"]), atmosphere.rain)
	if bench.visible:
		set_space(bench_space)
	else:
		_spaces(delta)
	helpers.tick(delta, night, harpoon.items, harpoon.creatures, harpoon.look_yaw, space == "")
	rooms.tick(delta, atmosphere.now["mid"])
	var call: bool = WatchModel.ready(state, clock)
	if call and not watch.due:
		watch.call_out()
		if state.tell("watch"):
			hud.hint("Звонит старый прибор под лампой. Нажми на нём кнопку, чтобы принять вахту", 8.0)
	watch.due = call
	watch.tick(delta)
	story.tick(delta)
	var feet: float = player.global_position.y
	tally.live(delta, clock, lamp.level, minf(feet - _feet, 0.5) if player.in_well() and not dock.on_board() else 0.0, weather.share("storm") > 0.6, space == "" and feet > 23.0 and not player.in_well())
	_feet = feet
	var roofed: bool = space != "" or (player.in_well() and not bench.visible)
	rain.tick(get_viewport().get_camera_3d().global_position, atmosphere.rain, atmosphere.snow, atmosphere.gale, roofed)
	elements.tick(delta, true)
	lens.tick(delta, 0.0 if roofed or player.in_lantern() or bench.visible or journal.visible else minf(atmosphere.rain * 1.6, 1.0) * (0.6 + 0.8 * atmosphere.storm), at_gun or rifle.active())
	if gun.phase == Harpoon.REEL or gun.phase == Harpoon.STUCK:
		player.jolt((0.16 + 0.20 * gun.tension * gun.winch) * (1.0 if gun == harpoon else 0.6))
	sound.tick(delta, self)
	hud.aiming = at_gun or rifle.active()
	hud.in_reach = (gun.in_reach and gun.phase == Harpoon.READY) if at_gun else rifle.ready_to_fire()
	hud.scope = rifle.scoped()
	hud.rounds = rifle.rounds if rifle.active() else -1
	hud.rounds_all = int(st["r_rounds"])
	hud.heavy = state.heavy
	hud.gauge = rod.fight if rod.phase == Rod.FIGHT else null
	var spot: Dictionary = {} if at_gun or fishing or _sleeping or rifle.aim > 0.3 else _spot()
	var offer: String = ("%s  %s" % [Settings.key_name("use"), T.t(spot["text"])] if spot.has("act") else T.t(spot["text"])) if spot.has("text") else ""
	if spot.has("other"):
		offer += "      %s  %s" % [Settings.key_name("reload"), T.t(spot["other_text"])]
	hud.prompt(offer)
	if clock.phase() != _phase_before:
		_phase_before = clock.phase()
		save()
	_save_left -= delta
	if _save_left <= 0.0:
		_save_left = 30.0
		save()


## Луч идёт за взглядом: за орудием или с винтовкой.
func _beam_to(night: float) -> float:
	if not is_nan(story.beam_aim):
		return story.beam_aim
	if night <= 0.2:
		return NAN
	if at_gun:
		return gun.heading()
	return player.yaw if rifle.active() else NAN


var _rod_blend: float = 0.0


## Камера у удочки смотрит туда, где ходит рыба.
func _rod_camera(delta: float) -> void:
	_rod_blend = move_toward(_rod_blend, 1.0, delta * 1.6)
	var look: Vector3 = rod.tip().lerp(rod.hook(), 0.62 if rod.phase == Rod.FIGHT else 0.25)
	var to: Vector3 = look - Rod.EYE
	to.y = maxf(to.y, -to.length() * 0.42)
	var want: Transform3D = Transform3D(Basis.looking_at(to), Rod.EYE)
	want.basis = want.basis * player.shake_basis(delta)
	var now: Transform3D = player.cam.global_transform
	player.cam.global_transform = now.interpolate_with(want, 1.0 - exp(-delta * lerpf(2.0, 5.0, _rod_blend)))
	player.cam.fov = lerpf(player.cam.fov, Settings.num("fov"), 1.0 - exp(-delta * 8.0))


func _camera(delta: float) -> void:
	if fishing:
		_rod_camera(delta)
		return
	gun_blend = move_toward(gun_blend, 1.0 if at_gun else 0.0, delta * 3.0)
	if at_gun:
		var e: Transform3D = gun.eye()
		e.basis = e.basis * player.shake_basis(delta)
		var k: float = smoothstep(0.0, 1.0, gun_blend)
		player.cam.global_transform = player.cam.global_transform.interpolate_with(e, k) if k < 1.0 else e
		# Приближение: плавно внутрь, а после выстрела чуть медленнее обратно, чтобы увидеть попадание.
		var near: bool = aiming or (Input.is_action_pressed("aim") and not sandbox)
		zoom = move_toward(zoom, 1.0 if near else 0.0, delta * (4.2 if near else (0.9 if gun.phase == Harpoon.FLY else 2.6)))
		var times: float = lerpf(1.0, gun.zoom_times(), smoothstep(0.0, 1.0, zoom))
		var full: float = tan(deg_to_rad(Settings.num("fov")) * 0.5)
		player.cam.fov = rad_to_deg(2.0 * atan(full / times)) + player.fov_kick()
		hud.zoom = zoom


func _spaces(delta: float) -> void:
	var p: Vector3 = player.global_position
	var r: float = Vector2(p.x, p.z).length()
	var next: String = ""
	if rooms.card.visible and p.y > 19.0 and p.y < 24.0 and p.x < -2.30 and r < 10.0:
		next = "card"
	elif rooms.shop.visible and p.y > 7.0 and p.y < 11.0 and p.z < -2.30 and absf(p.x) < 2.9:
		next = "shop"
	space = next
	player.roofed = space != ""
	for id: String in station.doors:
		var at: Vector3 = station.doors[id]["at"]
		var near: bool = not at_gun and absf(p.y - at.y) < 1.5 and Vector2(p.x - at.x, p.z - at.z).length() < (2.1 if station.doors[id]["want"] else 1.75) and (r < 2.4 or space == id)
		if space == "" and r > 2.4:
			station.shut(id)
		else:
			station.swing(id, near, delta)
	_show_rooms()


## "" снаружи или в колодце, card / shop внутри комнат.
func set_space(id: String) -> void:
	space = id
	_show_rooms()


func _show_rooms() -> void:
	var open_card: bool = float(station.doors["card"]["open"]) > 0.0
	var open_shop: bool = float(station.doors["shop"]["open"]) > 0.0
	rooms.card.visible = space == "card" or open_card
	rooms.shop.visible = space == "shop" or (open_shop and not bench.visible)
	var sealed: bool = (space == "card" and not open_card) or (space == "shop" and not open_shop)
	station.show_rooms(rooms.card.visible, rooms.shop.visible, sealed)
	for n: Node3D in [harpoon, light, dock, rod, rifle]:
		n.visible = not sealed
	# Комнаты просторнее башни: то, что висит на её стене снаружи, иначе торчит внутри.
	gear.visible = not (rooms.card.visible or rooms.shop.visible)
	atmosphere.indoors(sealed)
	RenderingServer.global_shader_parameter_set("rooms_on", Vector2(float(rooms.card.visible), float(rooms.shop.visible)))


func indoors() -> float:
	if space == "card" or space == "shop":
		return 1.0
	if bench.visible:
		return 0.0
	return 0.75 if player.in_well() else 0.0


# --- Предметы на воде

## near: уже в секторе (начало игры). soon: подойдёт через несколько секунд, чтобы море не пустовало.
func _spawn_item(near: bool = false, soon: bool = false) -> void:
	var phase: String = clock.phase()
	var rare: float = float(Data.balance["lamp"]["levels"][lamp.level]["rare"]) * float(st["rare"]) * float(st["night_rare"]) if clock.night_amount() > 0.5 else 1.0 + 0.12 * lamp.level * (weather.share("haze") + 2.0 * weather.share("fog")) + (float(st["rare"]) - 1.0) * 0.5
	var roll: Dictionary = story.instead(st)
	if roll.is_empty():
		roll = table.roll(phase, rare, _recent, "drift", st, state.collection)
	_recent.append(roll["id"])
	if _recent.size() > 3:
		_recent.pop_front()
	var cfg: Dictionary = Data.balance["drift"]
	# Точка, где предмет пройдёт ближе всего к пушке, лежит в её секторе обстрела.
	# С причала море видно в другую сторону, поэтому и добыча идёт мимо него.
	var low: bool = on_dock()
	var side: float = rng.randf_range(-1.05, 1.05) * (0.8 if soon else 1.0) * (1.7 if low else 1.0) - (PI * 0.5 if low else 0.0)
	var dist: float = rng.randf_range(cfg["near_radius"], cfg["far_radius"]) if not low else rng.randf_range(23.0, 42.0)
	var closest: Vector3 = Vector3(sin(side) * dist, 0, -cos(side) * dist)
	var turn: float = rng.randf_range(-0.35, 0.35)
	# У причала течение огибает его дугой: предмет идёт поперёк взгляда, с какой бы стороны ни плыл.
	var dir2: Vector2 = (Ocean.WIND if not low else Vector2(closest.z, -closest.x).normalized()).rotated(turn)
	if rng.randf() < 0.35:
		dir2 = -dir2
	var dir: Vector3 = Vector3(dir2.x, 0, dir2.y)
	# Течение огибает платформу: если путь ведёт прямо в опоры, сдвигаем его вбок.
	var perp: Vector3 = Vector3(-dir.z, 0, dir.x)
	var miss: float = closest.dot(perp)
	var keep: float = 21.0 if low else 17.0
	if absf(miss) < keep:
		closest += perp * (signf(miss if absf(miss) > 0.1 else -perp.z) * keep - miss)
	var speed: float = rng.randf_range(cfg["speed_min"], cfg["speed_max"])
	var lead: float = rng.randf_range(-24.0, 6.0) if near else sqrt(maxf(float(cfg["life_radius"]) ** 2 - closest.length_squared(), 100.0)) * rng.randf_range(0.42, 0.66)
	if soon:
		lead = sqrt(maxf(63.0 ** 2 - closest.length_squared(), 100.0))
		speed = maxf(speed, 1.15)
	var it: DriftItem = DriftItem.new()
	it.setup(roll, ocean, fx, closest - dir * lead, dir * speed, cfg["life_radius"])
	it.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(it)
	harpoon.items.append(it)


func _drift(delta: float) -> void:
	var seen: int = 0
	for i: int in range(harpoon.items.size() - 1, -1, -1):
		var it: DriftItem = harpoon.items[i]
		if it.gone:
			harpoon.items.remove_at(i)
			it.queue_free()
		elif not it.hooked and it.leaving <= 0.0:
			seen += 1
	if drift.step(delta, seen):
		_spawn_item()
	var close: bool = false
	for it: DriftItem in harpoon.items:
		close = close or (not it.hooked and (_reachable(it.global_position) or _reachable(it.global_position + it.velocity * 8.0)))
	_empty = 0.0 if close else _empty + delta
	if _empty > float(Data.balance["drift"]["nudge_seconds"]):
		_empty = 0.0
		drift.restart()
		if seen >= int(Data.balance["drift"]["max_visible"]):
			_let_go_farthest()
		_spawn_item(false, true)


## Самый дальний предмет, до которого уже не достать, растворяется в тумане и освобождает место.
func _let_go_farthest() -> void:
	var worst: DriftItem = null
	for it: DriftItem in harpoon.items:
		if not it.hooked and it.leaving <= 0.0 and (worst == null or it.global_position.distance_to(player.global_position) > worst.global_position.distance_to(player.global_position)):
			worst = it
	if worst:
		worst.leaving = 0.01


## Предмет в секторе обстрела и в пределах троса.
func _reachable(p: Vector3) -> bool:
	if on_dock():
		var to: Vector3 = p - light.mount
		return absf(atan2(to.z, -to.x)) < float(Harpoon.LIGHT["yaw"]) - 0.06 and Vector2(to.x, to.z).length() < float(st["range"]) * 0.62 - 3.0 and light.sees(p)
	return absf(atan2(p.x, Harpoon.MOUNT.z - p.z)) < Harpoon.YAW_LIMIT - 0.06 and Vector2(p.x, p.z).length() < float(st["range"]) - 8.0


## Смотритель внизу, у воды.
func on_dock() -> bool:
	return player.global_position.y < 4.0


func _show_roll(roll: Dictionary) -> void:
	var f: Dictionary = Data.finds_by_id[roll["id"]]
	var cond: Dictionary = Data.balance["conditions"][int(roll["condition"])]
	var preview: bool = not state.collection.has(roll["id"]) and not state.box.any(func(r: Dictionary) -> bool: return r["id"] == roll["id"])
	var better: bool = not preview and state.collection.has(roll["id"]) and float(roll["kg"]) > float(state.collection[roll["id"]]["best_kg"])
	var worth: int = roundi(float(roll["scrap"]) * (float(st["dock_k"]) if on_dock() else 1.0))
	hud.show_catch(f["name"], T.t("%s,  %s+%d лома") % [Style.kilos(roll["kg"]), "" if f["group"] == "fish" else agree(str(cond["name"]), str(f["g"])) + ",  ", worth], "новая находка" if preview else ("тяжелее прежней" if better else ""))
	sound.play("catch_new" if preview else "catch", player.cam.global_position - player.cam.global_basis.z * 2.0, -9.0)


## Состояние согласуется с родом находки.
func agree(word: String, gender: String) -> String:
	match "" if T.english else gender:
		"m": return {"ржавая": "ржавый", "потёртая": "потёртый", "хорошая": "хороший", "как новая": "как новый"}.get(word, word)
		"n": return {"ржавая": "ржавое", "потёртая": "потёртое", "хорошая": "хорошее", "как новая": "как новое"}.get(word, word)
		"p": return {"ржавая": "ржавые", "потёртая": "потёртые", "хорошая": "хорошие", "как новая": "как новые"}.get(word, word)
	return T.t(word)


func _on_delivered(it: DriftItem, big: bool) -> void:
	hud.hide_catch()
	if big:
		var could: Array[String] = _affordable()
		state.add_find(it.roll, harpoon.shot_m)
		shelves.refresh(state)
		_tell_affordable(could)
	else:
		state.bump("light_finds")
		_to_box(it.roll, float(st["dock_k"]))
	tally.caught(it.roll, true, _night_no(), weather.main_kind())
	story.caught(it.roll)
	harpoon.items.erase(it)
	it.queue_free()
	sound.play("chute" if big else "hit_wood", harpoon.global_position + Vector3(0.8, -1.0, 0.8) if big else dock.lift_at(), -6.0)
	save()


## Какие улучшения уже по карману.
func _affordable() -> Array[String]:
	var out: Array[String] = []
	for it: Dictionary in Data.upgrades.items:
		if Data.upgrades.barrier(state, it["id"]) == "":
			out.append(it["id"])
	return out


func _tell_affordable(before: Array[String]) -> void:
	for id: String in _affordable():
		if not before.has(id):
			# Где верстак, говорится один раз, дальше только короткая новость.
			var first: bool = state.tell("afford")
			hud.hint(T.t("Лома хватает на улучшение: %s. Верстак внизу, в мастерской" if first else "Лома хватает на улучшение: %s") % T.low(Data.upgrades.next(state, id)["name"]), 5.0 if first else 3.0)
			return


# --- Чудища

func _creatures(delta: float) -> void:
	player.shove = Vector3.ZERO
	for i: int in range(harpoon.creatures.size() - 1, -1, -1):
		var c: Creature = harpoon.creatures[i]
		c.beam = Vector3(-sin(lamp.heading), 0, -cos(lamp.heading))
		c.lamp_on = clock.night_amount() * minf(lamp.level, 1.0)
		if c is Visitor:
			var v: Visitor = c
			v.invited = not state.box.is_empty() and dock.at_bottom() and story.lets_in(v)
			if v.on_deck() and on_dock() and not at_gun and not fishing:
				var gap: float = Vector2(player.global_position.x - v.presence().x, player.global_position.z - v.presence().z).length()
				player.shove = (Vector3(-14.4, 0, 0) - player.global_position * Vector3(1, 0, 1)).limit_length(1.0) * smoothstep(3.4, 1.4, gap) * 4.6
		if c.gone:
			harpoon.creatures.remove_at(i)
			c.queue_free()
	var outside: bool = space == "" and not player.in_well() and not bench.visible and not _sleeping
	if visits.step(delta, clock.day_index, clock.phase(), clock.phase_progress(), lamp.level, harpoon.creatures.size(), outside, not Data.creatures.any(func(c: Dictionary) -> bool: return str(c["time"]) == "night" and state.creatures.has(c["id"]))):
		spawn_creature()


func spawn_creature(at_angle: float = NAN, at_dist: float = NAN, id: String = "") -> Creature:
	var d: Dictionary = Data.creatures_by_id.get(id, {}) if id != "" else CreatureTable.pick(Data.creatures, "night" if clock.night_amount() > 0.5 else "day", lamp.level, int(st["tier"]), rng, Data.balance["guests"], state.recent, state.creatures)
	if not d.has("script"):
		return null
	CreatureTable.remember(state.recent, d["id"], Data.balance["guests"])
	if not _minds.has(d["script"]):
		_minds[d["script"]] = load(d["script"])
	var c: Creature = (_minds[d["script"]] as GDScript).new()
	c.setup(d, ocean, fx)
	var a: float = rng.randf_range(-0.85, 0.85) - (PI * 0.5 if on_dock() else 0.0) if is_nan(at_angle) else at_angle
	var r: float = float(d["max_radius"]) + rng.randf_range(0.0, 8.0) if is_nan(at_dist) else at_dist
	c.position = Vector3(sin(a) * r, 0, -cos(a) * r)
	c.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(c)
	c.voiced.connect(func(id: String, at: Vector3, volume: float) -> void:
		if c.may_say(id):
			sound.voice(id, at, volume))
	harpoon.creatures.append(c)
	if c is Visitor:
		(c as Visitor).took.connect(_robbed.bind(c))
	return c


## Чудище забрало часть улова. Редкие находки оно не берёт.
func _robbed(v: Visitor) -> void:
	if not dock.at_bottom() or state.box.is_empty():
		return
	v.loot = state.steal(func(r: Dictionary) -> bool: return str(Data.finds_by_id.get(r["id"], {}).get("group", "")) in ["strange", "story"])
	if v.loot.is_empty():
		return
	dock.fill(state.box)
	sound.play("chute", Visitor.BOX, -8.0)
	save()
	# Что делать с вором, объясняется один раз. Дальше кражу слышно по стуку ящика.
	if not state.tell("theft"):
		return
	var n: int = v.loot.size()
	if n == 1:
		hud.hint(T.t("Чудище утащило вещь из ящика. Подстрели его, и она вернётся"), 6.0)
	else:
		hud.hint(T.t("Чудище утащило %d %s из ящика. Подстрели его, и они вернутся") % [n, Style.plural(n, "вещь", "вещи", "вещей")], 6.0)


## Волна ударила рядом: брызги на объектив, дрожь, шум.
func _on_struck(at: Vector3, force: float) -> void:
	sound.wave_hit(at, force)
	var eye: Vector3 = player.cam.global_position
	var d: float = eye.distance_to(at)
	if space != "" or player.in_well() or bench.visible or d > 14.0:
		return
	lens.splash(force * smoothstep(14.0, 3.0, d), at_gun or fishing)
	player.jolt(0.7 * force * smoothstep(9.0, 2.0, d))


func _on_creature_hit(c: Creature, killed: bool, how: String) -> void:
	c.set_meta("hits", int(c.get_meta("hits", 0)) + 1)
	player.jolt(0.8)
	sound.play("hit_flesh", c.global_position, 4.0, 0.05, 30.0)
	if killed:
		var fresh: bool = not state.creatures.has(c.data["id"])
		var worth: int = PlayerModel.reward(c.data, st, Data.balance)
		state.add_creature(c.data["id"], worth)
		var told: String = T.t("Новое чудище: %s. Прогнано,  +%d лома" if fresh else "Чудище прогнано: %s,  +%d лома") % [T.t(c.data["name"]), worth]
		tally.beast(how, c.get_meta("hits"), weather.main_kind())
		if c is Visitor and not (c as Visitor).loot.is_empty():
			for r: Dictionary in (c as Visitor).loot:
				_to_box(r, 1.0)
			(c as Visitor).loot = []
			state.bump("returned")
			told += T.t(".  Улов снова в ящике")
		hud.hint(told, 4.5)
		save()


## Выдаёт заслуженные ранги и достижения.
func settle() -> void:
	var got: Array[Dictionary] = Data.deeds.settle(state)
	if got.is_empty():
		return
	if got.size() > 3:
		var coins: int = 0
		var deeds: int = 0
		for n: Dictionary in got:
			coins += int(n["coins"])
			deeds += int(n["kind"] == "deed")
		var r: String = Data.deeds.rank_name(int(state.stat("rank")))
		hud.news(T.t("Ранг: ") + r.to_lower(), T.t("Новых достижений: %d,  +%d %s") % [deeds, coins, Style.plural(coins, "монета", "монеты", "монет")])
		sound.play("rank", player.cam.global_position, -12.0)
		return
	for n: Dictionary in got:
		var pay: String = "+%d %s" % [n["coins"], Style.plural(int(n["coins"]), "монета", "монеты", "монет")]
		if n["kind"] == "rank":
			hud.news(T.t("Новый ранг: ") + T.low(n["name"]), pay)
		else:
			hud.news(n["name"], "%s,  %s" % [T.t(n["text"]), pay])
	sound.play("rank" if got.any(func(n: Dictionary) -> bool: return n["kind"] == "rank") else "deed", player.cam.global_position, -12.0)


func save(now: bool = false) -> void:
	# Под заставкой время и погода подменены, такое состояние записывать нельзя.
	if (sandbox and not rehearse) or _warming:
		return
	settle()
	state.clock_minutes = clock.minutes
	state.day_index = clock.day_index
	state.weather = weather.target
	state.weather_away = weather.away.duplicate()
	state.lamp_level = lamp.level
	if now:
		store.write(state.to_dict())
	else:
		store.write_later(state.to_dict())


func shot_setup(id: String, s: Dictionary) -> void:
	var g: Array = s.get("gun", [0, 0])
	harpoon.pose(deg_to_rad(g[0]), deg_to_rad(g[1]))
	set_space(s.get("space", ""))
	if s.get("shelf", false):
		for f: Dictionary in Data.finds:
			state.collection[f["id"]] = {"count": 1, "best_kg": 1.0, "best_condition": hash(f["id"]) % 4}
		shelves.refresh(state)
	if s.has("bought"):
		for it: Dictionary in Data.upgrades.items:
			state.upgrades[it["id"]] = mini(int(s["bought"]), (it["levels"] as Array).size())
		refit()
	state.stats["hoist"] = float(s.get("hoist", 0.0))
	dock.apply(st, state)
	for i: int in int(s.get("box", 0)):
		_to_box(table.roll("day", 1.0, _recent_fish, "rod" if i % 3 else "drift", st, {}), 1.0)
	lamp.set_level(int(s.get("lamp", 0)), true)
	lamp.heading = deg_to_rad(float(s.get("beam", [0, 0])[0]))
	lamp.dip = deg_to_rad(float(s.get("beam", [0, 0])[1]))
	if s.has("hours"):
		story.preview(float(s["hours"]))
	watch.count = state.watches
	watch.due = s.get("due", false)
	atmosphere.wetness = 1.0 if atmosphere.rain > 0.5 else 0.45
	RenderingServer.global_shader_parameter_set("wetness", atmosphere.wetness)
	for c: Creature in harpoon.creatures:
		c.queue_free()
	harpoon.creatures.clear()
	if s.has("creature"):
		var cr: Creature = spawn_creature(deg_to_rad(s["creature"][0]), s["creature"][1], str(s.get("who", "n1")))
		cr.rise = 0.0
		cr.fade = 0.0


func shot_tick(cam: Camera3D, s: Dictionary, delta: float) -> void:
	lamp.tick(delta, clock.night_amount(), lamp.heading, float(atmosphere.now["density"]), atmosphere.rain)
	lamp.heading = deg_to_rad(float(s.get("beam", [0, 0])[0]))
	lamp.dip = deg_to_rad(float(s.get("beam", [0, 0])[1]))
	rooms.tick(delta, atmosphere.now["mid"])
	watch.tick(delta)
	story.tick(delta)
	helpers.tick(delta, clock.night_amount(), harpoon.items, harpoon.creatures, 0.0, not s.has("space"))
	rod.tick(delta, cam.global_transform)
	dock.tick(delta, clock.night_amount(), true)
	rain.tick(cam.global_position, atmosphere.rain, atmosphere.snow, atmosphere.gale, s.has("space"))
	elements.tick(delta, true)
	lens.tick(delta, 0.0, false)
