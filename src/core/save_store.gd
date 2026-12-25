class_name SaveStore
extends RefCounted
## Сохранение через временный файл с тремя последними копиями и контрольной суммой.

const APP: String = "Smotritel"

var _path: String
var _copies: int
## Идущая фоновая запись и то, что записать после неё.
var _task: int = -1
var _next: String = ""


## Настоящее сохранение видит только собранное приложение. Запуски из папки проекта и проверки
## с нажатием клавиш пишут в отдельную папку и не трогают игру пользователя.
## Приложение узнаётся по имени исполняемого файла: движок внутри тот же, что и у проверок.
static func place(file: String) -> String:
	if OS.get_executable_path().get_file() == APP and not OS.has_environment("SMOTRITEL_PROBE"):
		return "user://" + file
	DirAccess.make_dir_recursive_absolute("user://probe")
	return "user://probe/" + file


func _init(path: String, copies: int) -> void:
	_path = path
	_copies = copies


func copy_path(n: int) -> String:
	return _path if n == 0 else "%s.%d" % [_path, n]


## Записать сразу и дождаться: при выходе.
func write(data: Dictionary) -> bool:
	_next = ""
	finish()
	return _put(JSON.stringify(data))


## Записать в фоне: игра не ждёт диск и не дёргается. Если прежняя запись ещё идёт, эта начнётся сразу за ней.
func write_later(data: Dictionary) -> void:
	_next = JSON.stringify(data)
	tick()


## Раз в кадр: закончилась ли запись и не ждёт ли следующая.
func tick() -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if _next != "":
		_task = WorkerThreadPool.add_task(_put.bind(_next))
		_next = ""


## Дописать всё, что ждёт.
func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if _next != "":
		var body: String = _next
		_next = ""
		_put(body)


## Начать с нуля. Прежние записи и файлы extra рядом с ними не стираются, а переезжают в папку backup,
## поэтому старая копия не вернётся сама, а вручную её вернуть можно. Отвечает, куда переехало.
func retire(extra: PackedStringArray = []) -> String:
	finish()
	var dir: String = _path.get_base_dir()
	var stamp: String = Time.get_datetime_string_from_system(false, true).replace(":", "-")
	var to: String = dir.path_join("backup").path_join(stamp)
	var n: int = 1
	while DirAccess.dir_exists_absolute(to):
		n += 1
		to = dir.path_join("backup").path_join("%s (%d)" % [stamp, n])
	if DirAccess.make_dir_recursive_absolute(to) != OK:
		return ""
	var files: PackedStringArray = extra.duplicate()
	for i: int in _copies:
		files.append(copy_path(i).get_file())
	for f: String in files:
		if FileAccess.file_exists(dir.path_join(f)) and DirAccess.rename_absolute(dir.path_join(f), to.path_join(f)) != OK:
			return ""
	return to


func _put(body: String) -> bool:
	var tmp: String = _path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Не удалось открыть файл сохранения: %s" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(body.sha256_text() + "\n" + body)
	f.flush()
	var err: Error = f.get_error()
	f.close()
	if err != OK or _read_one(tmp).is_empty():
		push_error("Сохранение записалось с ошибкой, прежнее не тронуто")
		return false
	# Повреждённый основной файл не должен вытеснить хорошую копию.
	if not _read_one(_path).is_empty():
		for n: int in range(_copies - 1, 0, -1):
			if FileAccess.file_exists(copy_path(n - 1)):
				DirAccess.rename_absolute(copy_path(n - 1), copy_path(n))
	return DirAccess.rename_absolute(tmp, _path) == OK


## Самое свежее целое сохранение или пустой словарь.
func read() -> Dictionary:
	for n: int in _copies:
		var d: Dictionary = _read_one(copy_path(n))
		if not d.is_empty():
			return d
	return {}


func _read_one(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	var cut: int = text.find("\n")
	if cut < 0:
		return {}
	var body: String = text.substr(cut + 1)
	if body.sha256_text() != text.substr(0, cut):
		return {}
	var parsed: Variant = JSON.parse_string(body)
	return parsed if parsed is Dictionary else {}
