# CinderTether: Reforged

A Godot 4.8 2D action game built with GDScript and the Compatibility renderer.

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

The title menu also offers Endless, Tutorial, the original equipment forge, the enemy lore book and settings. Endless retains the original momentum physics.

## Open the project

Install Godot 4.8 Standard, extract the source archive and import the folder containing `project.godot`. Press F5 to run.

## Source layout

- `scripts/story_data.gd` contains the chapters, dialogue, journal and endings.
- `scripts/campaign.gd` controls story progression, checkpoints, hub interactions and equipment.
- `scripts/story_boss.gd` implements the five boss encounters.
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
```

Story smoke tests cover progression, unlocks, melee, boss guards, endings and hidden archives. Physics parity compares recorded C# reference trajectories with the Godot solver. The graphical benchmark is `res://tests/benchmark.gd`.

Install matching Godot 4.8 export templates to use the Windows export preset. Include the engine and third-party license notices with distributed builds.
