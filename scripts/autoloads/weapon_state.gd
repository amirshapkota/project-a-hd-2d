extends Node
## The one weapon both heroes carry: Grandfather's staff in reality and the
## Warden's spear in the dream are the same object, so upgrading it in either
## world strengthens both. Its level lives here, globally, instead of on a
## character. Registered as the "WeaponState" autoload.

signal level_changed(level: int)

## 0 = as found, 1 = awakened (Chapter 1 boss), 2 = light and shadow (Chapter 2 boss).
const MAX_LEVEL: int = 2

var level: int = 0:
	set(value):
		value = clampi(value, 0, MAX_LEVEL)
		if value != level:
			level = value
			level_changed.emit(level)


func upgrade() -> void:
	level += 1
