class_name FarLights
extends Node3D
## Дальние огни: точки на горизонте. Что они делают, решает тот, кто их ведёт.

const DIST: float = 340.0
var list: Array[Dictionary] = []


func add(size: float, color: Color) -> Dictionary:
	var l: Dictionary = {"az": 0.0, "height": 6.0, "power": 0.0, "size": size}
	for kind: String in ["dot", "trail"]:
		var m: MeshInstance3D = MeshInstance3D.new()
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = load("res://shaders/far_light.gdshader")
		mat.set_shader_parameter("noise", load("res://assets/textures/gen/noise.png"))
		mat.set_shader_parameter("color", Vector3(color.r, color.g, color.b))
		mat.set_shader_parameter("trail", kind == "trail")
		if kind == "dot":
			var q: QuadMesh = QuadMesh.new()
			q.size = Vector2.ONE * 70.0
			m.mesh = q
		else:
			var p: PlaneMesh = PlaneMesh.new()
			p.size = Vector2(8.0, 235.0)
			m.mesh = p
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		l[kind] = m
	list.append(l)
	return l


## clear: насколько ночь прозрачна 0..1, density: сгущение тумана.
func show_all(clear: float, haze: float) -> void:
	for l: Dictionary in list:
		var p: float = float(l["power"]) * clear
		var dot: MeshInstance3D = l["dot"]
		var trail: MeshInstance3D = l["trail"]
		dot.visible = p > 0.004
		trail.visible = p > 0.02 and float(l["height"]) < 60.0
		if not dot.visible:
			continue
		var a: float = l["az"]
		var to: Vector3 = Vector3(sin(a), 0.0, -cos(a))
		dot.position = to * DIST + Vector3.UP * float(l["height"])
		dot.scale = Vector3.ONE * float(l["size"])
		trail.position = to * (DIST - 117.5) + Vector3.UP * 0.75
		trail.rotation.y = -a
		trail.scale = Vector3(lerpf(0.6, 1.0, l["size"]), 1.0, 1.0)
		for m: MeshInstance3D in [dot, trail]:
			(m.material_override as ShaderMaterial).set_shader_parameter("power", p * (1.0 if m == dot else 0.7))
			(m.material_override as ShaderMaterial).set_shader_parameter("haze", haze)
