extends Node3D
## Снимает таблицу тонмаппера: 24x24x24 цветов сцены -> цвета экрана.

func _ready() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var cam: Camera3D = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.0
	cam.position.z = 1.0
	add_child(cam)
	var sh: Shader = Shader.new()
	sh.code = "shader_type spatial; render_mode unshaded, fog_disabled; void fragment(){ vec2 p=floor(UV*vec2(144.0,96.0)); float i=p.y*144.0+p.x; vec3 c=vec3(mod(i,24.0),mod(floor(i/24.0),24.0),floor(i/576.0))/23.0; ALBEDO=exp2(c*12.0-9.0); }"
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	var q: MeshInstance3D = MeshInstance3D.new()
	var m: QuadMesh = QuadMesh.new()
	m.size = Vector2(1.5, 1.0)
	q.mesh = m
	q.material_override = mat
	add_child(q)
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = 1.0
	for i: int in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://docs/shots/tmp/calib.png")
	print("драйвер: ", RenderingServer.get_current_rendering_driver_name(), " ", RenderingServer.get_video_adapter_name())
	get_tree().quit()
