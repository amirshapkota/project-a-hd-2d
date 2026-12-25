class_name FollowCamera
extends Camera3D
## Tilted HD-2D camera that smoothly follows a target and keeps its focus point
## inside the room bounds. Every value is read each frame, so they can all be
## tuned live from the Remote scene tree while the game runs.
##
## Works with physics interpolation: the camera updates every rendered frame
## from the target's interpolated position, so it stays smooth at any refresh rate.

## Billboard sprites join this group to get the tilt stretch.
const SPRITE_GROUP: StringName = &"hd2d_sprites"

## The node to follow, usually the player.
@export var target: Node3D

@export_group("Framing")
## How far the camera looks down: 0 is level, 90 is straight down.
@export_range(10.0, 80.0, 0.5, "degrees") var tilt: float = 38.0
## Vertical field of view. A narrow FOV gives the flatter, diorama look.
@export_range(10.0, 75.0, 0.5, "degrees") var field_of_view: float = 30.0
## Distance from the focus point to the camera.
@export_range(2.0, 60.0, 0.1, "suffix:m") var distance: float = 22.0
## Offset from the target's origin (its feet) to the point the camera looks at.
@export var focus_offset: Vector3 = Vector3(0.0, 1.0, 0.0)

@export_group("Follow")
## How quickly the camera catches up. Higher is snappier; 0 snaps instantly.
@export_range(0.0, 30.0, 0.1) var follow_smoothing: float = 6.0

@export_group("Room Bounds")
## The room's CameraBounds box. The camera keeps all four screen corners on it,
## worked out live from the screen's aspect ratio and the framing settings above.
## Leave empty to follow without limits.
@export var bounds: CameraBounds
## Untick to see past the bounds while debugging.
@export var clamp_to_bounds: bool = true
## Shrinks the box slightly so rounding never shows a sliver of the void.
@export_range(0.0, 2.0, 0.01, "suffix:m") var bounds_margin: float = 0.05

@export_group("Screen Shake")
## Largest sideways jolt at full shake. The bounds keep this much margin so a
## shake never reveals the void past the walls.
@export_range(0.0, 2.0, 0.01, "suffix:m") var shake_max_offset: float = 0.5
## How fast a shake dies down (trauma lost per second; 1 trauma = full shake).
@export_range(0.1, 20.0, 0.1) var shake_decay: float = 3.0
@export_range(1.0, 60.0, 0.5) var shake_frequency: float = 30.0

@export_group("Sprites")
## Stretch sprites in SPRITE_GROUP vertically by 1/cos(tilt) so they keep their
## drawn proportions on screen instead of looking squashed by the tilt.
@export var stretch_sprites: bool = true

@export_group("Depth of Field")
## Blur near and far from the focus point for the miniature tilt-shift look.
## This is the most expensive effect here; turn it off first on slow phones.
@export var dof_enabled: bool = true
## Overall blur strength.
@export_range(0.0, 1.0, 0.01) var dof_blur_amount: float = 0.1
## How far in front of and behind the focus point everything stays sharp.
@export_range(0.0, 30.0, 0.1, "suffix:m") var dof_sharp_range: float = 4.0
## How far beyond the sharp range it takes to reach full blur.
@export_range(0.01, 30.0, 0.1, "suffix:m") var dof_transition: float = 6.0

var _focus: Vector3
# The allowed focus area only changes when these inputs do, so it is cached.
var _area: PackedVector2Array
var _area_key: Array = []
var _warned_too_small: bool = false
var _trauma: float = 0.0
var _shake_time: float = 0.0
var _shake_noise: FastNoiseLite = FastNoiseLite.new()


func _ready() -> void:
	GameFeel.shake_requested.connect(add_shake)
	# This script already moves the camera smoothly every frame, so the engine
	# must not interpolate it a second time.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if not attributes is CameraAttributesPractical:
		attributes = CameraAttributesPractical.new()
	if target != null:
		_focus = _clamp_to_bounds(_desired_focus())  # Start on the target, no swoop.
	_apply()


