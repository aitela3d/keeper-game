class_name Crisp
extends CanvasLayer
## Чёткость после MetalFX: один дешёвый проход под всеми надписями. Выключенная не стоит ничего.

var _mat: ShaderMaterial


func _ready() -> void:
	layer = -5
	visible = false
	add_to_group("crisp")
	var r: ColorRect = ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/crisp.gdshader")
	r.material = _mat
	add_child(r)


## amount 0..1, stretch: во сколько раз увеличена картинка.
func look(amount: float, stretch: float) -> void:
	visible = amount > 0.0
	_mat.set_shader_parameter("amount", amount)
	_mat.set_shader_parameter("reach", clampf(stretch * 0.75, 1.0, 2.0))
