class_name Hud
extends CanvasLayer
## In-game overlay. For now: the player's health bar.

## The player's health. The bar follows it through its health_changed signal.
@export var player_health: HealthComponent

@onready var _bar: ProgressBar = $SafeArea/HealthRow/Bar
@onready var _value: Label = $SafeArea/HealthRow/Value


func _ready() -> void:
	if player_health == null:
		return
	player_health.health_changed.connect(_on_health_changed)
	# Deferred so the HealthComponent has filled its HP in its own _ready first.
	_refresh.call_deferred()


func _refresh() -> void:
	_on_health_changed(player_health.current_health, player_health.max_health)


func _on_health_changed(current: int, maximum: int) -> void:
	_bar.max_value = maximum
	_bar.value = current
	_value.text = "%d / %d" % [current, maximum]
