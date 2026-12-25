class_name Breakable
extends StaticBody3D
## A solid object that breaks after enough hits (crates, pots, barrels).
## HP and hit reactions come from its Health, Hurtbox and HitFlash children.

signal broken

## How long the squash-and-vanish takes once it breaks.
@export_range(0.0, 1.0, 0.01, "suffix:s") var break_time: float = 0.15

@onready var _health: HealthComponent = $Health
@onready var _mesh: Node3D = $Mesh


func _ready() -> void:
	_health.died.connect(_on_died)


func _on_died() -> void:
	collision_layer = 0  # Stop blocking the player straight away.
	broken.emit()
	var tween: Tween = create_tween()
	# Animate on the physics tick so physics interpolation keeps it smooth.
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(_mesh, ^"scale", Vector3(1.3, 0.05, 1.3), break_time)
	tween.tween_callback(queue_free)
