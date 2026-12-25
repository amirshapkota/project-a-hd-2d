class_name CharacterSwitcher
extends CanvasLayer
## TEMPORARY debug panel for the test arena: switch between characters (F3),
## raise the shared weapon level (F4) and bring all enemies back (F6), or tap
## the buttons on a phone. The real world switch (sleeping) comes later.

@export var player: Player
@export var characters: Array[CharacterProfile] = []
## Every Enemy under this node can be reset to where it started.
@export var enemies_root: Node3D

var _index: int = 0
# What each enemy looked like at the start: [scene path, EnemyData, Transform3D, name].
var _enemy_spawns: Array[Array] = []

@onready var _label: Label = $SafeArea/Panel/Info
@onready var _switch_button: Button = $SafeArea/Panel/Buttons/Switch
@onready var _upgrade_button: Button = $SafeArea/Panel/Buttons/Upgrade
@onready var _reset_button: Button = $SafeArea/Panel/Buttons/Reset


func _ready() -> void:
	_switch_button.pressed.connect(switch_character)
	_upgrade_button.pressed.connect(cycle_weapon_level)
	_reset_button.pressed.connect(reset_enemies)
	WeaponState.level_changed.connect(func(_level: int) -> void: _refresh())
	_index = maxi(characters.find(player.character), 0)
	if enemies_root != null:
		for enemy: Node in enemies_root.get_children():
			if enemy is Enemy:
				_enemy_spawns.append([enemy.scene_file_path, (enemy as Enemy).data, (enemy as Enemy).transform, enemy.name])
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_switch_character"):
		switch_character()
	elif event.is_action_pressed(&"debug_weapon_upgrade"):
		cycle_weapon_level()
	elif event.is_action_pressed(&"debug_reset_enemies"):
		reset_enemies()


func switch_character() -> void:
	if characters.is_empty():
		return
	_index = (_index + 1) % characters.size()
	player.character = characters[_index]
	_refresh()


## Goes up one level, wrapping back to 0 after the maximum.
func cycle_weapon_level() -> void:
	WeaponState.level = 0 if WeaponState.level >= WeaponState.MAX_LEVEL else WeaponState.level + 1


## Removes every enemy and spawns a fresh one at each starting spot.
func reset_enemies() -> void:
	if enemies_root == null:
		return
	for enemy: Node in enemies_root.get_children():
		# Out of the tree now (not at the end of the frame), so the new ones can reuse the names.
		enemies_root.remove_child(enemy)
		enemy.queue_free()
	for spawn: Array in _enemy_spawns:
		var enemy: Enemy = (load(spawn[0]) as PackedScene).instantiate() as Enemy
		enemy.data = spawn[1]
		enemy.transform = spawn[2]
		enemy.name = spawn[3]
		enemies_root.add_child(enemy)


func _refresh() -> void:
	_label.text = "%s   |   weapon level %d / %d" % [player.character.display_name, WeaponState.level, WeaponState.MAX_LEVEL]
