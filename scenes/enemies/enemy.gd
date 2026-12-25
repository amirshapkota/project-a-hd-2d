class_name Enemy
extends CharacterBody3D
## A basic melee enemy. What kind it is (a thug, an ash creature...) comes
## entirely from its EnemyData, so every variant shares this code.
##
## State machine:
##   IDLE <-> WANDER, either -> CHASE when the player comes near.
##   CHASE -> WIND_UP (a clear tell) -> ATTACK -> back to CHASE.
##   Any state -> HURT when hit (unless it is armoured mid-attack), -> DEAD at 0 HP.

signal state_changed(state: State)

enum State { IDLE, WANDER, CHASE, WIND_UP, ATTACK, HURT, DEAD }

@export var data: EnemyData:
	set(value):
		data = value
		_apply_data()
## Colour pulse on the sprite during the wind-up, on top of the wind-up pose.
@export var wind_up_tint: Color = Color(1.0, 0.45, 0.45)

var state: State = State.IDLE

var _state_time: float = 0.0
var _idle_duration: float = 1.0
var _home: Vector3
var _wander_target: Vector3
var _facing: Vector3 = Vector3.LEFT
var _attack_dir: Vector3 = Vector3.LEFT
var _cooldown_left: float = 0.0
var _target: Node3D
var _target_health: HealthComponent

@onready var _sprite: AnimatedSprite3D = $Sprite
@onready var _health: HealthComponent = $Health
@onready var _knockback: KnockbackComponent = $Knockback
@onready var _pivot: Node3D = $AttackPivot
@onready var _hitbox: Hitbox = $AttackPivot/AttackHitbox
@onready var _hitbox_shape: CollisionShape3D = $AttackPivot/AttackHitbox/CollisionShape3D
@onready var _alert: Label3D = $Alert
@onready var _agent: NavigationAgent3D = $Agent


func _ready() -> void:
	if data == null:
		push_error("Enemy '%s' has no EnemyData assigned." % name)
		set_physics_process(false)
		return
	_home = global_position
	# Every enemy resizes its own hitbox, so it needs its own copy of the shape.
	_hitbox_shape.shape = _hitbox_shape.shape.duplicate()
	_health.damaged.connect(_on_damaged)
	_health.died.connect(_on_died)
	_apply_data()
	_find_target()
	_change_state(State.IDLE)


