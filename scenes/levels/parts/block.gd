@tool
class_name Block
extends StaticBody3D
## A solid box with matching collision. Size and material are set per instance,
## so this one scene covers floors, walls, crates and pillars.

@export var size: Vector3 = Vector3.ONE:
	set(value):
		size = value.max(Vector3(0.01, 0.01, 0.01))
		_rebuild()

## Share one material between many blocks (e.g. all walls) to keep draw calls low.
@export var material: Material:
	set(value):
		material = value
		_rebuild()

var _mesh_instance: MeshInstance3D
var _collision: CollisionShape3D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	# Setters also run while the scene is still loading; wait until _ready.
	if not is_inside_tree():
		return

	if _mesh_instance == null:
		# Internal children have no owner, so they are rebuilt from `size`
		# every time instead of being saved into the level's .tscn file.
		_mesh_instance = MeshInstance3D.new()
		add_child(_mesh_instance, false, Node.INTERNAL_MODE_FRONT)
		_collision = CollisionShape3D.new()
		add_child(_collision, false, Node.INTERNAL_MODE_FRONT)

	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = size
	_mesh_instance.mesh = box_mesh
	_mesh_instance.material_override = material

	var box_shape: BoxShape3D = BoxShape3D.new()
	box_shape.size = size
	_collision.shape = box_shape
