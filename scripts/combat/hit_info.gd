class_name HitInfo
extends RefCounted
## One landed hit, built by a Hitbox and passed through Hurtbox and
## HealthComponent to anything listening to their signals.

var damage: int = 0
## World-space push, already scaled by the attack's knockback.
var knockback: Vector3 = Vector3.ZERO
var attack: AttackData
## The node that attacked (the player, an enemy, a hazard). May be null.
var source: Node3D
