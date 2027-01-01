# Aspects of Fear

A top-down, real-time Godot roguelike. A lone traveler wakes in a dream emptied of people. Each door below the hills gives a fear a body. Conquer five aspects, call Fear into daylight, and wake.

## World and level design
- [x] Build five richly dressed outdoor regions with paths, grass, animated foliage, weather, wandering lights and multiple recognizable dungeon entrances including a ruined house and cave.
- [x] Build five dungeon themes including dusty stone, cellars, catacombs, bioluminescence, lava and crystals. Design connected, varied rooms and a final arena. Change the route and destination on subsequent runs.
- [x] Place destructible trees, structures, crates, pots, barrels and dungeon props. Make travel, collision and points of interest readable.

## Character and creature art
- [x] Articulate the traveler for idle, fast run, dash, weapon-specific attacks, sweep, slam and spellcasting. Layer distinct helmets, hands, chests, boots, legs and capes. Show each equipped weapon.
- [x] Animate timid wildlife and distinct melee and ranged swarm creatures. Give five aspects and Fear unique silhouettes and attack tells.
- [x] Illustrate weapons, armor, rings and collectible loot for the bag, equipment slots and world.

## Equipment and camp
- [x] Provide common and named weapons across sword, axe, hammer, polearm, bow, crossbow, gunpowder, elemental staff and spellblade families. Differentiate armor and accessory effects.
- [x] Limit the bag and support leaving gear behind. Equip head, hands, chest, legs, feet, two rings, cape and weapon only at camp. Compare items, salvage for parts and improve gear.
- [x] Create a branching camp skill tree with XP costs, dash ranks I–V, passive upgrades and new active techniques. Explain controls and combos.

## Play and progression
- [x] Generate a run, populate the world, navigate and interact. Support a clear-area camp with tent, fire, rest, equipment and skills, and suspend/resume.
- [x] Make melee arcs, reach, projectile volleys, gun recoil, spells and elemental sword attacks feel distinct. Implement slash, blunt, pierce, fire, frost and lightning with vulnerabilities, resistances and status combinations.
- [x] Build crowd control and combos including Sweep into Slam, with fast movement and invulnerable dash. Add hit stop, shake, cracks, debris, light, sparks, trails and readable damage feedback.
- [x] Implement flocking enemies, fleeing animals, telegraphed attacks, five aspect encounters and a character journal. Leaving after a conquered aspect changes biome. Summon Fear anywhere outdoors and defeat it to awaken. Include loss, restart and a joyful ending.

## Presentation and delivery
- [x] Create illustrated title and ending, readable HUD, objective and path guidance, pause, sound controls and onboarding.
- [x] Compose an original soundtrack and add sound effects.
- [x] Integrate and test complete runs, crafting, restart, saving, controls and exports. Document how to play, build and extend.
- [x] Publish source in a new public GitHub repository, provide playable web and desktop builds, and verify public access.

## 1.1 · Aspects of Fear
- [x] Show conquered aspects throughout the game. Add a character screen with equipment, stats and five illustrated aspect records.
- [x] Space out entrances, scatter ruins without dungeons, give each threshold a different visual identity and keep exploration meaningful.
- [x] Build three connected, distinct floors per dungeon, backtracking, persistent floor states, a final guardian and a return through the old world into a shimmering new one.
- [x] Cut loot and XP, separate salvage from enemy treasure, bias drops toward common items, and make higher ranks a deliberate investment.
- [x] Give structures and trees substantial durability, impact feedback and visible damage. Redraw Slam with branching ground fractures, uplifted rock and debris.
- [x] Increase pack pressure, enemy durability and ability variety. Tune damage, reinforcements and bosses against a stationary player and a mobile one.
- [x] Verify progression, pacing, visuals, old saves and exports, then update the public game and desktop builds.

## 1.1.1 · Shorelines
- [x] Keep floor fractures on solid ground, add a spray and ripple effect to water, and move entire stone slabs when they lift.
- [x] Test impacts on both sides of a shoreline.

## 1.2 · Directional mouse controls
- [x] Aim from mouse movement, retain the last heading and keep running independent.
- [x] Put a chevron near the traveler for melee and align a high-contrast crosshair with each ranged weapon.
- [x] Center the free cursor on menu entry, panel changes and ground targeting. Let Tab point at HUD controls or target a precise Blink.
- [x] Test turns, shots, input capture, pause and menu transitions in Godot and a browser.

