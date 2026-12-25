class_name DirectionalSprite
extends AnimatedSprite3D
## An AnimatedSprite3D with 8 facing directions. Animations are named
## "<action>_<view>" for the five drawn views s, se, e, ne and n (for example
## "walk_se"). The three left-facing directions reuse se, e and ne, mirrored.
## The view is picked from a world direction as seen through the active camera.

## View and mirroring for each 45° sector, counter-clockwise from screen-right.
const SECTOR_VIEWS: Array[String] = ["e", "ne", "n", "ne", "e", "se", "s", "se"]
const SECTOR_MIRRORED: Array[bool] = [false, false, false, true, true, true, false, false]

## The drawn view currently in use (s, se, e, ne or n).
var view: String = "s"


## Turns to face a flat world direction. Zero keeps the current facing.
func set_facing(direction: Vector3) -> void:
	if direction.length_squared() < 0.0001:
		return
	var screen_right: Vector3 = Vector3.RIGHT
	var screen_up: Vector3 = Vector3.FORWARD
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		screen_right = Vector3(camera.global_basis.x.x, 0.0, camera.global_basis.x.z).normalized()
		screen_up = Vector3(-camera.global_basis.z.x, 0.0, -camera.global_basis.z.z).normalized()
	var angle: float = atan2(direction.dot(screen_up), direction.dot(screen_right))
	var sector: int = posmod(roundi(angle / (PI / 4.0)), 8)
	view = SECTOR_VIEWS[sector]
	flip_h = SECTOR_MIRRORED[sector]


## Plays an action in the current view. Turning mid-animation keeps the frame,
## so a walk cycle doesn't restart every time the stick moves.
func play_action(action: StringName, speed: float = 1.0) -> void:
	var anim_name: StringName = action_animation(action)
	if anim_name == &"":
		return
	if animation == anim_name:
		speed_scale = speed
		if not is_playing():
			play(anim_name)
		return
	var same_action: bool = str(animation).begins_with(str(action) + "_")
	var keep_frame: int = frame
	var keep_progress: float = frame_progress
	play(anim_name)
	speed_scale = speed
	if same_action and keep_frame < sprite_frames.get_frame_count(anim_name):
		set_frame_and_progress(keep_frame, keep_progress)


## Shows one frame of an action and holds it (used to sync attacks to their timing).
func show_action_frame(action: StringName, frame_index: int) -> void:
	var anim_name: StringName = action_animation(action)
	if anim_name == &"":
		return
	if animation != anim_name:
		animation = anim_name
	pause()
	frame = clampi(frame_index, 0, sprite_frames.get_frame_count(anim_name) - 1)


## Number of frames an action has (in the current view).
func action_frame_count(action: StringName) -> int:
	var anim_name: StringName = action_animation(action)
	return sprite_frames.get_frame_count(anim_name) if anim_name != &"" else 0


## "<action>_<view>", or "" if the sprite has no such animation.
func action_animation(action: StringName) -> StringName:
	if sprite_frames == null:
		return &""
	var anim_name: StringName = StringName("%s_%s" % [action, view])
	return anim_name if sprite_frames.has_animation(anim_name) else &""
