@tool
class_name ModelProp
extends StaticBody3D
## A piece of 3D scenery (tree, bush, rock...) with an optional round collider.
## Set the mesh and collider size in the Inspector; the editor previews them live.

@export var mesh: Mesh:
	set(value):
		mesh = value
		_update()
## Collider radius. 0 = no collision.
@export_range(0.0, 5.0, 0.05, "suffix:m") var collision_radius: float = 0.4:
	set(value):
		collision_radius = value
		_update()
@export_range(0.1, 10.0, 0.1, "suffix:m") var collision_height: float = 1.5:
	set(value):
		collision_height = value
		_update()
## Real shadow from the sun. Turn off for small clutter to save draw calls.
@export var casts_shadow: bool = true:
	set(value):
		casts_shadow = value
		_update()

@onready var _mesh_instance: MeshInstance3D = $Mesh
@onready var _shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	# The shape is "local to scene", so every prop already has its own copy to resize.
	_update()


func _update() -> void:
	if not is_node_ready():
		return
	_mesh_instance.mesh = mesh
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cylinder: CylinderShape3D = _shape.shape as CylinderShape3D
	cylinder.radius = maxf(collision_radius, 0.05)
	cylinder.height = collision_height
	_shape.position = Vector3(0, collision_height * 0.5, 0)
	_shape.disabled = collision_radius <= 0.0
	# Off the world layer too, so navigation baking doesn't treat it as an obstacle.
	collision_layer = 1 if collision_radius > 0.0 else 0
