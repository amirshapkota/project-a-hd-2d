extends Node3D
## A quick flash and burst of sparks where a hit lands. Removes itself when done.
## Runs on game time, so it hangs in the air during hit-stop: a built-in impact frame.

@export_range(0.01, 1.0, 0.01, "suffix:s") var flash_time: float = 0.12

@onready var _flash: MeshInstance3D = $Flash
@onready var _sparks: CPUParticles3D = $Sparks


func _ready() -> void:
	_sparks.emitting = true
	var tween: Tween = create_tween()
	tween.tween_property(_flash, ^"scale", Vector3.ONE * 0.2, flash_time).from(Vector3.ONE * 1.3)
	tween.tween_callback(_flash.hide)
	tween.tween_interval(_sparks.lifetime)
	tween.tween_callback(queue_free)
