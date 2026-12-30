# Project guide

The entry point is the AspectsOfFear node in `game.tscn`. Its script, `src/game.gd`, owns the current run. The renderer draws the playfield at twice its logical size with a rounded camera offset. The interface uses native screen coordinates. Actor positions are ground points between their feet.

## State

- `src/game.gd` handles input, modes, scene changes, autosaves, inventory access, camera and collision. A snapshot stores the seed, prop health, enemies, camp, gear and loot. The home snapshot preserves the surface while underground. A cache of floor snapshots indexed by region and depth survives retreats and reloads. After earning an aspect the return portal restores the surface, then the reveal phase switches to a new seed and clears that cache.
- `world/world.gd` lays out a surface or a dungeon. Regions 0–4 select styles. A surface has up to two unconquered destinations. Each of the 15 dungeon floors starts from a distinct room plan, then varies orientation, chamber positions, routes, side rooms and dressing. Prop order must be deterministic for save restoration.
- `src/combat.gd` controls swarms, bosses, windups, hits, damage and status. When adding a weapon, update WEAPONS and its attack behavior, register the matching item in the catalog, and provide its sprite and grip.
- `camp/catalog.gd` defines gear, skill prerequisites and numerical bonuses. `camp/camp.gd` owns the bag, gear and skill purchases. `camp/panel.gd` draws the two views. The equipment dictionary uses ring1 and ring2 for items with slot ring.

## Mouse input

`src/controls.gd` uses relative mouse travel for combat and an independent screen cursor for menus and explicit ground targeting. A change of mode resets the cursor and clears recent motion. `aim` holds the latest direction and `look` follows it except during committed dashes and Blinks. Draw projectile indicators using the same vertical offset as the shot renderer. The camera follows the traveler. Only ground-targeted abilities should convert the cursor back to world coordinates.

## Rendering

- `art/art.gd` assembles and caches individual pixel layers. It applies each attack pose to the currently equipped parts. `sprites.gd`, `beasts.gd` and `aspects.gd` define palettes and sprite patterns.
- `world/land.png` and `world/atlas.gd` are generated together by `python3 world/make_atlas.py` with Pillow installed. The checked-in files are sufficient to play. Reimport after regenerating.
- `src/effects.gd` draws terrain, telegraphs, actors and scenery sorted by height, particles, trails, weather and floating damage.
- `src/interface.gd` draws the title, HUD, guide, pause, map and final screens. `src/sound.gd` handles music crossfades and action cues.

The character journal lives in `src/aspects.gd`. Ground cracks and tumbling stones use `src/fracture.gd`. The return transition in `src/dissolve.gdshader` refracts the previous and current landscapes.

The main branch contains source. The gh-pages branch contains only the web export and third-party notices. Desktop packages are attached to versioned GitHub releases.
