class_name RespawnOnDeath
extends Node
## When the health runs out: hides the body and takes it out of play, then after
## a delay puts it back at a respawn point with full health and brief invincibility.

signal respawned

@export var health: HealthComponent
## The node to hide and move. Defaults to this scene's root.
@export var body: Node3D
## Where to come back. Leave empty to return to where the body started.
@export var respawn_point: Node3D
## How long the body stays visible after dying, so its death animation can play.
@export_range(0.0, 10.0, 0.1, "suffix:s") var death_display_time: float = 1.2
## Time out of play (hidden) before coming back.
@export_range(0.0, 10.0, 0.1, "suffix:s") var respawn_delay: float = 1.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var invincibility_after_respawn: float = 1.5

var _start_transform: Transform3D


func _ready() -> void:
	if body == null:
		body = owner as Node3D
	_start_transform = body.global_transform
	health.died.connect(_on_died)


func _on_died() -> void:
	await get_tree().create_timer(death_display_time, false).timeout
	# Disabling the body also stops its physics, collisions and hurtbox, and
	# every child node, including this one. The timer below still runs because
	# it belongs to the SceneTree.
	body.hide()
	body.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().create_timer(respawn_delay, false).timeout
	_respawn()


func _respawn() -> void:
	var target: Transform3D = respawn_point.global_transform if respawn_point != null else _start_transform
	if body.has_method(&"teleport_to"):
		body.call(&"teleport_to", target.origin)
	else:
		body.global_position = target.origin
		body.reset_physics_interpolation()
	body.process_mode = Node.PROCESS_MODE_INHERIT
	body.show()
	health.revive()
	health.start_invincibility(invincibility_after_respawn)
	respawned.emit()
