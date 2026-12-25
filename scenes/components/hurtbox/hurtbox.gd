class_name Hurtbox
extends Area3D
## The part of an entity that can be hit. Hitboxes find it; it passes the hit
## on to a HealthComponent. Its collision layer says which side it is on:
## layer 3 "hurtbox_player" or layer 4 "hurtbox_enemy" (enemies, breakables).

signal hurt(hit: HitInfo)

@export var health: HealthComponent


## Called by a Hitbox. Returns true if the hit did damage.
func receive_hit(hit: HitInfo) -> bool:
	if health == null or not health.take_damage(hit):
		return false
	hurt.emit(hit)
	return true
