# Verification

Run the commands in the root README after importing the project.

- The camp checks exercise item generation, bounded inventory, both ring slots, crafting, point spending, field restrictions and saved state.
- The world checks cover 420 seeded layouts, terrain connectivity, entrance spacing, decorative ruins, unobstructed dungeon routes, stable prop order start positions, hidden chests and a safe secret crossing.
- The integration test covers all weapon families, combos, camp safety, protected entrances, destructible cover, treasure, the secret office, backtracking, save restoration and migration. It advances through 15 lairs, 15 main floors, five aspects, the old and new surface, Fear, awakening, death and restart. It exercises boss attack cycles, then uses forced finishing hits to isolate progression.
- Input checks distinguish deliberate reversals from fine corrections, compare coalesced and separate inputs, verify sensitivity and radius choices, exercise all nine weapon bindings and a targeted gravity well, and verify mid-attack turns, camera stability, menu centering, HUD clicks, all ranged weapon families, committed dashes and both Blink modes.
- Assist checks use actual shot and melee paths, including near misses with assistance on and off, attack limits, crowded lanes, target eligibility, obstructions, aim restoration and explicit ground casts.
- Combat and edge tests cover 36 sequences, ten spirit attack cycles, invulnerable structures, fleeing wildlife, gravity and bandage interruption.
- The selector checks ten destinations, deterministic seeds, ten minibosses, Lockbreaker damage and stun, weapon art and isolation from normal save files. Regional combat tests verify local packs on all 35 maps, boss reinforcements and attack behavior for every ordinary species.
- The progression test samples 10,000 ordinary and 10,000 treasure rolls at each of six milestones. It checks every weapon family and rarity for cooldown bonuses and exercises all 18 combat timers with and without the bonus.
- The balance test destroys every prop on 20 maps, checks 1,000 summoned foes and 10,000 regular kills, and compares all available XP on one route to the cost of the tree.
- The traversal test starts at a dungeon door and fights through three Cinder Vault floors with a starter staff, 75 XP for the three required spirits, and kits crafted from actual surface gathering rolls. It must defeat Judgment and take the portal with ordinary attacks, cooldowns and damage.
- The optional matched test compares holding attack in place with moving, dodging and using abilities against Fear. It uses the same 20 seeds per strategy and weapon, two rings, mixed upgraded armor and a rare upgraded sword, lightning staff or lightning blade. The surface starts clear of other enemies. Fear can summon reinforcements. These are automated checks, not estimates of human win rates.

For staged screenshots, create the ignored build directory and run `godot --resolution 1280x720 --audio-driver Dummy --script res://tests/gallery.gd`. The test scripts use separate save paths.

The bedside checks verify the selector preview, aspect-specific sheets, guarded skip input, return to the portal after a quit, and the original clearing before the reveal. The integration test also plays through each bedside scene and checks that the clock and gameplay random stream stay frozen.

For enlarged character sheets, run `godot --resolution 1280x720 --audio-driver Dummy --script res://tests/artwork.gd` with the build directory present. Add `-- --frames` to capture every pose in the three sequences. The script uses in-game rendering and reports sprite cache use.
- The scaling test covers 640 weapon combinations, including elemental forms, and every garment and ring at each tier and forge level. It checks upgrade increments, saved rolls, dropped gear, fractional damage and health on restored enemies.
- The optional `--tactics` run plays 180 fights against Fear on the same loadouts and seeds as `--match`. The pilot circles the boss, reads attack shapes, dodges approaching shots and pairs control with a finisher or Nova with Whirl. It uses the usual movement and combat code and makes decisions ten times a second. The three plans spend a combo when one summon is close, hold for three, or wait up to 0.8 seconds with an earlier opening during boss recovery. Each combo counts the nearby summons damaged and killed within 1.5 seconds, including incidental hits. These windows do not overlap.

Run `godot --resolution 1280x720 --audio-driver Dummy --script res://tests/effects.gd` for weapon contact sheets, staff sequences and swarms in all five regions. Each runs on both graphics settings. Frames go into `build/`. Add `-- --frames` for a 30 fps sequence of the normal and heavy casts in `build/bolts/`. Check the log for rendering errors as well as the exit status.
