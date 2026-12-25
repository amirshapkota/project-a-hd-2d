class_name AttackData
extends Resource
## What one attack does when it connects. Saved as .tres files or embedded in a
## scene, so new attacks are data, not code. Add fields here (status effects,
## elements...) as new combat types arrive.

@export var damage: int = 1
## Push given to whatever is hit, in m/s, directed away from the attacker.
@export_range(0.0, 40.0, 0.1, "suffix:m/s") var knockback: float = 6.0
## Free-form tag for later rules such as resistances ("physical", "fire", ...).
@export var damage_type: StringName = &"physical"

@export_group("Feel")
## How long the whole game freezes on impact. Heavy hits freeze longer.
@export_range(0.0, 0.3, 0.005, "suffix:s") var hit_stop: float = 0.05
## Camera shake on impact, 0 to 1. Scaled by the player's shake setting.
@export_range(0.0, 1.0, 0.01) var screen_shake: float = 0.25
## Played on impact. Empty uses GameFeel's default hit sound.
@export var hit_sound: AudioStream
