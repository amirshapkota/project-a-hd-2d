class_name AttackData
extends Resource
## What one attack does when it connects. Saved as .tres files or embedded in a
## scene, so new attacks are data, not code. Add fields here (status effects,
## hit-stop, elements...) as new combat types arrive.

@export var damage: int = 1
## Push given to whatever is hit, in m/s, directed away from the attacker.
@export_range(0.0, 40.0, 0.1, "suffix:m/s") var knockback: float = 6.0
## Free-form tag for later rules such as resistances ("physical", "fire", ...).
@export var damage_type: StringName = &"physical"