func _physics_process(delta: float) -> void:
	_state_time += delta
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	var desired: Vector3 = Vector3.ZERO  # Horizontal velocity this state wants.
	var to_target: Vector3 = _flat_to_target()
	var distance: float = to_target.length()

	match state:
		State.IDLE:
			if _notices_target(distance):
				_change_state(State.CHASE)
			elif _state_time >= _idle_duration:
				_change_state(State.WANDER)
		State.WANDER:
			var to_point: Vector3 = _wander_target - global_position
			to_point.y = 0.0
			if _notices_target(distance):
				_change_state(State.CHASE)
			elif to_point.length() < 0.3 or _state_time > 4.0:
				_change_state(State.IDLE)
			else:
				desired = _steer_towards(_wander_target) * data.wander_speed
		State.CHASE:
			if not _target_alive() or distance > data.lose_interest_radius:
				_change_state(State.IDLE)
			elif distance <= data.attack_range and _cooldown_left <= 0.0:
				_change_state(State.WIND_UP)
			elif distance > data.attack_range * 0.8:
				desired = _steer_towards(_target.global_position) * data.chase_speed
		State.WIND_UP:
			if _state_time >= data.wind_up:
				_change_state(State.ATTACK)
		State.ATTACK:
			if _state_time < data.lunge_time:
				desired = _attack_dir * data.lunge_speed
			if _hitbox.active and _state_time >= data.attack_active:
				_hitbox.active = false
			if _state_time >= data.attack_active + data.attack_recovery:
				_cooldown_left = data.attack_cooldown
				_change_state(State.CHASE)
		State.HURT:
			if _state_time >= data.hurt_time and not _knockback.is_active():
				_change_state(State.CHASE if _target_alive() else State.IDLE)
		State.DEAD:
			pass

	if desired != Vector3.ZERO:
		_facing = desired.normalized()
	var horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if _knockback.is_active():
		horizontal = _knockback.velocity
	elif state == State.ATTACK and _state_time < data.lunge_time:
		horizontal = desired  # Lunges snap to full speed.
	else:
		horizontal = horizontal.move_toward(desired, data.acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
	_update_visuals()


func _change_state(new_state: State) -> void:
	state = new_state
	_state_time = 0.0
	_hitbox.active = false  # Only the ATTACK state turns it back on.
	_alert.visible = new_state == State.WIND_UP

	match new_state:
		State.IDLE:
			_idle_duration = randf_range(data.idle_time.x, data.idle_time.y)
		State.WANDER:
			var angle: float = randf() * TAU
			_wander_target = _home + Vector3(cos(angle), 0.0, sin(angle)) * randf() * data.wander_radius
			if _navigation_ready():
				# Snap to the nearest walkable spot, so it never wanders into a wall.
				_wander_target = NavigationServer3D.map_get_closest_point(_agent.get_navigation_map(), _wander_target)
		State.WIND_UP:
			# Commit to a direction now: the player can see where it will strike.
			var to_target: Vector3 = _flat_to_target()
			_attack_dir = to_target.normalized() if to_target != Vector3.ZERO else _facing
			_facing = _attack_dir
			_pivot.rotation.y = atan2(-_attack_dir.x, -_attack_dir.z)
			Audio.play_sfx(data.wind_up_sound, -4.0)
		State.ATTACK:
			_hitbox.active = true
			Audio.play_sfx(data.attack_sound)
	state_changed.emit(new_state)


func _on_damaged(_hit: HitInfo) -> void:
	if state == State.DEAD:
		return
	var armoured: bool = (state == State.WIND_UP or state == State.ATTACK) and not data.staggers_during_attack
	if not armoured:
		_change_state(State.HURT)
	# Being hit always gets its attention.
	_find_target()


func _on_died() -> void:
	_change_state(State.DEAD)
	collision_layer = 0  # Stop blocking the player straight away.
	Audio.play_sfx(data.death_sound)
	var tween: Tween = create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_interval(data.corpse_time)
	tween.tween_property(_sprite, ^"position:y", -0.6, 0.4)  # Sink into the floor.
	tween.tween_callback(queue_free)


func _apply_data() -> void:
	if not is_node_ready() or data == null:
		return
	_sprite.sprite_frames = data.sprite_frames
	_sprite.play(&"idle")
	_health.max_health = data.max_health
	_health.current_health = data.max_health
	_health.invincibility_time = data.invincibility_time
	_knockback.weight_factor = data.knockback_weight
	_hitbox.attack = data.attack
	(_hitbox_shape.shape as BoxShape3D).size = data.hitbox_size
	_hitbox_shape.position = Vector3(0.0, 0.0, -data.hitbox_distance)


func _find_target() -> void:
	_target = get_tree().get_first_node_in_group(&"player") as Node3D
	_target_health = _target.get_node_or_null(^"Health") as HealthComponent if _target != null else null


func _target_alive() -> bool:
	return _target != null and is_instance_valid(_target) and (_target_health == null or not _target_health.is_dead)


func _notices_target(distance: float) -> bool:
	return _target_alive() and distance <= data.detection_radius


## Flat direction to walk in to reach `point`: along the navigation path around
## obstacles when the level has a navigation mesh, otherwise straight at it.
func _steer_towards(point: Vector3) -> Vector3:
	var next: Vector3 = point
	if _navigation_ready():
		if _agent.target_position.distance_squared_to(point) > 0.25:
			_agent.target_position = point
		if not _agent.is_navigation_finished():
			next = _agent.get_next_path_position()
	var to_next: Vector3 = next - global_position
	to_next.y = 0.0
	return to_next.normalized() if to_next.length_squared() > 0.0001 else Vector3.ZERO


func _navigation_ready() -> bool:
	return NavigationServer3D.map_get_iteration_id(_agent.get_navigation_map()) > 0


func _flat_to_target() -> Vector3:
	if not _target_alive():
		return Vector3.ZERO
	var to_target: Vector3 = _target.global_position - global_position
	to_target.y = 0.0
	return to_target


func _update_visuals() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		var side: float = _facing.dot(camera.global_basis.x)
		if absf(side) > 0.1:
			_sprite.flip_h = side < 0.0

	var animation: StringName = &"idle"
	match state:
		State.WANDER, State.CHASE:
			animation = &"walk"
		State.WIND_UP:
			animation = &"wind_up"
		State.ATTACK:
			animation = &"attack"
		State.HURT:
			animation = &"hurt"
		State.DEAD:
			animation = &"dead"
	if state == State.IDLE and Vector2(velocity.x, velocity.z).length() > 0.3:
		animation = &"walk"
	_sprite.play(animation)

	# The tell: a pulsing tint that speeds up as the strike gets closer.
	if state == State.WIND_UP:
		var progress: float = _state_time / maxf(data.wind_up, 0.01)
		var pulse: float = 0.5 + 0.5 * sin(_state_time * lerpf(12.0, 40.0, progress))
		_sprite.modulate = Color.WHITE.lerp(wind_up_tint, pulse)
	else:
		_sprite.modulate = Color.WHITE
