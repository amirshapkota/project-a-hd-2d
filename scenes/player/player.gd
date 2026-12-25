class_name Player
extends CharacterBody3D
## Top-down player movement. Input is read relative to the active camera, so
## "move_up" always walks away from it, whatever angle the camera is at.
##
## All movement happens in _physics_process, so with physics interpolation on
## the engine draws the player smoothly between ticks. To move the player
## instantly (spawns, doors, respawns), use teleport_to() rather than setting
## the position directly, or it will visibly slide to the new spot.

## Top speed in metres per second.
@export var speed: float = 4.0
## How quickly the player reaches top speed, in m/s².
@export var acceleration: float = 30.0
## How quickly the player stops when there is no input, in m/s².
@export var friction: float = 25.0

# TEMPORARY test attack for the health system. Step 2 replaces it with the
# sword combo; these exports go away then.
@export_group("Test Attack (temporary)")
@export_range(0.01, 1.0, 0.01, "suffix:s") var test_attack_active_time: float = 0.12
@export_range(0.05, 2.0, 0.01, "suffix:s") var test_attack_cooldown: float = 0.35

## Flat world direction the player last moved in. Attacks go this way.
var facing: Vector3 = Vector3.RIGHT
var _test_attack_left: float = 0.0
var _test_cooldown_left: float = 0.0

@onready var _sprite: AnimatedSprite3D = $Sprite
@onready var _knockback: KnockbackComponent = $Knockback
@onready var _attack_pivot: Node3D = $AttackPivot
@onready var _attack_hitbox: Hitbox = $AttackPivot/AttackHitbox


func _physics_process(delta: float) -> void:
	# get_vector applies each action's deadzone and keeps analog stick strength.
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var direction: Vector3 = _camera_relative(input)
	if direction != Vector3.ZERO:
		facing = direction.normalized()

	var horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if _knockback.is_active():
		horizontal = _knockback.velocity  # Staggered: the hit decides where we go.
	elif direction != Vector3.ZERO:
		horizontal = horizontal.move_toward(direction * speed, acceleration * delta)
	else:
		horizontal = horizontal.move_toward(Vector3.ZERO, friction * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if not is_on_floor():
		velocity += get_gravity() * delta

	move_and_slide()
	_update_test_attack(delta)
	_update_sprite(input)


## Moves the player instantly, without interpolating from the old position.
func teleport_to(new_position: Vector3) -> void:
	global_position = new_position
	velocity = Vector3.ZERO
	reset_physics_interpolation()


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


## TEMPORARY: one quick swing in the facing direction on "attack".
func _update_test_attack(delta: float) -> void:
	# Point the hitbox's -Z (its front) along `facing`.
	_attack_pivot.rotation.y = atan2(-facing.x, -facing.z)
	_test_cooldown_left = maxf(_test_cooldown_left - delta, 0.0)
	if _test_attack_left > 0.0:
		_test_attack_left -= delta
		if _test_attack_left <= 0.0:
			_attack_hitbox.active = false
	elif _test_cooldown_left <= 0.0 and Input.is_action_just_pressed(&"attack"):
		_attack_hitbox.active = true
		_test_attack_left = test_attack_active_time
		_test_cooldown_left = test_attack_cooldown


func _update_sprite(input: Vector2) -> void:
	# Flip on screen-space input so "left" always faces left on screen.
	# With no horizontal input, keep the last facing.
	if input.x < -0.1:
		_sprite.flip_h = true
	elif input.x > 0.1:
		_sprite.flip_h = false

	var moving: bool = Vector2(velocity.x, velocity.z).length() > 0.1
	_sprite.play(&"walk" if moving else &"idle")
