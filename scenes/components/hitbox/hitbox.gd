class_name Hitbox
extends Area3D
## Deals an AttackData's damage to Hurtboxes it overlaps. Its collision mask
## picks targets: layer 3 to hit the player, layer 4 to hit enemies and
## breakables. Swords switch it on for a few frames; hazards leave it on.

signal hit_landed(hurtbox: Hurtbox, hit: HitInfo)

enum Mode {
	ONCE_PER_ACTIVATION,  ## Each target is hit at most once per activation (a sword swing).
	CONTINUOUS,  ## Keeps hitting while overlapping; the target's i-frames set the pace (spikes).
}

@export var attack: AttackData
@export var mode: Mode = Mode.ONCE_PER_ACTIVATION
## Whether the hitbox is live. Turning it on starts a fresh activation.
@export var active: bool = true:
	set(value):
		active = value
		_already_hit.clear()
		# Deferred: changing monitoring inside a physics callback is not allowed.
		set_deferred(&"monitoring", value)
## Who is attacking. Knockback points away from it, and its own hurtbox is
## never hit. Defaults to this scene's root node.
@export var source: Node3D

var _already_hit: Array[Hurtbox] = []


func _ready() -> void:
	monitorable = false
	monitoring = active
	if source == null:
		source = owner as Node3D
	area_entered.connect(_try_hit)


func _physics_process(_delta: float) -> void:
	# area_entered only fires once, so hazards keep re-checking whoever stays inside.
	if active and mode == Mode.CONTINUOUS:
		for area: Area3D in get_overlapping_areas():
			_try_hit(area)


func _try_hit(area: Area3D) -> void:
	var hurtbox: Hurtbox = area as Hurtbox
	if not active or hurtbox == null or attack == null or hurtbox.owner == source:
		return
	if mode == Mode.ONCE_PER_ACTIVATION and hurtbox in _already_hit:
		return

	var hit: HitInfo = HitInfo.new()
	hit.attack = attack
	hit.damage = attack.damage
	hit.source = source
	hit.knockback = _knockback_direction(hurtbox) * attack.knockback
	if hurtbox.receive_hit(hit):
		_already_hit.append(hurtbox)
		hit_landed.emit(hurtbox, hit)
		# Spark at chest height, on the side of the target facing the attacker.
		var where: Vector3 = hurtbox.global_position + Vector3.UP * 1.0 - hit.knockback.normalized() * 0.35
		GameFeel.hit_landed(hit, where)


## Flat direction from the attacker to the target, so knockback never lifts.
func _knockback_direction(hurtbox: Hurtbox) -> Vector3:
	var from: Vector3 = source.global_position if source != null else global_position
	var dir: Vector3 = hurtbox.global_position - from
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		dir = -global_basis.z  # Directly on top: push the way the hitbox faces.
		dir.y = 0.0
	return dir.normalized()