func _process(delta: float) -> void:
	if target == null:
		return

	var desired: Vector3 = _desired_focus()
	if follow_smoothing <= 0.0:
		_focus = desired
	else:
		# Frame-rate independent smoothing (unlike a plain lerp by a fixed factor).
		_focus = _focus.lerp(desired, 1.0 - exp(-follow_smoothing * delta))
	# Clamp after smoothing, so the limit also holds the moment the screen is
	# resized or the player climbs to a different height.
	_focus = _clamp_to_bounds(_focus)
	_apply()
	_update_shake(delta)


## Adds camera shake, 0 to 1. Repeated hits stack up to full shake.
func add_shake(strength: float) -> void:
	_trauma = minf(_trauma + strength, 1.0)


## Shake uses the built-in view offsets, so position and bounds maths are untouched.
func _update_shake(delta: float) -> void:
	_trauma = maxf(_trauma - shake_decay * delta, 0.0)
	_shake_time += delta * shake_frequency
	var amount: float = _trauma * shake_max_offset * Settings.screen_shake
	h_offset = _shake_noise.get_noise_2d(_shake_time, 0.0) * amount
	v_offset = _shake_noise.get_noise_2d(0.0, _shake_time) * amount


func _desired_focus() -> Vector3:
	# The interpolated position is where the target is drawn this frame, between
	# two physics ticks. global_position would only change on each tick.
	return target.get_global_transform_interpolated().origin + focus_offset


func _clamp_to_bounds(focus: Vector3) -> Vector3:
	if not clamp_to_bounds or bounds == null:
		return focus

	var area: PackedVector2Array = _get_allowed_area(focus.y)
	var box: AABB = bounds.get_box()
	var point: Vector2 = Vector2(focus.x, focus.z)
	if area.is_empty():
		# The view is bigger than the room on some axis: centre on the room.
		if not _warned_too_small:
			push_warning("FollowCamera: '%s' is smaller than the view; centring the camera." % bounds.name)
			_warned_too_small = true
		point = Vector2(box.get_center().x, box.get_center().z)
	elif not Geometry2D.is_point_in_polygon(point, area):
		point = _closest_point_on_polygon(point, area)
	return Vector3(point.x, focus.y, point.y)


## The area, as world (X, Z) points, that the focus point can move in while all
## four screen corners still land inside the bounds box. Recomputed only when
## the screen shape, framing, focus height or box changes.
func _get_allowed_area(focus_y: float) -> PackedVector2Array:
	var box: AABB = bounds.get_box().grow(-(bounds_margin + shake_max_offset * Settings.screen_shake))
	var view_size: Vector2 = get_viewport().get_visible_rect().size
	var key: Array = [box, snappedf(focus_y, 0.01), tilt, field_of_view, distance, view_size, keep_aspect]
	if key == _area_key:
		return _area
	_area_key = key
	_area = PackedVector2Array()

	var tilt_rad: float = deg_to_rad(tilt)
	var cam_basis: Basis = Basis.from_euler(Vector3(-tilt_rad, 0.0, 0.0))
	# Camera position for a focus point at x = z = 0; moving the focus shifts it.
	var cam_origin: Vector3 = Vector3(0.0, focus_y, 0.0) + Vector3(0.0, sin(tilt_rad), cos(tilt_rad)) * distance

	# `fov` is vertical with Keep Height (the default) and horizontal with Keep Width.
	var aspect: float = view_size.x / view_size.y
	var half_w: float = tan(deg_to_rad(field_of_view) * 0.5)
	var half_h: float = half_w
	if keep_aspect == KEEP_HEIGHT:
		half_w *= aspect
	else:
		half_h /= aspect

	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var dir: Vector3 = cam_basis * Vector3(corner.x * half_w, corner.y * half_h, -1.0)
		var region: PackedVector2Array = _shifts_keeping_ray_in_box(cam_origin, dir, box)
		if _area.is_empty():
			_area = region
		else:
			var overlap: Array[PackedVector2Array] = Geometry2D.intersect_polygons(_area, region)
			_area = overlap[0] if overlap.size() == 1 else PackedVector2Array()
		if _area.is_empty():
			break
	return _area


