class_name SunShadow
extends RefCounted
## Тени солнца и луны. Тяжёлые модели бросают их через простые копии, мелочь не бросает вовсе.

## Слой тех, кто отбрасывает тень на улице.
const LAYER: int = 1024
## Мелочь, стекло и гирлянды: их тени всё равно не видно.
const SKIP: PackedStringArray = ["barnacles", "lens", "glass", "lights", "lamps", "net_pile", "tower_frames", "well", "stairs", "drum_in", "lantern_in", "bulb", "portals", "needle", "slack", "bait", "chains", "floes"]

static var _copies: Dictionary = {}


static func copies() -> Dictionary:
	if _copies.is_empty():
		var src: Node = (load("res://assets/models/shadows.glb") as PackedScene).instantiate()
		for n: Node in src.find_children("*", "MeshInstance3D", true, false):
			_copies[str(n.name)] = (n as MeshInstance3D).mesh
		src.free()
	return _copies


## Отмечает всех, кто бросает тень, и подставляет копии. Возвращает подставленные узлы.
static func mark(root: Node, model: String = "") -> Array[MeshInstance3D]:
	var made: Array[MeshInstance3D] = []
	for n: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var g: GeometryInstance3D = n
		if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or g.layers & 11 == 0 or g is GPUParticles3D:
			continue
		var id: String = str(g.name)
		var copy: Mesh = copies().get(model + "__" + id) if g is MeshInstance3D else null
		if copy != null:
			var s: MeshInstance3D = MeshInstance3D.new()
			s.name = id + "_shadow"
			s.mesh = copy
			s.layers = LAYER
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			g.add_child(s)
			made.append(s)
		elif not _small(id):
			g.layers |= LAYER
	return made


static func _small(id: String) -> bool:
	for w: String in SKIP:
		if id.contains(w):
			return true
	return false
