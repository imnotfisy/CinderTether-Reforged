# CinderTether: Reforged

A Godot 4.8 2D action game built with GDScript and the Compatibility renderer.

## Version 1.2 development preview

Enable **Settings → Graphics → First Person** to use first-person movement throughout the hub, campaign, arenas, tutorial and expeditions. Mouse movement looks around, WASD moves relative to the camera, J or click attacks, Q/R cycles available weapons and E interacts. Chapter Two retains its original first-person presentation when the option is off.

Campaign objectives now include phase dials, linked circuits and signal-order puzzles. Enemies telegraph varied attacks including volleys, lunges, targeted pulses and radial bursts. First-person combat supports the forge weapon you equipped, the momentum flail and the two ranged weapons as the campaign unlocks them.

The separate CinderTether: Reloaded project is distributed independently.

Chapter Two now plays in first person with mouse look, visible gauntlets, a flail, iron blade, Cinder Pulse and Ember Scatter. The remaining chapters retain the overhead momentum combat. The campaign still grants the flail before the first boss and unlocks dash after Chapter Two.

The title screen's Expeditions menu includes Boss Rush, Iron Runner, Daily Expedition, Speedrun, Arena Trials, Custom Arena, Foundry Dungeon, local co-op, Ashen Depths and New Game+. It also contains the skill tree, relic trader, character selection, flail presets, daily bounties, achievements and player statistics. Foundry Dungeon offers branching routes and Ashen Depths includes a hidden encounter. Arena layouts can be imported and exported as JSON.

This is a development preview. The public 1.0 release manifest remains unchanged.

## Story campaign

The new five-chapter campaign follows the Runner through the foundry with Vela, Iven, Ash and the workers. Explore the safe hub, speak to characters, complete field objectives, fight five bosses and choose the fate of the furnace.

The campaign begins with melee weapons. The forge offers an iron blade, forge maul and twin batons, with shared upgrades. The flail is granted in the gate scene before the first boss. Dash unlocks after the second chapter. Regular kills recharge dash. Dash kills do not.

Each chapter has a hidden archive and a checkpoint. Completed chapters can be replayed from the hub. The journal records discoveries and endings. Three difficulty settings affect enemy speed, health and damage recovery. Combat and boss ambience blend with the supplied Foundry music.

## Controls

- WASD moves and aims in the last movement direction.
- J or left mouse button attacks with melee.
- E interacts with nearby objectives, characters and hidden seams.
- Tab opens the hub menu. Enter advances dialogue. Escape skips dialogue or pauses.
- Space dashes once unlocked and charged.
- Q switches between melee and flail after the gate scene.
- F11 toggles fullscreen.

In first person, move the mouse to look around. WASD moves relative to the camera, J or left click attacks, and Q or R cycles weapons. E interacts with nearby objectives. Click puzzle controls or press their number keys.

In the campaign and expeditions, K or right click parries. C, X and V perform charged swing, ground slam and return strike once available. Expedition skills can be unlocked with points earned from runs. Space dashes when unlocked. In local co-op, player two uses the arrow keys to move, / to attack and . to dash. Player one presses E near a downed partner to revive them. Both players share the screen.

Relic and flail settings apply on the next run. In Foundry Dungeon and Ashen Depths, approach a trader and press E to open the relic menu. Look for a relay, a worker or a hidden seam and press E nearby.

The title menu also offers Endless, Tutorial, the original equipment forge, the enemy lore book and settings. Endless retains the original momentum physics.

## Open the project

Install Godot 4.8 Standard, extract the source archive and import the folder containing `project.godot`. Press F5 to run.

## Source layout

- `scripts/story_data.gd` contains the chapters, dialogue, journal and endings.
- `scripts/campaign.gd` controls story progression, checkpoints, hub interactions and equipment.
- `scripts/story_boss.gd` implements the five boss encounters.
- `scripts/fps_controller.gd` and `scripts/fps_view.gd` implement first-person controls and the pixel renderer.
- `scripts/signal_puzzle.gd` and `scripts/combat_patterns.gd` implement interactive puzzles and enemy attack patterns.
- `scripts/expeditions.gd` and `scripts/expedition_view.gd` implement the additional modes, progression and menus.
- `scripts/campaign_view.gd` draws story interfaces and world markers.
- `scripts/simulation.gd` contains movement, rope physics, melee and enemies.
- `scripts/view.gd`, `scripts/main.gd` and `scripts/sound.gd` handle rendering, input, settings, saves and audio.
- `assets/story` contains detailed pixel portraits and boss sprites. `tools/make_portraits.py` regenerates portraits with Pillow. `tools/make_story_art.gd` regenerates bosses.
- `assets/music` contains the menu theme, Foundry Heart, The Clockwork Tomb and Pneumatic Labyrinth. Story and Endless shuffle the three gameplay tracks without immediate repeats and crossfade between tracks. The menu theme loops. Foundry Access is retained as an unused source asset.

Saves are stored in Godot's user data directory. On first launch the game can import the old Windows build's progress from `%LOCALAPPDATA%/CinderTether/save.json`. The original file is left untouched. Story progress starts separately.

## Tests and export

Set `CINDER_TEST=1` to prevent tests from writing user saves. Run each test with Godot 4.8.

```powershell
godot --headless --path . --script res://tests/story_smoke.gd
godot --headless --path . --script res://tests/physics_parity.gd
godot --headless --path . --script res://tests/smoke.gd
godot --headless --path . --script res://tests/music_rotation.gd
godot --headless --path . --script res://tests/fps_smoke.gd
godot --headless --path . --script res://tests/expeditions_smoke.gd
```

Story smoke tests cover progression, unlocks, melee, boss guards, endings and hidden archives. Physics parity compares recorded C# reference trajectories with the Godot solver. The graphical benchmark is `res://tests/benchmark.gd`.

Install matching Godot 4.8 export templates to use the Windows export preset. Include the engine and third-party license notices with distributed builds.
