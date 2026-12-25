class_name MoveSet
extends Resource
## Everything a character can do in a fight, as data: the attack combo, the
## dodge and how the shared weapon's upgrades scale its damage. New characters
## and forms (such as the Chapter 4 merged form) are new MoveSet files.

## The combo, in order. Pressing attack repeatedly walks through it.
@export var combo: Array[AttackMove] = []
@export var dodge: DodgeData
## Extra damage per WeaponState level, added to every hit of the combo.
@export var damage_per_weapon_level: int = 1
