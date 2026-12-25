class_name TrainingDummy
extends StaticBody3D
## A target for testing attacks. Shows its HP and the last hit's damage above
## its head, and refills itself a moment after being "killed".

@export_range(0.0, 10.0, 0.1, "suffix:s") var refill_delay: float = 1.0

var _last_damage: int = 0

@onready var _health: HealthComponent = $Health
@onready var _label: Label3D = $Label


func _ready() -> void:
	_health.health_changed.connect(_on_health_changed)
	_health.damaged.connect(_on_damaged)
	_health.died.connect(_on_died)
	_update_label.call_deferred()  # After Health's own _ready has filled the HP.


func _on_damaged(hit: HitInfo) -> void:
	_last_damage = hit.damage


func _on_health_changed(_current: int, _maximum: int) -> void:
	_update_label()


func _on_died() -> void:
	await get_tree().create_timer(refill_delay, false).timeout
	_last_damage = 0
	_health.revive()


func _update_label() -> void:
	_label.text = "HP %d / %d" % [_health.current_health, _health.max_health]
	if _last_damage > 0:
		_label.text += "\n-%d" % _last_damage
