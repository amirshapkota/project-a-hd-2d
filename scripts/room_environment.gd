class_name RoomEnvironment
extends WorldEnvironment
## A WorldEnvironment that corrects itself on the Compatibility renderer (the
## web build). That renderer shows the same lights and glow brighter than the
## Mobile renderer used on PC and phones, so these values pull it back in line.
## Nothing changes on the Mobile renderer.

@export_group("Compatibility Renderer (Web)")
## Multiplies the tonemap exposure.
@export_range(0.1, 2.0, 0.01) var compat_exposure_scale: float = 0.7
## Replaces the glow intensity.
@export_range(0.0, 8.0, 0.05) var compat_glow_intensity: float = 1.0


func _ready() -> void:
	if environment == null or not RenderFeatures.is_compatibility():
		return
	# Change a copy, so other rooms sharing this Environment resource are unaffected.
	environment = environment.duplicate()
	environment.tonemap_exposure *= compat_exposure_scale
	environment.glow_intensity = compat_glow_intensity
