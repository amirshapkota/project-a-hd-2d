class_name FollowCamera
extends Camera3D
## Tilted HD-2D camera that smoothly follows a target and keeps its focus point
## inside the room bounds. Every value is read each physics frame, so they can
## all be tuned live from the Remote scene tree while the game runs.

## Billboard sprites join this group to get the tilt stretch.
const SPRITE_GROUP: StringName = &"hd2d_sprites"

## The node to follow, usually the player.
@export var target: Node3D

@export_group("Framing")
## How far the camera looks down: 0 is level, 90 is straight down.
@export_range(10.0, 80.0, 0.5, "degrees") var tilt: float = 35.0
## Vertical field of view. A narrow FOV gives the flatter, diorama look.
@export_range(10.0, 75.0, 0.5, "degrees") var field_of_view: float = 30.0
## Distance from the focus point to the camera.
@export_range(2.0, 40.0, 0.1, "suffix:m") var distance: float = 12.0
## Offset from the target's origin (its feet) to the point the camera looks at.
@export var focus_offset: Vector3 = Vector3(0.0, 1.0, 0.0)

@export_group("Follow")
## How quickly the camera catches up. Higher is snappier; 0 snaps instantly.
@export_range(0.0, 30.0, 0.1) var follow_smoothing: float = 6.0

@export_group("Room Bounds")
@export var clamp_to_bounds: bool = true
## Corners of the area the focus point may move in, as world (X, Z).
@export var bounds_min: Vector2 = Vector2(-5.0, -5.0)
@export var bounds_max: Vector2 = Vector2(5.0, 5.0)

@export_group("Sprites")
## Stretch sprites in SPRITE_GROUP vertically by 1/cos(tilt) so they keep their
## drawn proportions on screen instead of looking squashed by the tilt.
@export var stretch_sprites: bool = true

var _focus: Vector3


func _ready() -> void:
	if target != null:
		_focus = _desired_focus()  # Start on the target instead of swooping in.
	_apply()


func _physics_process(delta: float) -> void:
	if target == null:
		return

	var desired: Vector3 = _desired_focus()
	if follow_smoothing <= 0.0:
		_focus = desired
	else:
		# Frame-rate independent smoothing (unlike a plain lerp by a fixed factor).
		_focus = _focus.lerp(desired, 1.0 - exp(-follow_smoothing * delta))
	_apply()


func _desired_focus() -> Vector3:
	var focus: Vector3 = target.global_position + focus_offset
	if clamp_to_bounds:
		focus.x = clampf(focus.x, bounds_min.x, bounds_max.x)
		focus.z = clampf(focus.z, bounds_min.y, bounds_max.y)
	return focus


## Places the camera on a line rising back from the focus point at the tilt angle.
func _apply() -> void:
	var tilt_rad: float = deg_to_rad(tilt)
	fov = field_of_view
	global_position = _focus + Vector3(0.0, sin(tilt_rad), cos(tilt_rad)) * distance
	global_rotation = Vector3(-tilt_rad, 0.0, 0.0)

	var stretch: float = 1.0 / cos(tilt_rad) if stretch_sprites else 1.0
	for node: Node in get_tree().get_nodes_in_group(SPRITE_GROUP):
		var sprite: Node3D = node as Node3D
		if sprite != null:
			sprite.scale.y = stretch
