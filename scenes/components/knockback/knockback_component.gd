class_name KnockbackComponent
extends Node
## Turns a hit's knockback into a sliding push that fades out. The moving body
## reads `velocity` and uses it instead of its own movement while `is_active()`,
## which also briefly takes control away, like a real stagger.

@export var health: HealthComponent
## 1 = full knockback, 0.5 = heavy and hard to push, 0 = immovable.
@export_range(0.0, 3.0, 0.05) var weight_factor: float = 1.0
## How quickly the push dies down, in m/s per second.
@export_range(1.0, 200.0, 0.5, "suffix:m/s²") var friction: float = 40.0

var velocity: Vector3 = Vector3.ZERO


func _ready() -> void:
	if health != null:
		health.damaged.connect(_on_damaged)


func is_active() -> bool:
	return velocity.length_squared() > 0.01


## Pushes the body directly, for things other than hits (explosions, bumpers).
func apply(push: Vector3) -> void:
	velocity = push * weight_factor


func _on_damaged(hit: HitInfo) -> void:
	apply(hit.knockback)


func _physics_process(delta: float) -> void:
	velocity = velocity.move_toward(Vector3.ZERO, friction * delta)
