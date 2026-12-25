extends Node
## Контрольные снимки: -- shots=ref01,ref07 size=1200x674 at=20 weather=haze frames=50

var main: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var opt: Dictionary = {}
	for a: String in OS.get_cmdline_user_args():
		var p: PackedStringArray = a.split("=")
		if p.size() == 2:
			opt[p[0]] = p[1]
	if not opt.has("shots"):
		return
	var table: Dictionary = Data.read_json("res://data/shots.json")
	var size: PackedStringArray = str(opt.get("size", "1200x674")).split("x")
	var win: Window = get_window()
	# size=full: ровно тот экран, что видит игрок.
	if size.size() == 2:
		win.mode = Window.MODE_WINDOWED
		win.size = Vector2i(int(size[0]), int(size[1]))
	else:
		for i: int in 8:
			win.mode = Window.MODE_FULLSCREEN
			for j: int in 20:
				await get_tree().process_frame
			if win.size.x > 2000:
				break
			win.mode = Window.MODE_WINDOWED
			for j: int in 10:
				await get_tree().process_frame
	get_viewport().scaling_3d_scale = float(opt.get("scale", "1.0"))
	if opt.has("mode"):
		get_viewport().scaling_3d_mode = int(opt["mode"]) as Viewport.Scaling3DMode
	if opt.has("taa"):
		get_viewport().use_taa = opt["taa"] == "1"
	# set=quality:high,resolution:1920x1080,metalfx:quality: снимок ровно с настройками игрока.
	if opt.has("set"):
		await get_tree().process_frame
		for one: String in str(opt["set"]).split(","):
			var v: String = one.get_slice(":", 1)
			if one.begins_with("quality:"):
				Quality.choose(v)
			else:
				Settings.values[one.get_slice(":", 0)] = (v == "true") if v in ["true", "false"] else (int(v) if v.is_valid_int() else v)
		Quality.apply(get_viewport(), main.atmosphere, main.ocean, true)
		main.grade()
		main._language()
	var cam: Camera3D = Camera3D.new()
	cam.far = 2500.0
	cam.near = 0.05
	add_child(cam)
	cam.make_current()
	main.set_process(false)
	main.hud.visible = false
	# late=1: маяк после сорока часов. Вся прокачка и отделка, какую может выбрать хозяин.
	if opt.has("late"):
		for it: Dictionary in Data.upgrades.items:
			main.state.upgrades[it["id"]] = (it["levels"] as Array).size()
		for id: String in Data.decor.slots:
			var options: Array = Data.decor.slots[id]["options"]
			main.looks.put(id, options[int(opt["late"]) % options.size()]["id"])
		main.refit()
	var names: PackedStringArray = str(opt["shots"]).split(",")
	# Произвольные точки: eyes="x,y,z,азимут,наклон;..." Азимут 0 смотрит на -Z, рост против часовой.
	if opt.has("eyes"):
		names = []
		var list: PackedStringArray = str(opt["eyes"]).split(";")
		for i: int in list.size():
			var f: PackedFloat64Array = list[i].split_floats(",")
			var d: Vector3 = Basis(Vector3.UP, deg_to_rad(f[3])) * Basis(Vector3.RIGHT, deg_to_rad(f[4])) * Vector3.FORWARD
			var key: String = "eye%02d" % i
			table[key] = {"pos": [f[0], f[1], f[2]], "look": [f[0] + d.x, f[1] + d.y, f[2] + d.z], "fov": float(opt.get("fov", "75")), "at": 20, "weather": "overcast", "lamp": int(opt.get("lamp", "0")), "beam": Array(str(opt.get("beam", "0,0")).split_floats(",")), "walk": true}
			names.append(key)
	# Взгляд из-за пушки: sights="gun,поворот,наклон;light,поворот,наклон", поворот вправо со знаком минус.
	if opt.has("sights"):
		names = []
		var aims: PackedStringArray = str(opt["sights"]).split(";")
		for i: int in aims.size():
			var a: PackedStringArray = aims[i].split(",")
			var h: Harpoon = main.light if a[0] == "light" else main.harpoon
			var lim: float = float(h.spec["yaw"])
			h.pose(clampf(deg_to_rad(float(a[1])), -lim, lim), deg_to_rad(float(a[2])))
			var e: Transform3D = h.eye()
			var to: Vector3 = e.origin - e.basis.z
			table["sight%02d" % i] = {"pos": [e.origin.x, e.origin.y, e.origin.z], "look": [to.x, to.y, to.z], "fov": float(opt.get("fov", "75")), "at": 20, "weather": "overcast", "lamp": int(opt.get("lamp", "0")), "sight": a}
			names.append("sight%02d" % i)
	for n: String in names:
		var s: Dictionary = table[n]
		var minutes: float = float(opt.get("at", s["at"]))
		main.weather.change_to(str(opt.get("weather", s["weather"])), true)
		main.clock.minutes = minutes
		main.atmosphere.apply(minutes, main.weather, 0.0)
		main.ocean.set_state(main.atmosphere.sea_state)
		if main.has_method("shot_setup"):
			main.shot_setup(n, s)
		if s.has("sight"):
			var h: Harpoon = main.light if s["sight"][0] == "light" else main.harpoon
			var lim: float = float(h.spec["yaw"])
			h.look_yaw = clampf(deg_to_rad(float(s["sight"][1])), -lim, lim)
			h.look_pitch = deg_to_rad(float(s["sight"][2]))
			h._aim_gun(h.eye(), 1.0)
			h._apply_pose()
		cam.fov = s["fov"]
		var pos: Vector3 = Vector3(s["pos"][0], s["pos"][1], s["pos"][2])
		var look: Vector3 = Vector3(s["look"][0], s["look"][1], s["look"][2])
		if s.has("space"):
			var room: Node3D = main.rooms.card if s["space"] == "card" else main.rooms.shop
			pos = room.to_global(pos)
			look = room.to_global(look)
		cam.look_at_from_position(pos, look, Vector3.UP)
		if s.has("walk"):
			# Двери и комнаты ведут себя как при ходьбе: игрок стоит в этой точке.
			main.player.frozen = true
			main.player.place(pos - Vector3.UP * 1.64, 0.0)
			main.rooms.card.visible = pos.x < -2.3 and pos.y > 21.0
			main.rooms.shop.visible = pos.z < -2.3 and pos.y < 11.0 and absf(pos.x) < 2.8 and opt.get("in", "") == "shop"
			for i: int in 40:
				main._spaces(0.05)
		# Окно меняет размер не сразу, а внутреннее разрешение считается от него.
		if opt.has("set"):
			Quality.apply(get_viewport(), main.atmosphere, main.ocean, true)
			main.grade()
			main._language()
			print("окно %s, внутри %s" % [get_viewport().get_visible_rect().size, Quality.inside(get_viewport().get_visible_rect().size)])
		for i: int in int(opt.get("frames", "45")):
			await get_tree().process_frame
			if main.has_method("shot_tick"):
				main.shot_tick(cam, s, 1.0 / 60.0)
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		img.save_png("res://docs/shots/tmp/%s%s.png" % [n, opt.get("tag", "")])
		# burst=6: ещё кадры подряд с той же точки, для tools/assets/blink.py.
		var more: Array[Image] = []
		for i: int in int(opt.get("burst", "0")):
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			more.append(get_viewport().get_texture().get_image())
		for i: int in more.size():
			more[i].save_png("res://docs/shots/tmp/%s%s_b%d.png" % [n, opt.get("tag", ""), i])
	print("снято: ", names)
	get_tree().quit()
