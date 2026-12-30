# Keys to Daybreak

[**Play in a desktop browser**](https://britterm.github.io/keys-to-daybreak/) · [Download for macOS, Windows or Linux](https://github.com/britterm/keys-to-daybreak/releases/latest)

You wake in a forest where the last house stands empty. Five doorways lead to different corners of the same nightmare. Break through the swarms, take a key from each of your fears, and call the last one into the light.

![A traveler in Sunveil Wood near the abandoned house](docs/sunveil.png)

## Your first run

1. Head east from the clearing to the abandoned house. Stand by the golden marker and press **F**. You can also open the map with **M** and select another entrance to follow.
2. Aim at the pack and hold the left mouse button. Press **Q** to gather the enemies, then **E** to crush them. A red area marks an incoming attack. Dash through it with **Space**.
3. Smash scenery for parts, healing and equipment. Doors still work if you bring down the building. Pick up an item with **F**. Your bag has 15 spaces.
4. Press **C** in a safe clearing. The first camp in an area restores health. Double-click the bow or fire staff in your bag to try it. Salvage spare items, improve favorite gear up to three times, or switch to Skills and spend XP. The first Dash rank costs 100 XP.
5. Defeat the guardian in the last room. Its key is yours automatically. Collect your loot, then press **F** at the golden gate. You will emerge in another land.
6. After your fifth key, find a good place to fight on the surface and press **R**. Fear gets faster at half health.

![Facing Judgment in the Cinder Vault](docs/vault.png)

## Controls

| Input | Action |
| --- | --- |
| WASD or arrow keys | Run |
| Mouse | Aim |
| Hold left mouse or J | Attack |
| Space, Shift or right mouse | Dash in your movement direction or toward the cursor while standing still |
| Q then E | Sweep then Slam |
| 1, 2, 3 | Frost Nova, Whirl and Blink after training |
| F | Pick up, enter or leave |
| B | Inspect gear or drop an item |
| C | Camp, change gear, salvage and train |
| Tab in camp | Switch between equipment and skills |
| M | Map, weaknesses, keys and guidance |
| H | Field guide |
| R | Summon Fear outdoors with five keys |
| Esc or P | Pause, sound settings and return to title |
| F11 | Toggle fullscreen where supported |

The game autosaves locally every 12 seconds, when you pause, at camp and between areas. Choose **Continue** on the title screen to resume. The browser and each desktop installation keep separate saves. Browser storage must be enabled. Death ends the run, including its gear, keys and skills.

## Combat and equipment

Slash, blunt, pierce, fire, frost and lightning interact with each creature's defenses. Gold damage numbers show powerful hits, muted numbers indicate resistance and mint text marks a combo.

- **Crush** a group by using Sweep and following with Slam within 1.35 seconds.
- **Shatter** frozen enemies with Whirl, Slam or a hammer.
- **Steam** erupts when fire meets frost in either order. Pair a fire staff with Frost Nova.
- **Surge** triggers when a piercing attack hits a shocked target. Blink into a group, then fire a crossbow through it.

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
godot --headless --script res://tests/traversal.gd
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
