# Character sprites

Ren's and the Warden's sheets in `assets/sprites/characters/` are drawn by
`generate_hero_sprites.gd` as stand-in art. They are saved in Aseprite's own
sprite-sheet format, so hand-drawn Aseprite art replaces them with no code changes.

## Drawing a replacement in Aseprite

- **Canvas:** 64 x 64 px per frame. The character's feet stand on **row 60**,
  centred on **column 32**. Keep characters about 30 px tall (16 px per metre;
  the game uses `pixel_size` 0.0625).
- **Directions:** draw five views. The game mirrors the left-facing three.

  | Tag suffix | Facing |
  |---|---|
  | `_s` | towards the camera (down the screen) |
  | `_se` | down-right |
  | `_e` | right |
  | `_ne` | up-right |
  | `_n` | away from the camera (up the screen) |

- **Tags:** one tag per animation and view, named `<action>_<view>`:

  | Action | Frames | Notes |
  |---|---|---|
  | `idle` | any | Loops. |
  | `walk` | any | Loops. Playback speeds up/slows down with walking speed. |
  | `attack_1`, `attack_2`, `attack_3` | 3 | Frame 1 = wind-up, 2 = strike (when the hitbox is live), 3 = follow-through. The game holds each frame for the move's timing. |
  | `dodge` | any | Stretched to the dodge's duration. |
  | `hurt` | any | Plays while knocked back. |
  | `death` | any | Plays once; the last frame holds. |

  Tags starting with `idle`, `walk` or `run` loop; all others play once.
  Frame durations set in Aseprite are kept.

- **Export:** File > Export Sprite Sheet. Layout: any (Packed is fine).
  Output: tick **JSON Data** (Hash or Array) and **Tags** in the meta section.
  Save as `assets/sprites/characters/<name>/<name>.png` and `<name>.json`,
  replacing the generated ones.
- **Import:** in Godot, open `tools/character_sprites/import_character_sheets.gd`
  and press File > Run. It rebuilds `<name>_frames.tres`, which the character's
  profile in `data/characters/` already points to.

If your frames are a different size, set **Sprite Offset** on the character's
profile so the feet land on the ground (for 64 px frames with feet on row 60, it
is `(0, 28)`).

## Regenerating the stand-in art

```
godot --headless --path . --script res://tools/character_sprites/generate_hero_sprites.gd
godot --headless --path . --import
godot --headless --path . --script res://tools/character_sprites/generate_hero_sprites.gd -- frames-only
```
