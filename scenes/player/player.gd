class_name Player
extends CharacterBody3D
## The playable character. Which hero it is (Ren or the Warden) comes from a
## CharacterProfile: sprites, movement feel and MoveSet. Input is read relative
## to the active camera, so "move_up" always walks away from it.
##
## All movement happens in _physics_process, so with physics interpolation on
## the engine draws the player smoothly between ticks. To move the player
## instantly (spawns, doors, respawns), use teleport_to() rather than setting
## the position directly, or it will visibly slide to the new spot.

signal character_changed(profile: CharacterProfile)

## Who the player is right now. Can be swapped at any time.
@export var character: CharacterProfile:
	set(value):
		character = value
		_apply_character()

## Flat world direction the player faces. Attacks go this way unless the stick aims them.
var facing: Vector3 = Vector3.BACK  # Towards the camera.

@onready var _sprite: DirectionalSprite = $Sprite
@onready var _knockback: KnockbackComponent = $Knockback
@onready var _combat: CombatController = $Combat
@onready var _health: HealthComponent = $Health


func _ready() -> void:
	_health.died.connect(_combat.cancel)
	_combat.attack_started.connect(_on_attack_started)
	_combat.dodge_started.connect(func(_dodge: DodgeData) -> void: _face_dodge())
	_apply_character()


func _physics_process(delta: float) -> void:
	# get_vector applies each action's deadzone and keeps analog stick strength.
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var direction: Vector3 = _camera_relative(input)
	if _health.is_dead:
		direction = Vector3.ZERO  # No control while the death animation plays.
	elif Input.is_action_just_pressed(&"attack"):
		_combat.press_attack()
	if not _health.is_dead and Input.is_action_just_pressed(&"dodge"):
		_combat.press_dodge()

	var horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if _health.is_dead and not _knockback.is_active():
		horizontal = horizontal.move_toward(Vector3.ZERO, character.friction * delta)
	elif _knockback.is_active():
		_combat.cancel()  # Being hit interrupts attacks and dodges.
		horizontal = _knockback.velocity
	else:
		_combat.tick(delta, direction, facing)
		if _combat.overrides_motion():
			horizontal = _combat.motion
		else:
			if direction != Vector3.ZERO:
				facing = direction.normalized()
				horizontal = horizontal.move_toward(direction * character.move_speed, character.acceleration * delta)
			else:
				horizontal = horizontal.move_toward(Vector3.ZERO, character.friction * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if not is_on_floor():
		velocity += get_gravity() * delta

	move_and_slide()
	_update_sprite()


## Moves the player instantly, without interpolating from the old position.
func teleport_to(new_position: Vector3) -> void:
	global_position = new_position
	velocity = Vector3.ZERO
	reset_physics_interpolation()


func _apply_character() -> void:
	if not is_node_ready() or character == null:
		return
	_combat.move_set = character.move_set
	_sprite.sprite_frames = character.sprite_frames
	_sprite.offset = character.sprite_offset
	_sprite.set_facing(facing)
	_sprite.play_action(&"idle")
	character_changed.emit(character)


## Turns 2D stick/WASD input into a world direction on the ground plane,
## using the camera's facing flattened onto XZ.
func _camera_relative(input: Vector2) -> Vector3:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return Vector3(input.x, 0.0, input.y)

	var cam_basis: Basis = camera.global_basis
	var forward: Vector3 = Vector3(-cam_basis.z.x, 0.0, -cam_basis.z.z)
	if forward.length_squared() < 0.0001:
		# Camera looking straight down: its "up" points away from it on screen.
		forward = Vector3(cam_basis.y.x, 0.0, cam_basis.y.z)
	forward = forward.normalized()
	var right: Vector3 = Vector3(cam_basis.x.x, 0.0, cam_basis.x.z).normalized()
	return right * input.x - forward * input.y


func _on_attack_started(move: AttackMove, _index: int) -> void:
	facing = _combat.direction
	Audio.play_sfx(move.swing_sound)


## A backstep keeps looking forward; rolls face where they go.
func _face_dodge() -> void:
	if _combat.direction.dot(facing) > -0.5:
		facing = _combat.direction


## Picks the animation and facing (one of 8 directions) for the current state.
func _update_sprite() -> void:
	_sprite.set_facing(facing)
	if _health.is_dead:
		if not str(_sprite.animation).begins_with("death_"):
			_sprite.play_action(&"death")
		return
	if _knockback.is_active():
		_sprite.play_action(&"hurt")
		return

	match _combat.state:
		CombatController.State.STARTUP, CombatController.State.ACTIVE, CombatController.State.RECOVERY:
			# Attack frames follow the move's timing: wind-up during startup,
			# the strike while the hitbox is live, follow-through in recovery.
			var action: StringName = _combat.current_move.animation
			var last: int = _sprite.action_frame_count(action) - 1
			var index: int = 0
			if _combat.state == CombatController.State.ACTIVE:
				index = mini(1, last)
			elif _combat.state == CombatController.State.RECOVERY:
				index = last
			_sprite.show_action_frame(action, index)
		CombatController.State.DODGE:
			# Stretch the dodge animation over exactly the dodge's duration.
			var dodge: DodgeData = _combat.move_set.dodge
			var frames: int = maxi(_sprite.action_frame_count(dodge.animation), 1)
			var fps: float = _sprite.sprite_frames.get_animation_speed(_sprite.action_animation(dodge.animation))
			_sprite.play_action(dodge.animation, frames / (dodge.duration * fps))
		_:
			var speed: float = Vector2(velocity.x, velocity.z).length()
			if speed > 0.1:
				# Slow walking (half-tilted stick) animates slower, so feet don't slide.
				_sprite.play_action(&"walk", clampf(speed / character.move_speed, 0.4, 1.2))
			else:
				_sprite.play_action(&"idle")
