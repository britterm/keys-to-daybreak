# Aspects of Fear

[**Play in a desktop browser**](https://britterm.github.io/keys-to-daybreak/) · [Download for macOS, Windows or Linux](https://github.com/britterm/keys-to-daybreak/releases/latest)

You wake in a forest where all the houses stand empty. Under the hills, five aspects of fear have taken shape. Conquer Isolation, Failure, Loss, Judgment and the Unknown. Then call Fear into the daylight and find out what happens when you wake.

![A traveler at the crossroads in Sunveil Wood](docs/sunveil.png)

## Your first run

1. Follow the fireflies and the compass toward a distant glow. Most ruins are empty. A surface has at most two active entrances, which appear on the map as you discover them. Press **F** to enter.
2. Move the mouse in the direction you want to face and hold left click to attack. Press **Q** to sweep a pack together, then **E** to slam the group. When a red attack marker appears, dash with **Space**.
3. Pick up gear from fallen enemies with **F**. Your bag has 15 spaces. Break containers and structures for a chance at salvage. Even a ruined doorway still lets you pass.
4. Make camp with **C** when the area is safe. The first camp on each floor restores health. Double-click the bow or fire staff in your bag to try it. Salvage spares, improve gear up to three times, or switch to Skills to spend XP.
5. Descend at the far end of each floor. You can also go back the way you came. The guardian waits on the third floor and calls reinforcements. Defeat it to conquer an aspect and earn a rare item or relic. Collect the item before taking the golden gate.
6. Watch the land change around you. Check your progress on the character screen with **V**. After conquering five aspects, press **R** to summon Fear anywhere on the surface.

![The character screen after conquering three aspects](docs/aspects.png)

## Aiming

Move the mouse a little to the left to turn left, even after a long sweep to the right. Run with WASD independently. A chevron shows melee direction. A crosshair follows bows, crossbows, guns and staffs. Its center stays on the firing line while the outer marks open briefly on release.

![A bow aimed diagonally with a crosshair above the path](docs/aim.png)

Menus open with a centered gold cursor. Hold **Tab** during play to use the cursor without opening a menu. With Blink learned, the landing ring shows where **Tab + 3** will take you. Press **3** by itself to Blink along your aim. Let go of Tab to return to directional control.

The browser captures mouse movement during play. Press **P** to pause and release the mouse. If the browser blocks capture, click inside the game to try again.

## Controls

| Input | Action |
| --- | --- |
| WASD or arrow keys | Run |
| Move mouse | Turn toward your latest mouse movement. Stop moving the mouse to keep your aim |
| Hold Tab | Bring up a centered pointer for HUD buttons or ground targeting |
| Hold Tab and press 3 | Blink to the marked landing within range after learning Blink |
| Hold left mouse or J | Attack |
| Space, Shift or right mouse | Dash in your movement direction or along your aim while standing still |
| Q then E | Sweep then Slam |
| 1, 2, 3 | Frost Nova, Whirl and Blink after training |
| F | Pick up, enter or leave |
| B | Inspect gear or drop an item |
| C | Camp, change gear, salvage and train |
| Tab in camp | Switch between equipment and skills |
| V | Character, stats, equipment and conquered aspects. Choose a portrait with 1–5 |
| M | Map, floor plan and tracking for discovered entrances |
| H | Field guide |
| R | Summon Fear outdoors with five conquered aspects |
| Esc or P | Pause, sound settings and return to title |
| F11 | Toggle fullscreen where supported |

The game autosaves locally every 12 seconds, when you pause, at camp and between areas. Choose **Continue** on the title screen to resume. The browser and each desktop installation keep separate saves. Browser storage must be enabled. Death ends the run, including its gear, aspects and skills.

**Upgrading from 1.0** — Continue brings your gear, skills, XP and defeated guardians into a safe surface clearing. The new maps replace the old layout. Choose New dream for the new progression curve from the start.

![The original clearing shimmers into another landscape](docs/ripple.png)

## Combat and equipment

Ordinary foes award 2 XP each and have a 5% chance to drop gear, usually common. Guardians grant 60 XP and three parts. Summoned enemies grant no XP or loot. Dash I costs 100 XP. Later ranks get more expensive, so plan your build as you explore.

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
godot --headless --script res://tests/controls.gd
godot --headless --script res://tests/balance.gd
godot --headless --script res://tests/traversal.gd
godot --headless --script res://tests/traversal.gd -- --match
mkdir -p build/web build/desktop
touch build/.gdignore
godot --headless --export-release Web
python3 -m http.server 8080 --bind 127.0.0.1 --directory build/web
```

Open [localhost](http://127.0.0.1:8080/) to play locally. Other export presets are named `macOS`, `Windows` and `Linux`. The Mac download is ad hoc signed and is not notarized. If the OS blocks the download, the browser edition has the same game.

## Inside the project

See [the project guide](CONTRACT.md) for code and artwork, [the completed backlog](BACKLOG.md) for scope, and [the test notes](tests/README.md) for coverage.

The original soundtrack uses three instrumental cues made with Sound. Wayfarer plays outdoors, Drift underground and Dread in boss battles. Action sounds are synthesized in Godot. The title and ending use [two still illustrations created with ImageGen](assets/ART.md). In-game terrain, actors, effects and gear use custom pixel art.

[Godot and third-party notices](assets/Godot-CREDITS.txt) · [Cinzel license](assets/fonts/Cinzel-OFL.txt) · [Nunito license](assets/fonts/Nunito-OFL.txt)
