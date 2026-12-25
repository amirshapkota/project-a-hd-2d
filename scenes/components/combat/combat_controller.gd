class_name CombatController
extends Node
## Runs a MoveSet: the attack combo and the dodge. The owning body passes in
## button presses and its movement direction, calls tick() every physics frame,
## then moves with `motion` while `overrides_motion()` is true.
##
## Presses are buffered for a moment, so pressing attack during a swing queues
## the next combo hit instead of being lost.

signal attack_started(move: AttackMove, combo_index: int)
signal dodge_started(dodge: DodgeData)
## Back to normal movement after an attack or dodge (or a cancel).
signal action_finished

enum State { IDLE, STARTUP, ACTIVE, RECOVERY, DODGE }

@export var move_set: MoveSet:
	set(value):
		move_set = value
		cancel()
## Turned on during each attack's active frames, resized to the move's reach.
@export var hitbox: Hitbox
## Rotated to face the attack direction; the hitbox sits in front of it (-Z).
@export var pivot: Node3D
## Receives the dodge's invincibility.
@export var health: HealthComponent
## How long a button press is remembered while busy.
@export_range(0.0, 1.0, 0.01, "suffix:s") var input_buffer: float = 0.25
## Snaps attack and dodge directions to this many directions, so the hitbox
## lines up with the drawn attack pose (8 for 8-direction sprites). 0 = free aim.
@export_range(0, 16, 1) var snap_directions: int = 8

var state: State = State.IDLE
## The combo hit in progress (or the last one), or null.
var current_move: AttackMove
## Flat world direction of the current attack or dodge.
var direction: Vector3 = Vector3.FORWARD
## Velocity to use while overrides_motion() is true.
var motion: Vector3 = Vector3.ZERO

var _combo_index: int = -1
var _state_time: float = 0.0
var _action_time: float = 0.0  # Since the attack or dodge began.
var _attack_buffer: float = 0.0
var _dodge_buffer: float = 0.0
var _chain_left: float = 0.0  # Combo continues if attack is pressed before this runs out.
var _dodge_cooldown: float = 0.0
var _hitbox_shape: CollisionShape3D
var _runtime_attack: AttackData = AttackData.new()


func _ready() -> void:
	if hitbox != null:
		hitbox.active = false
		_hitbox_shape = hitbox.get_node(^"CollisionShape3D") as CollisionShape3D
		# Our own copy, since every move resizes it.
		_hitbox_shape.shape = _hitbox_shape.shape.duplicate()


func press_attack() -> void:
	_attack_buffer = input_buffer


func press_dodge() -> void:
	_dodge_buffer = input_buffer


## True during attacks and dodges.
func is_busy() -> bool:
	return state != State.IDLE


func overrides_motion() -> bool:
	return state != State.IDLE


## Stops whatever is happening, e.g. when the body is hit or dies.
func cancel() -> void:
	var was_busy: bool = is_busy()
	state = State.IDLE
	_combo_index = -1
	_chain_left = 0.0
	_attack_buffer = 0.0
	_dodge_buffer = 0.0
	motion = Vector3.ZERO
	if hitbox != null:
		hitbox.active = false
	if was_busy:
		action_finished.emit()


## Advances the state machine. `move_dir` is the player's input direction
## (zero when idle), `facing` the way the body currently faces.
func tick(delta: float, move_dir: Vector3, facing: Vector3) -> void:
	if move_set == null:
		return
	_attack_buffer = maxf(_attack_buffer - delta, 0.0)
	_dodge_buffer = maxf(_dodge_buffer - delta, 0.0)
	_dodge_cooldown = maxf(_dodge_cooldown - delta, 0.0)
	_state_time += delta
	_action_time += delta

	match state:
		State.IDLE:
			_chain_left = maxf(_chain_left - delta, 0.0)
			if _can_dodge():
				_start_dodge(move_dir, facing)
			elif _attack_buffer > 0.0:
				_start_attack(_next_combo_index(), move_dir, facing)
		State.STARTUP:
			if _state_time >= current_move.startup:
				_enter(State.ACTIVE)
		State.ACTIVE:
			if _state_time >= current_move.active:
				_enter(State.RECOVERY)
		State.RECOVERY:
			var has_next: bool = _combo_index + 1 < move_set.combo.size()
			if move_set.dodge.cancels_attack_recovery and _can_dodge():
				_start_dodge(move_dir, facing)
			elif has_next and _attack_buffer > 0.0 and _state_time >= current_move.chain_from:
				_start_attack(_combo_index + 1, move_dir, facing)
			elif _state_time >= current_move.recovery:
				_chain_left = current_move.combo_window if has_next else 0.0
				if not has_next:
					_combo_index = -1
				_finish()
		State.DODGE:
			if _state_time >= move_set.dodge.duration:
				_dodge_cooldown = move_set.dodge.cooldown
				_finish()

	_update_motion()


