# Aspects of Fear

[**Play in a desktop browser**](https://britterm.github.io/keys-to-daybreak/?v=1.9.0) · [Playtest selector](https://britterm.github.io/keys-to-daybreak/?debug=true&v=1.9.0) · [Download for macOS, Windows or Linux](https://github.com/britterm/keys-to-daybreak/releases/latest)

You wake in a forest where all the houses stand empty. Under the hills, five aspects of fear have taken shape. Conquer Isolation, Failure, Loss, Judgment and the Unknown. Then call Fear into the daylight and find out what happens when you wake.

![A traveler at the crossroads in Sunveil Wood](docs/sunveil.png)

## Your first run

1. Follow the compass toward a distant glow. Each landscape hides three one-floor spirit lairs and a warded main dungeon. Look for wells, cellar doors and burrows. Press **F** to enter. Most ruins are empty. Dark tendrils cling to unfinished entrances. They recede into warm light once you clear the site.
2. Use **WASD** to move and the mouse to turn. Hold **left click** to attack. Try **middle click** to gather foes with Sweep, then **right click** to Slam the group. Dash with **Space** when you see an attack marker.
3. Search for a glint of gold behind rocks, shrubs and supplies. Break the cover and use **F** to open a chest for a Rare item or Relic. Your bag has 15 spaces. Keep an eye out for gear that increases your light radius underground.
4. Collect materials, craft with **K** and bandage with **G**. When the area is safe, pitch a tent with **C**. You start with one camp kit and one bandage. Try the bow or fire staff in your bag at camp. Salvage spares, improve equipment or switch to Skills to spend XP.
5. Defeat each lair guardian to claim its spirit essence and unlock a treasure chest. Once the ward breaks, descend three floors in the main dungeon. You can retreat and return. Defeat the aspect on the last floor, collect its drop, then take the golden gate to see the land change.
6. Check your progress with **V**. After conquering all five aspects, press **R** on the surface to summon Fear.

![The character screen after conquering three aspects](docs/aspects.png)

Watch the doorways. Living thorns curl around unfinished entrances. After you clear one, a golden wreath and drifting lights mark the way back.

![An overgrown entrance in Violet Fen](docs/entrance.png)

[See the glow of a cleared entrance](docs/cleansed.png)

## Between dreams

When you leave an aspect through the golden gate, the game saves your expedition. Back in bed, the traveler stirs, sighs and settles into sleep. Each of the five sequences has four illustrations and a thought from the character journal. Only victory over Fear brings morning.

**Space**, **Enter** or **Esc** skips the illustrated sequence. You will still see the original entrance before the landscape ripples into the next dream.

![A small light finds the sleeping traveler](docs/bedside.png)

## Playtest mode

[Open the level selector](https://britterm.github.io/keys-to-daybreak/?debug=true&v=1.9.0) to try a fight without loading or changing your campaign. From source use `godot -- --playtest`. Desktop builds accept the same trailing `-- --playtest` arguments.

Choose a landscape, then a destination. Pick a guardian to go straight to a miniboss fight or select a whole lair to fight your way there. Use the arrows to switch weapon family, variant, upgrade tier and prior aspects. Prior aspects change your training, armor and enemy scaling. The final Fear encounter always counts five aspects.

Choose a landscape and press **R** or click **Preview dream** to watch its bedside scene and the transition to the next region. **F2** also works in the middle of a scene.

Press **Enter** to start. Use **F2** during play or the selector button in pause to return. Keep the seed for a rematch or press **N** to roll another layout. The default is the Prism Owl in Petalreach with a +3 Lockbreaker.

![Playtest selector](docs/playtest.png)

## Aiming

The mouse steers a point inside a circle around your character. Slide sideways to adjust your aim. Pull through the center to face the opposite way. When you stop, your aim stays put as you move with **WASD**. A chevron shows your heading. The spear, bow, crossbow, gun and staff also have a crosshair along the firing line.

In **Settings**, adjust these controls from the title screen or pause with **P**.

| Setting | How it feels |
| --- | --- |
| Aim sensitivity | Low needs more mouse travel. High turns faster. |
| Aim radius | Short makes reversals easier. Long gives you more room for fine adjustments. |
| Aim assist | On by default. Small corrections happen only when you attack. Turn it off to use your exact aim. |

Assist can help a sword catch an extra enemy, a spear line up a group or a staff hit a cluster. Bows and crossbows can turn up to 5°, guns up to 2°, staffs up to 7° and melee weapons up to 6°. The reticle stays under your control. Ground targets and movement abilities always use your input.

![Aiming settings](docs/settings.png)

You can also bind crowd control to a spare key or mouse button. Lightweight effects reduce particles and fog, and cap rendering at 40 FPS. This is the browser default.

![A bow aimed diagonally with a crosshair above the path](docs/aim.png)

Menus open with a centered gold cursor. Hold **Tab** during play to use the cursor without opening a menu. With Blink learned, the landing ring shows where **Tab + 3** will take you. Press **3** by itself to Blink along your aim. With the staff, use **Tab + middle click** to place a gravity well at the purple ring. Release Tab to return to directional control.

The browser captures mouse movement during play. Press **P** to pause and release the mouse. If the browser blocks capture, click inside the game to try again.

## Controls

| Input | Action |
| --- | --- |
| WASD or arrow keys | Run |
| Move mouse | Move the aiming point, pull through center to reverse |
| Hold Tab | Bring up a centered pointer for HUD buttons or ground targeting |
| Hold Tab and press 3 | Blink to the marked landing within range after learning Blink |
| Hold left mouse or J | Attack |
| Space or Shift | Dash in your movement direction or along your aim while standing still |
| Middle mouse or Q | Weapon crowd control, configurable in Settings |
| Right mouse or E | Weapon heavy attack |
| 1, 2, 3 | Frost Nova, Whirl and Blink after training |
| F | Open a chest, pick up, enter or leave |
| B | Inspect gear or drop an item |
| K | Craft and use supplies in the field or at camp |
| G | Use a bandage |
| C | Pitch or reopen camp, change gear, salvage and train |
| Tab in camp | Cycle equipment, skills and crafting |
| V | Character, stats, equipment and conquered aspects. Choose a portrait with 1–5 |
| M | Map, floor plan and tracking for discovered entrances |
| H | Field guide |
| R | Summon Fear outdoors with five conquered aspects |
| Esc or P | Pause, sound settings and return to title |
| F11 | Toggle fullscreen where supported |

The game autosaves locally every 12 seconds, when you pause, at camp and between areas. Choose **Continue** on the title screen to resume. The browser and each desktop installation keep separate saves. Browser storage must be enabled. Death ends the run, including its gear, aspects and skills.

**Saves from 1.3** keep existing areas and their occupants. Newly generated dungeons and lairs use the longer layouts.

**Pre-1.3 saves** carry gear, XP, skills, parts and conquered aspects into a safe clearing. Earlier maps, dropped items, camp locations and partial dungeon progress are replaced by the new layout.

![The original clearing shimmers into another landscape](docs/ripple.png)

## Field crafting

Break foliage for fiber, fell trees for timber and break rocks for stone. Hostile creatures can drop ichor. Supplies stack separately from gear. Press **K**, choose a recipe and press **Enter** to craft or **Space** to use it.

| Recipe | Materials | Effect |
| --- | --- | --- |
| Bandage | 3 fiber | Restores 40 HP in 3 seconds. Moving, attacking or taking damage interrupts it and keeps the bandage. |
| Camp kit | 2 fiber, 3 timber, 2 stone | Pitch a tent with C to heal fully. Reopening that tent costs nothing and gives no further heal. |
| Dawn oil | 2 ichor, 1 timber | Adds 20% power and 40 pixels of light radius for a minute |
| Stoneskin | 2 ichor, 2 stone | Adds 15% armor for a minute, up to 65% |
| Swift tea | 1 ichor, 1 fiber | Adds 18% movement speed and 12% attack speed for a minute |

![Crafting supplies in the field](docs/craft.png)

## Combat and equipment

![Three armor styles with nine weapon families](docs/heroes.png)

Look for a pulled bowstring, an ember at a muzzle or a gathering glow just before a weapon fires. Hostile projectiles keep a red rim. Choose reduced detail in Settings to ease the load from glows, trails and fragments.

[Watch frost, fire and lightning at half speed](docs/staff-casts.gif). The first volley uses normal staff attacks. The second uses Cataclysm.

Use a control attack to mark the swarm, then hit the marked targets with a heavy attack.

| Weapon | Crowd control | Heavy attack |
| --- | --- | --- |
| Sword | Sweep | Slam |
| Axe | Hook | Cleave |
| Hammer | Tremor | Quake |
| Spear | Trip | Skewer |
| Bow | Wildfire | Longshot |
| Crossbow | Net | Fuse Bolt |
| Flintlock | Blast | Cannon |
| Staff | Gravity | Cataclysm |
| Elemental blade | Seal | Spellwave |

Each biome has five distinct regular enemies, including a local swarm creature. The same species defend its lairs, main dungeon and bosses.

![The 25 regional enemies in order from Sunveil Wood to Petalreach](docs/creatures.png)

[See all ten guardians, the five aspects and Fear](docs/bosses.png)

Heavy strikes briefly stun ordinary enemies for 0.42 seconds and bosses for 0.18 seconds. Boss windups resume after a stun. Very large heavy hits have diminishing returns against bosses. Minibosses and aspects give more warning and more time between attacks.

Ordinary foes award 1–2 XP each and have a 7.5% chance to drop gear. Weapons make up 55% of random finds. Fresh weapon rolls avoid your previous three weapon families. Each family has three additional designs with distinct handling, conditional perks and four named tiers. For example, Stone Choir rewards standing still, while Silverwing rewards movement.

Compare weapons of the same design using their Common damage. Fine adds 4%, Rare adds 8% and Relic adds 15%. Each forge level adds another 3% of the Common value. A +3 Relic deals 24% more base damage than the unmodified Common version. Its element, perks and handling still matter against different enemies.

Each forge level also adds 5% of the item's original positive stat bonuses. A piece with 4% armor reaches 4.6% at +3. Handling penalties stay fixed. Combat keeps fractional damage between hits. Existing saves retain your gear and upgrade levels with the new values.

Gear quality rises with every aspect you conquer, whatever order the landscapes appear in. The first three columns of odds apply when an ordinary gear drop occurs. Every treasure roll gives at least a Rare item.

| Aspects conquered | Fine or better | Rare or better | Relic | Relic from treasure |
| ---: | ---: | ---: | ---: | ---: |
| 0 | 19% | 3.4% | 0.3% | 13% |
| 1 | 29% | 6.5% | 0.8% | 19% |
| 2 | 40% | 10.5% | 1.5% | 26% |
| 3 | 52% | 15.5% | 3% | 35% |
| 4 | 64% | 22% | 5% | 45% |
| 5 | 70% | 27% | 7.5% | 55% |

In each family, one weapon line shortens both the heavy and crowd-control cooldowns. Look for **Cooldown cut** in your bag. Common weapons in those lines save 4%, Fine 5%, Rare 6% and Relic 7%. Each upgrade adds half a percentage point. For example, Winter Bell +3 cuts both timers by 7.5%. The item card shows the resulting times in seconds.

![The Unbroken Sky staff shortens Gravity and Cataclysm](docs/recharge.png)

Spirit guardians grant 25 XP and two parts. Aspects grant 60 XP and three parts. Summoned enemies grant no XP or loot. Dash I costs 100 XP. Later ranks get more expensive, so plan your build as you explore.

![Judgment in the Cinder Vault](docs/vault.png)


Slash, blunt, pierce, fire, frost and lightning interact with each creature's defenses. Gold damage numbers show powerful hits, muted numbers indicate resistance and mint text marks a combo.

- **Crush** a group by using Sweep and following with Slam within 1.35 seconds.
- **Shatter** frozen enemies with Whirl, Slam or a hammer.
- **Steam** erupts when fire meets frost in either order. Pair a fire staff with Frost Nova.
- **Surge** triggers when a piercing attack hits a shocked target. Blink into a group, then fire a crossbow through it.

Slam sends cracks across the floor and raises pieces of [broken ground](docs/slam.png). At a pond it kicks up [a splash](docs/splash.png).

Choose from swords, axes, hammers, spears, bows, crossbows, flintlocks, staffs and elemental blades. Mix Scout, Iron and Mystic armor across six slots and wear two rings. Upgrade and replace gear at camp. Items left behind are lost when the dream changes.

![Camp equipment and the starter kit](docs/camp.png)

## Run from source

Open `project.godot` with Godot **4.6.1** standard and press F5. No add-ons are required. The project targets keyboard and mouse, with a 1280 × 720 interface and a 640 × 360 playfield. The web export uses single-threaded WebGL 2.

With Godot on the path, the following commands import, test and export the web build. Install the matching export templates before exporting.

```sh
godot --headless --import
godot --headless --script res://camp/test_camp.gd
godot --headless --script res://world/check_layouts.gd
godot --headless --script res://tests/run.gd
godot --headless --script res://tests/bedside.gd
godot --headless --script res://tests/controls.gd
godot --headless --script res://tests/assist.gd
godot --headless --script res://tests/moves.gd
godot --headless --script res://tests/edges.gd
godot --headless --script res://tests/playtest.gd
godot --headless --script res://tests/regioncombat.gd
godot --headless --script res://tests/progression.gd
godot --headless --script res://tests/balance.gd
godot --headless --script res://tests/scaling.gd
godot --headless --script res://tests/traversal.gd
godot --headless --script res://tests/traversal.gd -- --match
godot --headless --script res://tests/traversal.gd -- --tactics
mkdir -p build/web build/desktop
touch build/.gdignore
godot --headless --export-release Web
python3 -m http.server 8080 --bind 127.0.0.1 --directory build/web
```

Open [localhost](http://127.0.0.1:8080/) to play locally. Other export presets are named `macOS`, `Windows` and `Linux`. The Mac download is ad hoc signed and is not notarized. If the OS blocks the download, the browser edition has the same game.

## Inside the project

See [the project guide](CONTRACT.md) for code and artwork, [the completed backlog](BACKLOG.md) for scope, and [the test notes](tests/README.md) for coverage.

The original soundtrack uses three instrumental cues made with Sound. Wayfarer plays outdoors, Drift underground and Dread in boss battles. Action sounds are synthesized in Godot. The title, endings and secret room use [illustrations created with ImageGen](assets/ART.md). In-game terrain, actors, effects and gear use custom pixel art.

[Godot and third-party notices](assets/Godot-CREDITS.txt) · [Cinzel license](assets/fonts/Cinzel-OFL.txt) · [Nunito license](assets/fonts/Nunito-OFL.txt)
