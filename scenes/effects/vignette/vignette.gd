@tool
class_name Vignette
extends CanvasLayer
## Full-screen vignette drawn over the 3D view. Tune it from these exports;
## they forward to the shader, also live from the Remote tree while running.

## How dark the corners get: 0 = off, 1 = fully `color`.
@export_range(0.0, 1.0, 0.01) var strength: float = 0.45:
	set(value):
		strength = value
		_set_param(&"strength", value)
## Where darkening starts, from the centre (0) to the corners (1).
@export_range(0.0, 1.0, 0.01) var inner_radius: float = 0.45:
	set(value):
		inner_radius = value
		_set_param(&"inner_radius", value)
@export var color: Color = Color.BLACK:
	set(value):
		color = value
		_set_param(&"color", value)

@onready var _rect: ColorRect = $Rect


func _ready() -> void:
	_set_param(&"strength", strength)
	_set_param(&"inner_radius", inner_radius)
	_set_param(&"color", color)


func _set_param(param: StringName, value: Variant) -> void:
	# Setters also run while the scene loads, before $Rect exists.
	if not is_node_ready():
		return
	(_rect.material as ShaderMaterial).set_shader_parameter(param, value)
