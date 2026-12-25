class_name Colliders
extends RefCounted
## Невидимые опоры и стены. Углы как в модели: 0 вдоль +X, рост против часовой стрелки при взгляде сверху.

var body: StaticBody3D
var _tris: PackedVector3Array = PackedVector3Array()


func _init(parent: Node3D, body_name: String) -> void:
	body = StaticBody3D.new()
	body.name = body_name
	parent.add_child(body)


static func at(r: float, deg: float, y: float) -> Vector3:
	var a: float = deg_to_rad(deg)
	return Vector3(r * cos(a), y, -r * sin(a))


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tris.append_array([a, b, c, a, c, d])


## Стена по дуге. holes: [угол центра, половина ширины в метрах, низ, верх].
func arc_wall(c: Vector3, r: float, y0: float, y1: float, holes: Array = [], step: float = 5.0) -> void:
	var n: int = roundi(360.0 / step)
	for i: int in n:
		var a0: float = i * step
		var a1: float = a0 + step
		var mid: float = a0 + step * 0.5
		var spans: Array = [[y0, y1]]
		for h: Array in holes:
			var d: float = absf(wrapf(mid - float(h[0]), -180.0, 180.0))
			if deg_to_rad(d) * r < float(h[1]):
				var next: Array = []
				for s: Array in spans:
					if h[2] > s[0]:
						next.append([s[0], minf(h[2], s[1])])
					if h[3] < s[1]:
						next.append([maxf(h[3], s[0]), s[1]])
				spans = next
		for s: Array in spans:
			if s[1] - s[0] > 0.05:
				quad(c + at(r, a0, s[0]), c + at(r, a1, s[0]), c + at(r, a1, s[1]), c + at(r, a0, s[1]))


func sector(r0: float, r1: float, a0: float, a1: float, y: float, step: float = 7.5) -> void:
	var n: int = ceili((a1 - a0) / step)
	for i: int in n:
		var b0: float = lerpf(a0, a1, float(i) / n)
		var b1: float = lerpf(a0, a1, float(i + 1) / n)
		quad(at(r0, b0, y), at(r1, b0, y), at(r1, b1, y), at(r0, b1, y))


## Винтовой подъём. points: x поворот в градусах, y высота, между точками ровный уклон.
func spiral(r0: float, r1: float, a0: float, points: PackedVector2Array) -> void:
	for k: int in points.size() - 1:
		var from: Vector2 = points[k]
		var to: Vector2 = points[k + 1]
		var n: int = ceili((to.x - from.x) / 5.0)
		for i: int in n:
			var p: Vector2 = from.lerp(to, float(i) / n)
			var q: Vector2 = from.lerp(to, float(i + 1) / n)
			quad(at(r0, a0 + p.x, p.y), at(r1, a0 + p.x, p.y), at(r1, a0 + q.x, q.y), at(r0, a0 + q.x, q.y))


func wall(a: Vector3, b: Vector3, h: float) -> void:
	quad(a, b, b + Vector3.UP * h, a + Vector3.UP * h)


func box(c: Vector3, size: Vector3) -> void:
	var s: BoxShape3D = BoxShape3D.new()
	s.size = size
	_shape(s, c)


func cylinder(c: Vector3, r: float, h: float) -> void:
	var s: CylinderShape3D = CylinderShape3D.new()
	s.radius = r
	s.height = h
	_shape(s, c)


func _shape(s: Shape3D, c: Vector3) -> void:
	var cs: CollisionShape3D = CollisionShape3D.new()
	cs.shape = s
	cs.position = c
	body.add_child(cs)


func done() -> StaticBody3D:
	if not _tris.is_empty():
		var s: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
		s.backface_collision = true
		s.set_faces(_tris)
		_shape(s, Vector3.ZERO)
	return body
