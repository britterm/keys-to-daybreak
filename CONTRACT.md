# Project guide

The entry point is the AspectsOfFear node in `game.tscn`. Its script, `src/game.gd`, owns the current run. The renderer draws the playfield at twice its logical size with a rounded camera offset. The interface uses native screen coordinates. Actor positions are ground points between their feet.

## State

- `src/game.gd` handles input, modes, scene changes, autosaves, inventory access, camera and collision. A snapshot stores the seed, prop health, opened chests, enemies, camp and loot. A revision 3 save also holds the inventory, spirit essence, aspects and journey. The home snapshot preserves the surface while underground. A cache of floor snapshots indexed by region and depth survives retreats and reloads. After earning an aspect, the return portal saves at the dungeon exit and starts `bedside`. The illustration follows the conquered region, independent of journey order. Completion and skip both restore the surface in `returning`. Only `revealing` changes the seed and clears the floor cache.
- `world/world.gd` lays out a surface or a dungeon. Regions 0–4 select styles. A region holds a main dungeon at depths 1–3 and three single-floor spirit lairs at depths 4–6. Their door IDs are the region number and 5–7 respectively. The final clearing has no active entrances. Each of the 15 dungeon floors starts from a distinct room plan, then varies orientation, chamber positions, routes, side rooms and dressing. Prop order must be deterministic for save restoration.
- `src/combat.gd` controls swarms, bosses, windups, hits, damage and status. Spirit attacks live in `src/lair_attacks.gd`. When adding a weapon, update WEAPONS, its control and heavy pair in `src/techniques.gd` and its attack behavior, register the matching item in the catalog, and provide its sprite and grip.
- `camp/catalog.gd` defines gear, skill prerequisites and numerical bonuses. `camp/camp.gd` owns the bag, gear and skill purchases. `camp/panel.gd` draws the equipment, skill and crafting views. Recipes, materials and supply icons live in `camp/supplies.gd`. The equipment dictionary uses ring1 and ring2 for items with slot ring.
- Weapon `base_damage` is the Common value for the line. Calculate `damage` with `Catalog.damage` after changing a level. Keep hits fractional until drawing labels. `Catalog.refresh_item` rebuilds cached rolls from identity on inventory and floor restore. Keep ring names stable for older saves.

The playtest selector in `src/playtest.gd` is opt-in via `?debug=true` or `-- --playtest`. Practice runs disable campaign loading, saving and save deletion. A snapshot without the `legacy_layout` field restores its original 1.3 room plan. Newly visited floors use the expanded plans.

`src/bestiary.gd` defines regional rosters, steering and attack overrides. `art/regional.gd` provides their sprite layers. `camp/arsenal.gd` holds weapon lines and perk rules. Variant styles 1–3 map to grip-aligned sprites in `art/forge.gd`.

## Mouse input

`src/controls.gd` uses relative mouse travel for combat and an independent screen cursor for menus and explicit ground targeting. Menus and ground targeting center their cursor and preserve the aiming point. `aim` holds the latest direction and `look` follows it except during committed dashes and Blinks. Draw projectile indicators using the same vertical offset as the shot renderer. The camera follows the traveler. Only ground-targeted abilities should convert the cursor back to world coordinates.

Settings in `src/options.gd` persist independently of a run. The tether accumulates relative mouse displacement with a fixed gain. Store its offset in units of the selected radius. At the boundary slide the offset along the rim. Inside the center dead zone hold the previous direction. A new scene seeds the tether from the current heading. The optional correction in `src/aim_assist.gd` temporarily adjusts `look` at attack contact and restores it without changing the tether. A ground cast stores its location at the time of the input.

## Rendering

- `art/art.gd` assembles and caches individual pixel layers. It applies each attack pose to the currently equipped parts. `sprites.gd`, `beasts.gd` and `aspects.gd` define palettes and sprite patterns.
- `world/land.png` and `world/atlas.gd` are generated together by `python3 world/make_atlas.py` with Pillow installed. The generator calls `world/wilds.py` for entrance animation frames, flower beds, paving and light shafts. The checked-in files are sufficient to play. Reimport after regenerating.
- `src/bedside.gd` loads one illustration sheet at a time, draws its four panels and releases it before the surface appears.
- `src/combat_art.gd` draws weapon effects, monster telegraphs, projectiles and impacts. `src/spell_art.gd` draws the elemental charges, projectiles and bursts. A staff charge follows the jewel position from the rendered pose. Shot trails use the distance from the spawn point and the visual clock. Keep the gameplay RNG independent of the effects.
- `src/effects.gd` draws terrain, telegraphs, actors and scenery sorted by height, particles, trails, weather and floating damage.
- `src/vision.gd` extends the world renderer with small ordered dither masks cut out of foreground props and a radial light in dungeons. The masks use a world-aligned Bayer grid.
- `src/interludes.gd` controls the fall, fade and secret room. `src/frame.gd` caches interface ornamentation.
- `src/interface.gd` draws the title, HUD, guide, pause, map and final screens. `src/sound.gd` handles music crossfades and action cues.

The character journal lives in `src/aspects.gd`. Ground cracks and tumbling stones use `src/fracture.gd`. The return transition in `src/dissolve.gdshader` refracts the previous and current landscapes.

The main branch contains source. The gh-pages branch contains only the web export and third-party notices. Desktop packages are attached to versioned GitHub releases.