## 1.3 · Wards and wildlands
- [x] Add localized, pixel-aligned dither windows for the traveler and smaller windows for hostiles.
- [x] Tie one main dungeon to each surface. Seal it until three one-floor lairs are cleared, with ten spirit variants, rare chests and saved return paths. Shift lands only after the regional aspect falls.
- [x] Rework biome art, native indestructible entrances, grouped scenery, trees, mist, wildlife, damage states and hidden treasure in both worlds.
- [x] Add foraging, materials, field crafting, bandages, buffs, limited camps and illustrated camping gear.
- [x] Stabilize aim for fine corrections. Give each weapon normal, heavy and control attacks with feedback and configurable bindings.
- [x] Add dungeon lighting, radius bonuses and a lightweight rendering option.
- [x] Restyle menus and panels. Animate defeat, fade to an illustrated nightmare and update the guide.
- [x] Hide Brian’s office behind a pond, with a readable note and a safe trip back.
- [x] Verify save compatibility, progression, input, visuals, combat, frame cost and exports. Publish playable builds.

## 1.4 · The long descent
- [x] Lengthen spirit lairs and main floors, increase enemy numbers, keep routes reachable and preserve progression.
- [x] Shroud unfinished entrances with creeping shadows. Brighten cleansed sites.
- [x] Populate each region with distinctive monsters and reserve breathing room between boss attacks.
- [x] Increase equipment drops, diversify weapon finds and give heavy attacks a short stun in exchange for damage.
- [x] Add an opt-in playtest menu for regions, levels, guardians and equipment, isolated from normal saves.
- [x] Test route lengths, encounters, weapon damage, saves and browser selectors. Publish and verify the builds.

## 1.5 · The living wilds
- [x] Improve ordinary and guaranteed treasure quality with each conquered aspect.
- [x] Lengthen control and heavy cooldowns and add weapon-specific cooldown bonuses.
- [x] Refine the regional landscapes, natural entrances, trees, weather, structures, shadow tendrils and underground artwork.
- [x] Verify progression, timing, artwork, persistence and exports. Publish the browser game and downloads.

## 1.6 · A quieter sleep
- [x] Refine the traveler, every armor style, weapon designs, movement and attack poses.
- [x] Bring out the silhouettes and movement of regional creatures, ten spirits, five aspects and Fear.
- [x] Enrich melee impacts, projectiles, magic, hostile attacks and boss effects while preserving combat tells.
- [x] Illustrate and stage five distinct four-panel bedtime scenes, with the traveler settling without waking.
- [x] Play a scene on leaving each conquered aspect, before the old landscape and the dream wave. Include skip, playtest previews and save protection.
- [x] Verify the visuals, transitions, controls, campaign and desktop and browser builds. Publish the update.

## 1.7 · Mouse controls
- [x] Replace speed thresholds with a persistent, bounded aiming point that follows the traveler.
- [x] Make sensitivity, radius and aim assist adjustable, preserving existing controls and preferences.
- [x] Add small weapon-specific corrections at attack release without steering the player or moving ground targets.
- [x] Check tracking, hit direction, settings, browser controls and desktop exports. Publish and verify.

## 1.8 · Combat balance
- [x] Reduce base attack damage, close the gap between weapon lines and limit rarity and forge bonuses across all nine families.
- [x] Keep small gains meaningful across repeated hits and show fractional values in the equipment screen.
- [x] Update equipped, packed and dropped items in older saves. Preserve progress and the fraction of health remaining in encounters.
- [x] Compare stationary, nearest-target and boss-focused tactics, including letting summons gather before spending a combo.
- [x] Test all gear tiers, dungeon traversal, Fear, saved campaigns and release builds.

## 1.9 · Combat artwork
- [x] Animate ice charging at the staff, spinning crystals, trailing frost, shattering fragments and the frozen target.
- [x] Differentiate fire, lightning, their heavy casts and elemental blade effects. Give missed shots a smaller impact.
- [x] Refine melee, ranged, control and combo effects. Keep hostile projectiles and incoming attacks visible.
- [x] Render all nine families and stress-test effects during swarm encounters on both graphics settings.
