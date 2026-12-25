extends Node3D
## Карта на стене мастерской: листы писем на булавках и чернила, которые проступают сами.

const SIZE: Vector2 = Vector2(1.24, 0.868)
const COLS: int = 4
const ROWS: int = 3
const CELL: Vector2 = Vector2(512, 480)
const FULL: Vector2 = Vector2(1920, 1344)
## В каком порядке приходят листы: сначала края и наш маяк, второй кружок восьмым.
const ORDER: Array[int] = [8, 3, 5, 11, 0, 9, 2, 6, 4, 7, 10, 1]
var _sheets: Array[Node3D] = []
var _ink: ShaderMaterial
var _shown: int = -1


func _ready() -> void:
	position = Vector3(1.62, 1.62, 2.615)
	rotation.y = PI
	var b: Node3D = (load("res://assets/models/board.glb") as PackedScene).instantiate()
	var pin: MeshInstance3D = b.find_child("pin", true, false)
	pin.get_parent().remove_child(pin)
	Rooms._own(b)
	add_child(b)
	Materials.dress(b, true)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = load("res://docs/secret/models/map.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.roughness = 0.95
	mat.metallic_specular = 0.2
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var red: Material = Materials.get_mat("buttonred", true)
	var cell: Vector2 = FULL / Vector2(COLS, ROWS)
	for k: int in COLS * ROWS:
		var i: int = k % COLS
		var j: int = k / COLS
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var s: Vector2 = CELL / FULL * SIZE
		# Лист чуть отстаёт от доски по краям.
		for y: int in 5:
			for x: int in 5:
				var u: Vector2 = Vector2(x, y) / 4.0
				var bend: float = 0.007 * pow(absf(u.x - 0.5) * 2.0, 3.0) + 0.011 * pow(u.y, 3.0) * (0.6 + 0.4 * sin(k * 2.3 + u.x * 3.0))
				st.set_uv((Vector2(i, j) + u) / Vector2(COLS, ROWS))
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(Vector3((u.x - 0.5) * s.x, (0.5 - u.y) * s.y, bend))
		for y: int in 4:
			for x: int in 4:
				for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					st.add_index((y + q.y) * 5 + x + q.x)
		st.generate_normals()
		var m: MeshInstance3D = MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = mat
		m.layers = 4
		var hold: Node3D = Node3D.new()
		var at: Vector2 = (Vector2(i + 0.5, j + 0.5) * cell / FULL - Vector2(0.5, 0.5)) * SIZE
		hold.position = Vector3(at.x, -at.y, 0.008 + 0.0009 * ((k * 5) % 12))
		hold.rotation.z = deg_to_rad(sin(k * 4.7) * 0.7)
		hold.add_child(m)
		var p: MeshInstance3D = pin.duplicate()
		p.layers = 4
		p.material_override = red
		p.position = Vector3(sin(k * 3.1) * 0.03, s.y * 0.5 - 0.035, 0.0)
		p.rotation = Vector3(0.25 * sin(k * 1.9), 0.25 * cos(k * 2.7), 0)
		hold.add_child(p)
		hold.visible = false
		add_child(hold)
		_sheets.append(hold)
	pin.free()
	var over: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = SIZE
	over.mesh = quad
	over.layers = 4
	over.position.z = 0.030
	_ink = ShaderMaterial.new()
	_ink.shader = load("res://docs/secret/src/ink.gdshader")
	_ink.set_shader_parameter("ink", load("res://docs/secret/models/map_ink.png"))
	over.material_override = _ink
	add_child(over)


## sheets: сколько листов, marks: насколько проступили второй кружок, пунктир и сплошная линия.
func refresh(sheets: int, marks: Vector3) -> void:
	_ink.set_shader_parameter("marks", marks)
	if sheets == _shown:
		return
	_shown = sheets
	for n: int in ORDER.size():
		_sheets[ORDER[n]].visible = n < sheets
