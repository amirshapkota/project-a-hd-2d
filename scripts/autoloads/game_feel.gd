extends Node
## Impact feedback for every landed hit: hit-stop, screen shake, a spark and a
## sound. Hitbox calls hit_landed(), so every attack gets it, with strengths
## taken from its AttackData. Registered as the "GameFeel" autoload (a scene,
## so the defaults below can be set in the Inspector).

## Cameras listen to this and shake by `strength` (0 to 1) times the shake setting.
signal shake_requested(strength: float)

@export var hit_spark: PackedScene
## Used when an attack has no hit_sound of its own.
@export var default_hit_sound: AudioStream
## Game speed during hit-stop. Slightly above 0 so nothing divides by zero.
@export_range(0.0, 1.0, 0.01) var hit_stop_time_scale: float = 0.02

var _hit_stop_until_msec: int = 0
var _hit_stop_request: int = 0  # Only the newest request may end the freeze.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func hit_landed(hit: HitInfo, where: Vector3) -> void:
	var attack: AttackData = hit.attack
	if attack == null:
		return
	hit_stop(attack.hit_stop)
	shake(attack.screen_shake)
	Audio.play_sfx(attack.hit_sound if attack.hit_sound != null else default_hit_sound)
	_spawn_spark(where)


## Freezes the game for `duration` real seconds. Overlapping requests extend it.
func hit_stop(duration: float) -> void:
	if duration <= 0.0 or not Settings.hit_stop:
		return
	var until: int = Time.get_ticks_msec() + int(duration * 1000.0)
	if until <= _hit_stop_until_msec:
		return
	_hit_stop_until_msec = until
	_hit_stop_request += 1
	var request: int = _hit_stop_request
	Engine.time_scale = hit_stop_time_scale
	# A timer that ignores time_scale, or it would run at 2% speed too.
	await get_tree().create_timer(duration, true, false, true).timeout
	if request == _hit_stop_request:
		Engine.time_scale = 1.0


func shake(strength: float) -> void:
	if strength > 0.0:
		shake_requested.emit(strength)


func _spawn_spark(where: Vector3) -> void:
	var scene_root: Node = get_tree().current_scene
	if hit_spark == null or scene_root == null:
		return
	var spark: Node3D = hit_spark.instantiate() as Node3D
	scene_root.add_child(spark)
	spark.global_position = where