## All sideways (X, Z) shifts of the camera that keep the ray `origin + t * dir`
## hitting the box. The ray is inside the box's height range for a stretch of
## its length; the shifts that put that stretch over the box's footprint form
## the footprint rectangle swept along it, which is convex.
func _shifts_keeping_ray_in_box(origin: Vector3, dir: Vector3, box: AABB) -> PackedVector2Array:
	if dir.y >= 0.0:
		return PackedVector2Array()  # Corner looks level or up: never reaches the floor.
	var t_top: float = maxf((origin.y - box.end.y) / -dir.y, 0.0)
	var t_floor: float = (origin.y - box.position.y) / -dir.y
	if t_floor < 0.0:
		return PackedVector2Array()  # Camera is below the floor.

	var a: Vector2 = Vector2(origin.x + dir.x * t_top, origin.z + dir.z * t_top)
	var b: Vector2 = Vector2(origin.x + dir.x * t_floor, origin.z + dir.z * t_floor)
	var lo: Vector2 = Vector2(box.position.x, box.position.z)
	var hi: Vector2 = Vector2(box.end.x, box.end.z)
	var points: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in [a, b]:
		points.append_array([lo - p, Vector2(hi.x, lo.y) - p, hi - p, Vector2(lo.x, hi.y) - p])
	var hull: PackedVector2Array = Geometry2D.convex_hull(points)
	hull.remove_at(hull.size() - 1)  # convex_hull repeats the first point at the end.
	return hull


func _closest_point_on_polygon(point: Vector2, polygon: PackedVector2Array) -> Vector2:
	var best: Vector2 = polygon[0]
	var best_dist: float = INF
	for i: int in polygon.size():
		var on_edge: Vector2 = Geometry2D.get_closest_point_to_segment(point, polygon[i], polygon[(i + 1) % polygon.size()])
		var dist: float = point.distance_squared_to(on_edge)
		if dist < best_dist:
			best_dist = dist
			best = on_edge
	return best


## Places the camera on a line rising back from the focus point at the tilt angle.
func _apply() -> void:
	var tilt_rad: float = deg_to_rad(tilt)
	fov = field_of_view
	global_position = _focus + Vector3(0.0, sin(tilt_rad), cos(tilt_rad)) * distance
	global_rotation = Vector3(-tilt_rad, 0.0, 0.0)
	_apply_dof()

	var stretch: float = 1.0 / cos(tilt_rad) if stretch_sprites else 1.0
	for node: Node in get_tree().get_nodes_in_group(SPRITE_GROUP):
		var sprite: Node3D = node as Node3D
		if sprite != null and not is_equal_approx(sprite.scale.y, stretch):
			sprite.scale.y = stretch
			# Snap to the new scale instead of blending into it over a physics tick.
			sprite.reset_physics_interpolation()


## Centres the sharp band on the focus point, which is always `distance` away.
func _apply_dof() -> void:
	var dof: CameraAttributesPractical = attributes as CameraAttributesPractical
	if dof == null:
		return
	# Off on renderers without DOF (the web build), instead of warning every frame.
	var enabled: bool = dof_enabled and RenderFeatures.supports_dof()
	dof.dof_blur_far_enabled = enabled
	dof.dof_blur_near_enabled = enabled
	if not enabled:
		return
	dof.dof_blur_amount = dof_blur_amount
	dof.dof_blur_far_distance = distance + dof_sharp_range
	dof.dof_blur_far_transition = dof_transition
	dof.dof_blur_near_distance = maxf(distance - dof_sharp_range, 0.01)
	dof.dof_blur_near_transition = dof_transition
