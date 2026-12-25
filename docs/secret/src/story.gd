extends Node3D
## Ведёт историю: предметы по часам, письма, карта, дальние огни, выключатель, развязка и то, что остаётся после неё.

const Lights: GDScript = preload("res://docs/secret/src/lights.gd")
const Wall: GDScript = preload("res://docs/secret/src/wall.gd")
const Tower: GDScript = preload("res://docs/secret/src/far_tower.gd")
const KNIFE_AT: Vector3 = Vector3(-0.735, 0.43, -0.045)
const BOXES: PackedStringArray = ["suitcase", "crate", "cask", "toolbox", "army_crate", "chest", "barrel", "canister", "bucket", "lifebuoy"]

var main: Node
var state: GameState
var cfg: Dictionary = {}
var far: FarLights
var tower: Node3D
var lights: RefCounted
var wall: Node3D
var meet: Dictionary = {"id": "meet", "secs": [96, 96], "fade": 14, "weather": "clear", "hush": 0.75, "act": "res://docs/secret/src/event_meet.gd", "set": {"sea_state": 0.30, "gale": 0.0, "clouds": 0.5, "density": 0.30}}
## Куда смотреть лампе во время развязки, иначе NAN.
var beam_aim: float = NAN
var items: Array[Dictionary] = []
## Для снимков: все дальние огни сразу.
var show_every: bool = false

var _hours: PackedFloat32Array
var _arm: Node3D
var _arm_t: float = 0.0
var _held: bool = false
var _second_t: float = 0.0
var _mug: Node3D
var _fan_t: float = 0.0


func _ready() -> void:
	state = main.state
	cfg = Data.read_json("res://docs/secret/data/lights.json")
	_hours = PackedFloat32Array(Data.secret["story_hours"])
	for f: Dictionary in Data.all_finds:
		if str(f.get("src", "")) == "story":
			items.append(f)
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["step"]) < int(b["step"]))
	far = FarLights.new()
	add_child(far)
	lights = Lights.new()
	lights.story = self
	lights.setup(main, far, cfg["lights"])
	tower = Tower.new()
	add_child(tower)
	wall = Wall.new()
	main.rooms.shop.add_child(wall)
	var k: Node3D = (load("res://assets/models/knife.glb") as PackedScene).instantiate()
	Rooms._own(k)
	k.position = KNIFE_AT
	k.rotation.y = atan2(-0.73, 0.68)
	main.rooms.card.add_child(k)
	Materials.dress(k, true)
	_arm = k.find_child("knife_arm", true, false)
	refresh()


func num(key: String) -> int:
	return int(state.story.get(key, 0))


func ended() -> bool:
	return num("ended") > 0


func have(step: int) -> bool:
	return state.collection.has(items[step]["id"]) or state.box.any(func(r: Dictionary) -> bool: return r["id"] == items[step]["id"])


## У соседа сломалась кнопка: от «Кнопки от прибора» до развязки.
func dark() -> bool:
	return have(8) and not ended()


func mended() -> int:
	return mini(num("mend"), 5)


func hours() -> float:
	return state.played_seconds / 3600.0


## Предмет истории, которому пора приплыть. Пустая строка, если рано.
func due() -> String:
	for i: int in items.size():
		if not have(i):
			return items[i]["id"] if hours() >= _hours[i] else ""
	return ""


## Что пустить вместо обычной находки: предмет истории или подарок соседа. Пустой словарь: ничего особенного.
func instead(st: Dictionary) -> Dictionary:
	var afloat: Array = main.harpoon.items.map(func(it: DriftItem) -> String: return it.roll["id"])
	var id: String = due()
	if id != "" and not afloat.has(id):
		return main.table.make(Data.finds_by_id[id], st)
	if ended() and main.clock.day_index - num("gift") >= 3:
		state.story["gift"] = main.clock.day_index
		var roll: Dictionary = main.table.roll(main.clock.phase(), 3.0, main._recent, "drift", st, state.collection)
		roll["scrap"] = roundi(float(roll["scrap"]) * float(Data.balance["conditions"][3]["scrap"]) / float(Data.balance["conditions"][int(roll["condition"])]["scrap"]))
		roll["condition"] = 3
		return roll
	return {}


## Добыча поднята. Внутри некоторых вещей лежат письма.
func caught(roll: Dictionary) -> void:
	var n: int = num("letters")
	var list: Array = cfg["letters"]
	if n < list.size() and BOXES.has(roll["id"]) and hours() >= float(list[n]) and state.played_seconds - float(state.story.get("letter_at", -9999.0)) > 420.0:
		state.story["letters"] = n + 1
		state.story["letter_at"] = state.played_seconds
		main.hud.hint("Внутри было письмо. Теперь оно висит на стене в мастерской", 5.0)
		main.sound.play("paper", main.player.cam.global_position, -8.0)
	refresh()