func _can_dodge() -> bool:
	return _dodge_buffer > 0.0 and _dodge_cooldown <= 0.0 and move_set.dodge != null


func _next_combo_index() -> int:
	if _chain_left > 0.0 and _combo_index + 1 < move_set.combo.size():
		return _combo_index + 1
	return 0


func _start_attack(index: int, move_dir: Vector3, facing: Vector3) -> void:
	_attack_buffer = 0.0
	_chain_left = 0.0
	_combo_index = index
	current_move = move_set.combo[index]
	# Re-aim each hit with the stick; otherwise keep facing.
	direction = _snap((move_dir if move_dir != Vector3.ZERO else facing).normalized())
	_action_time = 0.0
	if pivot != null:
		pivot.rotation.y = atan2(-direction.x, -direction.z)
	_enter(State.STARTUP)
	attack_started.emit(current_move, index)


func _start_dodge(move_dir: Vector3, facing: Vector3) -> void:
	var dodge: DodgeData = move_set.dodge
	_dodge_buffer = 0.0
	_combo_index = -1
	_chain_left = 0.0
	if move_dir != Vector3.ZERO:
		direction = move_dir.normalized()
	elif dodge.idle_direction == DodgeData.IdleDirection.BACKWARD:
		direction = -facing.normalized()
	else:
		direction = facing.normalized()
	direction = _snap(direction)
	_action_time = 0.0
	if health != null and dodge.invincibility > 0.0:
		health.start_invincibility(dodge.invincibility, false)
	_enter(State.DODGE)
	dodge_started.emit(dodge)


## Rounds a flat direction to the nearest of `snap_directions` evenly spaced ones.
func _snap(dir: Vector3) -> Vector3:
	if snap_directions <= 0 or dir == Vector3.ZERO:
		return dir
	var step: float = TAU / snap_directions
	var angle: float = roundf(atan2(dir.z, dir.x) / step) * step
	return Vector3(cos(angle), 0.0, sin(angle))


func _enter(new_state: State) -> void:
	state = new_state
	_state_time = 0.0
	if hitbox == null:
		return
	if new_state == State.ACTIVE:
		_configure_hitbox(current_move)
		hitbox.active = true
	else:
		hitbox.active = false


## Sizes and places the hitbox for this move, and sets its damage from the
## move plus the shared weapon's upgrade level.
func _configure_hitbox(move: AttackMove) -> void:
	(_hitbox_shape.shape as BoxShape3D).size = move.hitbox_size
	_hitbox_shape.position = Vector3(0.0, 0.0, -move.hitbox_distance)
	_runtime_attack.damage = move.attack.damage + WeaponState.level * move_set.damage_per_weapon_level
	_runtime_attack.knockback = move.attack.knockback
	_runtime_attack.damage_type = move.attack.damage_type
	hitbox.attack = _runtime_attack


func _finish() -> void:
	state = State.IDLE
	_state_time = 0.0
	motion = Vector3.ZERO
	action_finished.emit()


func _update_motion() -> void:
	match state:
		State.STARTUP, State.ACTIVE, State.RECOVERY:
			var lunging: bool = _action_time < current_move.lunge_time
			motion = direction * current_move.lunge_speed if lunging else Vector3.ZERO
		State.DODGE:
			# Fast start, easing out to a stop.
			var t: float = clampf(_state_time / move_set.dodge.duration, 0.0, 1.0)
			motion = direction * move_set.dodge.speed * (1.0 - t * t)
		_:
			motion = Vector3.ZERO
