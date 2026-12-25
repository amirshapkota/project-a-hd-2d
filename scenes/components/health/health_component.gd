class_name HealthComponent
extends Node
## Hit points, invincibility frames and death for anything that can be hurt:
## the player, enemies, breakable objects. Other nodes react through signals,
## so this script never needs to know what it is attached to.

signal health_changed(current: int, maximum: int)
signal damaged(hit: HitInfo)
signal healed(amount: int)
signal died
signal revived
signal invincibility_changed(active: bool)

@export var max_health: int = 5:
	set(value):
		max_health = maxi(value, 1)
		current_health = mini(current_health, max_health)
## Invincibility after taking a hit, so one hazard or combo can't drain all HP at once.
@export_range(0.0, 5.0, 0.01, "suffix:s") var invincibility_time: float = 0.5

var current_health: int = 0
var is_dead: bool = false
## Whether the current invincibility should be shown by blinking. Hits and
## respawns blink; a dodge's invincibility does not.
var invincibility_blinks: bool = false
var _invincible_left: float = 0.0


func _ready() -> void:
	current_health = max_health


func is_invincible() -> bool:
	return _invincible_left > 0.0


## Applies a hit. Returns false if it was ignored (dead or invincible).
func take_damage(hit: HitInfo) -> bool:
	if is_dead or is_invincible() or hit.damage <= 0:
		return false
	current_health = maxi(current_health - hit.damage, 0)
	health_changed.emit(current_health, max_health)
	damaged.emit(hit)
	if current_health == 0:
		is_dead = true
		_set_invincible_left(0.0)
		died.emit()
	else:
		start_invincibility(invincibility_time)
	return true


func heal(amount: int) -> void:
	if is_dead or amount <= 0 or current_health == max_health:
		return
	var before: int = current_health
	current_health = mini(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)
	healed.emit(current_health - before)


## Brings a dead entity back with full health (or `health` HP if given).
func revive(health: int = -1) -> void:
	is_dead = false
	current_health = max_health if health <= 0 else mini(health, max_health)
	health_changed.emit(current_health, max_health)
	revived.emit()


## Makes this entity ignore hits for `duration` seconds, e.g. during a dodge roll.
## Never shortens invincibility that is already running. `blink` tells HitFlash
## whether to show it.
func start_invincibility(duration: float, blink: bool = true) -> void:
	if duration > _invincible_left:
		invincibility_blinks = blink
		_set_invincible_left(duration)


func _physics_process(delta: float) -> void:
	if _invincible_left > 0.0:
		_set_invincible_left(maxf(_invincible_left - delta, 0.0))


func _set_invincible_left(value: float) -> void:
	var was: bool = is_invincible()
	_invincible_left = value
	if was != is_invincible():
		invincibility_changed.emit(is_invincible())
