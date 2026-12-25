# Project: HD-2D story action RPG

## The game
- Multi-chapter, story-based action RPG in HD-2D style, inspired by The Adventures of Elliot: The Millennium Tales.
- 2D pixel-art character sprites (made in Aseprite) in a simple 3D world (GridMap blocks with pixel-art textures).
- Real-time, top-down action combat. Exploration, puzzles and a companion character.
- Targets: Windows PC and mobile (Android first, iOS later).
- The story is final (see "Story: The Other Sleeper" below). Extra combat mechanics are still undecided — keep combat systems open and data-driven.

## Story: The Other Sleeper (final)
- Ren, 22, a clock repairer in a modern city, travels to the faraway country of Karsa after a dream about a treasure sealed under a mountain.
- Two playable worlds. Sleeping is how the player crosses between them:
  - Reality: Ren, in the modern city and then the mountains and ruins of Karsa. Weapon: Grandfather's staff. Enemies: Vale's hired crew, old traps, stone guardians. Feel: careful, clever, outmatched.
  - Dream (Ostrel): the Warden, a lone spearman in a dying land. The same places, still standing but fading into white ash. Weapon: the Warden's spear. Enemies: ash creatures and fallen knights. Feel: fast, strong, lonely.
- Rules of the dream (these drive systems):
  1. Knowledge crosses, objects do not: codes, routes and boss weaknesses learned in one world work in the other (shared story flags).
  2. The weapon is the exception: staff and spear are one object, so an upgrade to either strengthens both.
  3. Ruins match: a place collapsed in Karsa is often still whole in Ostrel. Build each area once and make two variants of the same layout.
  4. The worlds draw closer each chapter: first sounds, then marks on walls, then enemies leak through.
- Four chapters, about 3 h 20 min total:
  1. The Clock Shop (40 min) — boss: the Bell Keeper (dream). Upgrade: the weapon awakens.
  2. The Buried City (60 min) — boss: the Mirror Knight (dream). Upgrade: light and shadow attacks.
  3. The Sleepless Mountain (50 min) — boss: Vale (reality, no magic). Dream is cut off at first; later the player can switch worlds at will.
  4. The Gate (50 min) — boss: the Hollow. Ren and the Warden merge; the final form has both move sets.
- Build Chapter 1 first as a playable demo: both worlds, sleeping to switch, a linked puzzle and a boss.

## Systems the story needs
- World switching: sleep at beds or rest points (Chapters 1–3), later free switching. Each area has a Reality variant and a Dream variant sharing the same layout.
- Two player characters (Ren and the Warden) with different move sets and sprites, sharing one weapon-upgrade state.
- Global story flags shared across both worlds.
- An Ostrel look: ash palette, fading-to-white shader and lighting preset, swappable per area.

## Engine and code rules
- Godot 4.8, standard build, GDScript only (no C#). Never use Godot 3 syntax.
- Renderer: Mobile.
- Use static typing in GDScript (`var speed: float = 5.0`, typed function arguments and returns).
- One reusable thing = one scene (.tscn) with its script next to it.
- Use signals for communication between nodes; use autoloads only for true global systems (game state, save, story flags, audio).
- Put tunable values in `@export` variables or custom Resources, not hard-coded numbers.
- All input goes through the Input Map (actions like `move_left`, `attack`, `dodge`, `interact`) so keyboard, gamepad and touch all work.

## HD-2D look
- Characters: `AnimatedSprite3D`, billboard mode (Y-billboard), texture filter Nearest, pixel size tuned so sprites stay crisp.
- Camera: perspective `Camera3D` tilted about 30–40° down, narrow FOV, smooth follow, clamped to room bounds.
- Lighting: `DirectionalLight3D` with shadows, point lights for torches, `WorldEnvironment` with glow, depth-of-field blur and vignette.
- Must run smoothly on mid-range Android phones — keep draw calls, lights and post-processing modest.

## Decisions already made (keep these)
- Pixel scale: 16 px per metre everywhere. Character sprites use pixel_size 0.0625, so a 32 px character is about 2 m tall. Draw all block textures at 16 px per 1 m block.
- Sprite stretch: sprites in the hd2d_sprites group are stretched by 1/cos(camera tilt) to undo the squash. Keep it on.
- Camera: FollowCamera defaults are distance 22 m, tilt 38°, FOV 30°. It works out its bounds at runtime from a CameraBounds box per room and the screen's aspect ratio. Never go back to hand-measured bounds.
- Physics interpolation is on. Move bodies in _physics_process; use teleport_to() (or reset_physics_interpolation()) for spawns and doors.
- Each character has a blob shadow decal; sprites render on layer 2 so decals don't paint onto them.
- Environment: Filmic tonemapping, warm grey ambient, soft gold sun, glow tuned for the Mobile renderer.
- Touch controls: built-in VirtualJoystick (dynamic) plus Attack, Dodge and Interact buttons, pressing the same Input Map actions. F2 toggles them on PC in debug builds. Every new action must also work on touch.
- Testing: no Android phone and no Mac. Mobile testing is a single-threaded web export played in Safari on an iPhone. The web build uses the Compatibility renderer, so every effect needs a clean fallback there (see scripts/render_features.gd).
- Real levels hide the area outside the play space with scenery (trees, cliffs, rooftops, darkness), not tall walls.

## Folder layout
- `scenes/` — game scenes (player, enemies, levels, UI)
- `scripts/` — shared scripts and autoloads
- `assets/sprites/`, `assets/textures/`, `assets/audio/`
- `data/` — chapters, dialogue, items as Resources or text files
- `addons/` — plugins

## About me
- I know game dev concepts from Unity and C++ (game loop, scenes, physics, collision) but I'm new to Godot.
- When you write code, briefly explain the Godot-specific parts, and compare to Unity where it helps.
- Make changes in small steps I can run and test in the editor.