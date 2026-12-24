@tool
class_name CameraBounds
extends Area3D
## Marks the part of a room the camera is allowed to show. Put this node at the
## centre of the room's floor and set `size` to the outer edges of the walls and
## the height of the tallest walls. FollowCamera then keeps every screen corner
## inside this box, on any screen shape.
##
## This is an Area3D only so the box is drawn in the editor; all of its physics
## is turned off. Keep the node unrotated.

## Width (X), height (Y) and depth (Z) of the box. It rises from this node's position.
@export var size: Vector3 = Vector3(20.0, 6.0, 20.0):
	set(value):
		size = value.max(Vector3(0.1, 0.1, 0.1))
		_update_box()

@onready var _box: CollisionShape3D = $Box


func _ready() -> void:
	_update_box()


## The box in world space.
func get_box() -> AABB:
	var world_size: Vector3 = size * global_basis.get_scale().abs()
	return AABB(global_position - Vector3(world_size.x, 0.0, world_size.z) * 0.5, world_size)


func _update_box() -> void:
	if not is_node_ready():
		return
	(_box.shape as BoxShape3D).size = size
	_box.position = Vector3(0.0, size.y * 0.5, 0.0)


func _get_configuration_warnings() -> PackedStringArray:
	if not global_basis.orthonormalized().is_equal_approx(Basis.IDENTITY):
		return PackedStringArray(["Rotation is ignored; keep CameraBounds unrotated."])
	return PackedStringArray()
