class_name CharacterSwitcher
extends CanvasLayer
## TEMPORARY debug panel for the test arena: switch between characters (F3)
## and raise the shared weapon level (F4), or tap the buttons on a phone.
## The real world switch (sleeping) comes later.

@export var player: Player
@export var characters: Array[CharacterProfile] = []

var _index: int = 0

@onready var _label: Label = $SafeArea/Panel/Info
@onready var _switch_button: Button = $SafeArea/Panel/Buttons/Switch
@onready var _upgrade_button: Button = $SafeArea/Panel/Buttons/Upgrade


func _ready() -> void:
	_switch_button.pressed.connect(switch_character)
	_upgrade_button.pressed.connect(cycle_weapon_level)
	WeaponState.level_changed.connect(func(_level: int) -> void: _refresh())
	_index = maxi(characters.find(player.character), 0)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_switch_character"):
		switch_character()
	elif event.is_action_pressed(&"debug_weapon_upgrade"):
		cycle_weapon_level()


func switch_character() -> void:
	if characters.is_empty():
		return
	_index = (_index + 1) % characters.size()
	player.character = characters[_index]
	_refresh()


## Goes up one level, wrapping back to 0 after the maximum.
func cycle_weapon_level() -> void:
	WeaponState.level = 0 if WeaponState.level >= WeaponState.MAX_LEVEL else WeaponState.level + 1


func _refresh() -> void:
	_label.text = "%s   |   weapon level %d / %d" % [player.character.display_name, WeaponState.level, WeaponState.MAX_LEVEL]