func refresh() -> void:
	var second: float = 1.0 if have(3) else 0.0
	wall.refresh(num("letters"), Vector3(second if num("letters") >= 8 else 0.0, 0.0 if ended() else (1.0 if have(5) else 0.0), 1.0 if ended() else 0.0))
	if ended() and _mug == null:
		_mug = Props.make_find(Data.finds_by_id["h_mug"], 0.2)
		Rooms._own(_mug)
		main.rooms.shop.add_child(_mug)
		_mug.position = Vector3(1.78, 0.52, 0.50)
		_mug.rotation.y = 2.2


## Вторая лампочка на приборе: загорается чуть позже нашей кнопки.
func watched() -> void:
	_second_t = 1.1 if (have(4) and not have(8)) or ended() else 0.0
	if dark():
		state.story["mend"] = num("mend") + 1
	if have(9) and not ended():
		state.story["call"] = 1


## После развязки половина чудищ проходит мимо причала.
func lets_in(v: Object) -> bool:
	return not ended() or v.get_instance_id() % 4 < 2


func watch_times() -> int:
	return 2 if ended() else 1


func spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if main.space == "card":
		out.append({"at": main.rooms.card.to_global(KNIFE_AT), "r": 1.35, "text": "выключатель", "act": pull})
	elif main.space == "shop" and num("letters") > 0:
		out.append({"at": main.rooms.shop.to_global(wall.position), "r": 2.2, "text": T.t("карта, листов: %d из %d") % [num("letters"), (cfg["letters"] as Array).size()]})
	return out


## Мир замирает меньше чем на секунду. Рычаг возвращается сам.
func pull() -> void:
	if _held:
		return
	_held = true
	state.story["pull"] = num("pull") + 1
	main.sound.play("knife", main.rooms.card.to_global(KNIFE_AT), -2.0)
	_arm_t = 1.0
	_arm.rotation.x = 1.15
	await get_tree().create_timer(0.09, true, false, true).timeout
	var was: bool = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	Engine.time_scale = 0.0001
	await get_tree().create_timer(0.85, true, false, true).timeout
	Engine.time_scale = 1.0
	AudioServer.set_bus_mute(0, was)
	main.sound.play("knife", main.rooms.card.to_global(KNIFE_AT), -5.0)
	main.hud.hint("Написано же", 2.6)
	_held = false


func tick(delta: float) -> void:
	var night: float = main.clock.night_amount()
	var h: float = hours()
	_arm_t = move_toward(_arm_t, 0.0, delta * 5.0)
	if not _held:
		_arm.rotation.x = 1.15 * smoothstep(0.0, 1.0, _arm_t)
	lights.tick(delta, h, night)
	# Прибор: вторая лампочка.
	var w: Watch = main.watch
	if _second_t > 0.0:
		_second_t -= delta
		if _second_t <= 0.0:
			w.second = 1.0
			main.sound.play("relay", w.spot(), -10.0)
	elif w.due:
		w.second = move_toward(w.second, 1.0 if ended() else 0.0, delta * 0.4)
	elif not ended():
		w.second = move_toward(w.second, 0.0, delta * 0.006)
	# Вентилятор сбивается, пока не нашёлся запасной.
	_fan_t -= delta
	if _fan_t < -1.6:
		_fan_t = randf_range(5.0, 14.0)
	main.rooms.fan_k = 0.25 if h > _hours[7] and not have(7) and _fan_t < 0.0 else 1.0
	# Пока у соседа темно, наше море ближе и тише.
	main.atmosphere.thick = move_toward(main.atmosphere.thick, 1.0 + (0.45 - 0.07 * mended() if dark() else 0.0), delta * 0.01)
	_tower(delta, night)
	if num("call") > 0 and not ended() and main.space == "" and not main.player.in_well() and not main.bench.visible and main.clock.phase() == "night" and main.clock.phase_progress() < 0.72 and main.events.model.active.is_empty():
		state.story["call"] = 0
		main.events.model.chosen = {}
		main.weather.change_to("clear")
		main.events.model.start(meet, main.weather)


func _tower(delta: float, night: float) -> void:
	if not is_nan(beam_aim):
		return
	var want: float = 0.0
	if ended():
		want = 0.42 * main.weather.share("clear") * maxf(smoothstep(0.6, 1.0, night), 0.45) + 0.16 * main.weather.share("overcast") * night
	tower.clear = move_toward(tower.clear, want, delta * 0.05)
	tower.lit = main.lamp.power * night
	tower.turn = wrapf(tower.turn + delta * TAU / 26.0, -PI, PI)
	tower.reach = 145.0
	tower.glow = 0.35
	tower.tick()


## Для снимков и проверок: как всё выглядит на этом часу.
func preview(h: float) -> void:
	state.played_seconds = h * 3600.0
	for i: int in items.size():
		if h >= _hours[i]:
			state.collection[items[i]["id"]] = {"count": 1, "best_kg": 1.0, "best_condition": 2}
		else:
			state.collection.erase(items[i]["id"])
	state.story["letters"] = (cfg["letters"] as Array).filter(func(x: float) -> bool: return h >= x).size()
	state.story["ended"] = int(h > 22.5)
	state.watches = int(h * 0.95)
	refresh()


func finish() -> void:
	state.story["ended"] = 1
	state.story["gift"] = main.clock.day_index - 2
	refresh()
	main.save()
