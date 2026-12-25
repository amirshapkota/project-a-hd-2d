extends Node
## Player-facing settings, saved to user://settings.cfg so they survive restarts.
## Read them from anywhere; listen to `changed` to react to edits.
## Registered as the "Settings" autoload.

signal changed

const PATH: String = "user://settings.cfg"

## Camera shake strength: 0 = off, 1 = full.
var screen_shake: float = 1.0:
	set(value):
		screen_shake = clampf(value, 0.0, 1.0)
		changed.emit()
## The brief freeze when a hit lands.
var hit_stop: bool = true:
	set(value):
		hit_stop = value
		changed.emit()


func _ready() -> void:
	var file: ConfigFile = ConfigFile.new()
	if file.load(PATH) == OK:
		screen_shake = file.get_value("feel", "screen_shake", screen_shake)
		hit_stop = file.get_value("feel", "hit_stop", hit_stop)


func save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("feel", "screen_shake", screen_shake)
	file.set_value("feel", "hit_stop", hit_stop)
	file.save(PATH)
