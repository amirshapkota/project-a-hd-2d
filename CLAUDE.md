# Project: HD-2D story action RPG

## The game
- Multi-chapter, story-based action RPG in HD-2D style, inspired by The Adventures of Elliot: The Millennium Tales.
- 2D pixel-art character sprites (made in Aseprite) in a simple 3D world (GridMap blocks with pixel-art textures).
- Real-time, top-down action combat. Exploration, puzzles and a companion character.
- Targets: Windows PC and mobile (Android first, iOS later).
- Setting, story and extra combat mechanics are still undecided — keep systems generic and data-driven.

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
