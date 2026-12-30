# Verification

Run the commands in the root README after importing the project.

- The camp checks exercise item generation, bounded inventory, both ring slots, crafting, point spending, field restrictions and saved state.
- The world checks cover 200 seeded layouts, terrain connectivity, unobstructed dungeon routes, stable prop order and start positions.
- The integration test checks damage from each weapon family, chaining attacks, movement, camp safety, a destroyed entrance, save restoration, the five keys, summoning, victory, death and restart. It exercises boss attack cycles, then uses forced finishing hits to isolate progression.
- The traversal test walks the main lanes with an automated staff user. It spends earned XP and parts, fights with real cooldowns and damage, and must beat Fear without an imposed finishing hit. It skips surface travel, starts at dungeon doors and moves directly to the exit gate after each boss. The simulation does not replace human balance testing.

For screenshots, create the ignored build directory and run `godot --resolution 1280x720 --audio-driver Dummy --script res://tests/gallery.gd`. The gallery renders staged scenes. The test scripts use separate save paths.
