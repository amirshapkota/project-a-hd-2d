class_name HitFlash
extends Node
## Flashes the target visuals white when hit, then blinks them while invincible.
## Works with sprites (Sprite3D / AnimatedSprite3D) and meshes, on every renderer.
##
## Sprites can't be brightened past their own colours (`modulate` stops at 1),
## so they switch to a white silhouette copy of their frames for the flash. The
## copies are made once per texture and shared by every HitFlash in the game.

@export var health: HealthComponent
## The visuals to flash: sprites or MeshInstance3Ds.
@export var targets: Array[GeometryInstance3D] = []
## Meshes get this colour drawn over them.
@export var mesh_flash_color: Color = Color(1.0, 1.0, 1.0, 0.8)
@export_range(0.01, 1.0, 0.01, "suffix:s") var flash_time: float = 0.1
## Blink while invincible after a hit, so the player can see the grace period.
@export var blink_while_invincible: bool = true
@export_range(0.02, 0.5, 0.01, "suffix:s") var blink_interval: float = 0.07

static var _white_textures: Dictionary[Texture2D, Texture2D] = {}
static var _white_sprite_frames: Dictionary[SpriteFrames, SpriteFrames] = {}

var _flash_left: float = 0.0
var _blink_clock: float = 0.0
var _overlay: StandardMaterial3D
# What each sprite looked like before the flash, to put it back afterwards.
var _original_frames: Dictionary[AnimatedSprite3D, SpriteFrames] = {}
var _original_textures: Dictionary[Sprite3D, Texture2D] = {}
var _original_shaded: Dictionary[SpriteBase3D, bool] = {}


func _ready() -> void:
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.albedo_color = mesh_flash_color
	if health != null:
		health.damaged.connect(_on_damaged)
		health.died.connect(_restore)
		health.revived.connect(_restore)


func _on_damaged(_hit: HitInfo) -> void:
	_flash_left = flash_time
	_set_flash(true)


func _process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_set_flash(false)
		return

	if blink_while_invincible and health != null and health.is_invincible() and health.invincibility_blinks and not health.is_dead:
		_blink_clock += delta
		_set_visible(fmod(_blink_clock, blink_interval * 2.0) < blink_interval)
	elif _blink_clock > 0.0:
		_blink_clock = 0.0
		_set_visible(true)


func _set_flash(on: bool) -> void:
	for target: GeometryInstance3D in targets:
		if target is AnimatedSprite3D:
			_flash_animated_sprite(target as AnimatedSprite3D, on)
		elif target is Sprite3D:
			_flash_sprite(target as Sprite3D, on)
		else:
			target.material_overlay = _overlay if on else null


func _flash_animated_sprite(sprite: AnimatedSprite3D, on: bool) -> void:
	if on == _original_frames.has(sprite) or sprite.sprite_frames == null:
		return  # Already in the requested state.
	var frames: SpriteFrames
	if on:
		_original_frames[sprite] = sprite.sprite_frames
		frames = _white_frames(sprite.sprite_frames)
	else:
		frames = _original_frames[sprite]
		_original_frames.erase(sprite)
	# Swapping the frames resets playback, so carry the current position over.
	var animation: StringName = sprite.animation
	var frame: int = sprite.frame
	var progress: float = sprite.frame_progress
	var playing: bool = sprite.is_playing()
	sprite.sprite_frames = frames
	sprite.animation = animation
	sprite.set_frame_and_progress(frame, progress)
	if playing:
		sprite.play(animation)
	_set_unshaded(sprite, on)


func _flash_sprite(sprite: Sprite3D, on: bool) -> void:
	if on == _original_textures.has(sprite) or sprite.texture == null:
		return
	if on:
		_original_textures[sprite] = sprite.texture
		sprite.texture = _white_texture(sprite.texture)
	else:
		sprite.texture = _original_textures[sprite]
		_original_textures.erase(sprite)
	_set_unshaded(sprite, on)


## Pure white reads best as a flash, so lighting is ignored while it lasts.
func _set_unshaded(sprite: SpriteBase3D, on: bool) -> void:
	if on:
		_original_shaded[sprite] = sprite.shaded
		sprite.shaded = false
	elif _original_shaded.has(sprite):
		sprite.shaded = _original_shaded[sprite]
		_original_shaded.erase(sprite)


func _set_visible(value: bool) -> void:
	for target: GeometryInstance3D in targets:
		target.visible = value


func _restore() -> void:
	_flash_left = 0.0
	_blink_clock = 0.0
	_set_flash(false)
	_set_visible(true)


## The same animations with every frame replaced by its white silhouette.
static func _white_frames(frames: SpriteFrames) -> SpriteFrames:
	if _white_sprite_frames.has(frames):
		return _white_sprite_frames[frames]
	var white: SpriteFrames = SpriteFrames.new()
	white.remove_animation(&"default")
	for animation: StringName in frames.get_animation_names():
		white.add_animation(animation)
		white.set_animation_speed(animation, frames.get_animation_speed(animation))
		white.set_animation_loop(animation, frames.get_animation_loop(animation))
		for i: int in frames.get_frame_count(animation):
			white.add_frame(animation, _white_texture(frames.get_frame_texture(animation, i)), frames.get_frame_duration(animation, i))
	_white_sprite_frames[frames] = white
	return white


## A copy of the texture that is white wherever the original is visible.
## Atlas regions keep their region and point at a white copy of the sheet.
static func _white_texture(texture: Texture2D) -> Texture2D:
	var atlas_texture: AtlasTexture = texture as AtlasTexture
	if atlas_texture != null:
		var region: AtlasTexture = atlas_texture.duplicate() as AtlasTexture
		region.atlas = _white_texture(atlas_texture.atlas)
		return region
	if _white_textures.has(texture):
		return _white_textures[texture]

	var source: Image = texture.get_image()
	if source.is_compressed():
		source.decompress()
	source.convert(Image.FORMAT_RGBA8)
	var size: Vector2i = source.get_size()
	var solid_white: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	solid_white.fill(Color.WHITE)
	var result: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	# Copies white only where the source's alpha is non-zero (native code, fast).
	result.blit_rect_mask(solid_white, source, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	var white: ImageTexture = ImageTexture.create_from_image(result)
	_white_textures[texture] = white
	return white
