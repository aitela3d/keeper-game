class_name Tap
extends Node
## Звуки кнопок и покупки. Один вид кнопки = один звук, всегда одинаковый: та же запись, громкость и высота.
## Записи собирает tools/audio/taps.py, громкость общая: Настройки, «кнопки и покупки».

const DIR: String = "res://assets/audio/ui_%s.ogg"
## tab: разделы и карточки списков. button: действия. switch: стрелки и значения настроек. back: закрыть, отменить, выйти. cash: покупка.
const DB: Dictionary = {"tab": -11.0, "button": -11.0, "switch": -11.0, "back": -11.0, "cash": -5.0}
## Кнопка покупки сама молчит: вместо касания звучит касса, когда покупка состоялась.
const SILENT: String = ""

static var _me: Tap

var _players: Dictionary = {}
var _at: int = 0


func _ready() -> void:
	_me = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id: String in DB:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.stream = load(DIR % id)
		p.volume_db = DB[id]
		p.max_polyphony = 4
		p.bus = &"Interface"
		add_child(p)
		_players[id] = p


## Каждая кнопка игры сама просит звук в миг нажатия, а не когда её отпустили. icon подсказывает вид кнопки.
static func on(b: BaseButton, icon: String) -> void:
	sort(b, kind(icon))
	b.button_down.connect(func() -> void: play(b.get_meta("tap")))


## Вид кнопки по её значку.
static func kind(icon: String) -> String:
	if icon in ["leave", "undo"]:
		return "back"
	return "switch" if icon in ["prev", "next"] else "button"


## Назначить кнопке другой вид звука.
static func sort(b: BaseButton, id: String) -> void:
	b.set_meta("tap", id)


static func play(id: String) -> void:
	if id == SILENT or not is_instance_valid(_me) or not _me.is_inside_tree():
		return
	var now: int = Time.get_ticks_msec()
	# Две кнопки за один миг звучат как одна. Касса звучит всегда.
	if id != "cash" and now - _me._at < 45:
		return
	_me._at = now
	(_me._players[id] as AudioStreamPlayer).play()
