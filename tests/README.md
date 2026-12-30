# Verification

Run the commands in the root README after importing the project.

- The camp checks exercise item generation, bounded inventory, both ring slots, crafting, point spending, field restrictions and saved state.
- The world checks cover 240 seeded layouts, terrain connectivity, entrance spacing, decorative ruins, unobstructed dungeon routes, stable prop order and start positions.
- The integration test covers all weapon families, combos, camp safety, destroyed entrances, backtracking, save restoration and migration. It advances through 15 floors, five aspects, the old and new surface, Fear, awakening, death and restart. It exercises boss attack cycles, then uses forced finishing hits to isolate progression.
- Input checks reverse direction while the pointer remains on the other side, filter tiny movements, and verify mid-attack turns, camera stability, menu centering, HUD clicks, all ranged weapon families, committed dashes and both Blink modes.
- The balance test destroys every prop on 20 maps, checks 1,000 summoned foes and 10,000 regular kills, and compares all available XP on one route to the cost of the tree.
- The traversal test starts at a dungeon door and fights through three Cinder Vault floors with a starter staff, using earned resources. It must defeat Judgment and take the portal with ordinary attacks, cooldowns and damage.
- The optional matched test compares holding attack in place with moving, dodging and using abilities against Fear. It uses the same 20 seeds per strategy and weapon, two rings, mixed upgraded armor and a rare upgraded sword, lightning staff or lightning blade. The surface starts clear of other enemies. Fear can summon reinforcements. These are automated checks, not estimates of human win rates.

For staged screenshots, create the ignored build directory and run `godot --resolution 1280x720 --audio-driver Dummy --script res://tests/gallery.gd`. The test scripts use separate save paths.
