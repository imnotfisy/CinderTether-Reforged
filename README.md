# CinderTether: Reforged

## v2.0.0

Survive the foundry with a stone on a tether in a top-down arena. Use the left and right arrows to preview eight starting arenas. Press T for the seven-step tutorial or Enter to start or continue an Endless run. Your starting arena is saved between sessions.

Each arena has its own floor, center seal and pillar layout. Star Court leaves the entire floor clear. The other seven have two to five pillars with open space around spawn.

### Playing

Extract the Windows ZIP and run CinderTether-Reforged.exe. No Godot installation is needed to play. To work on the game, import project.godot in Godot 4.8 Standard.

- Circle with WASD to swing. The gold meter shows when the stone can deal damage. Moving the rope fast also cuts enemies along the line.
- Hold Shift to reel the weight closer. Release to extend it. Click to flick towards the pointer or press J to flick in the direction you face. The narrow teal line shows flick recovery.
- Clear the first wave to unlock Space permanently. Dash through enemies to kill them. Bosses take 14 base damage per dash. Only non-dash kills reload your dash.
- K or right click parries. Catch bolts to return them, or block a ring as it crosses you. A fast stone can break incoming bolts.
- Start with 500 HP. Contact costs 3 HP, special attacks cost 5 to 7. The lore book shows damage by enemy. Green armor pickups restore 50 HP plus any Repair upgrades up to your maximum. At full health they stay on the floor.
- In Settings / Audio, Test Sound cycles through six of the original 8-bit cues. Music and effects have separate volume controls.
- Esc pauses, shows your run perks and opens settings. F11 toggles fullscreen.
- In the main menu use F for the Forge, E for Equipment, H for the guide and L for the lore book. Use the arrow keys in the book.

### Saving your run

Press Esc, then Main Menu. Choose Save & Quit to return to the title screen with your run intact, Exit Run to abandon the run and unbanked rewards, or Cancel. Closing the window during a run presents the same choice. Press Esc at a perk draft to save before choosing.

There is one local slot. Continue consumes the slot and opens the paused encounter or the pending draft. Save again before leaving. Starting a new run or restarting asks for confirmation before discarding progress. Practice leaves the slot untouched. Equipment and upgrades bought after saving apply to new runs. The saved run keeps its original build, arena, enemies, attacks and momentum.

### Progression

Every third clear offers three different perks. Click a card or press 1, 2 or 3. Each choice rotates the arena and restores 10 HP. Iron Heart adds 50 maximum HP and heals 75 instead. Every sixth wave has a boss. The Furnace Warden, Glass Oracle, Anvil and Storm Regent rotate in order. Each changes attacks at half health. Watch for Fuse shockwaves, Lancer shots, Mender repairs and Gyro crossfire between bosses. Ember-trail elites move faster. Teal-armored elites have extra health. Both pay double base rewards.

Spend cinders between runs on 20 stones, 20 ropes and 20 five-rank upgrades. Use the arrow keys or Prev and Next to see all four pages. A point of Cut adds 0.42 rope damage, each Blast adds 0.65 area damage and each Chill adds 0.65 seconds of slowing. Fast-hit bonuses start at 215 stone speed.

Enemy HP rises every wave, with more frequent attacks and faster projectiles up to a cap. Kill and clear rewards gain 8.5% of their base per wave after wave one. Every 500 XP adds a level and 1% more cinders on future runs, up to 50%. XP and cinders are banked on wave clears and defeat.

Progress and settings go to the Godot user file `user://endless.json`. With no Endless save, compatible values are imported from the previous `user://save.json` or the older Windows save. Old campaign saves remain untouched.

### Development

The solver runs at 120 Hz. The simulation handles combat, the perk draft and arenas. Enemy decisions and staggered navigation queries live in scripts/combat_patterns.gd. The hand-authored sprite rows in scripts/sprites.gd generate the new animation frames in memory. The music player shuffles Foundry Heart, The Clockwork Tomb and Pneumatic Labyrinth.

The art generators in tools/arenas.py and tools/roster.py require Pillow. The effects generator in tools/chipbank.py uses the Python 3 standard library. Both write directly to assets. The committed assets are ready to play without Python. The 18 cues use hand-sequenced pulse and triangle voices, shift-register noise, stepped sweeps and volume envelopes. They are stored as 32 kHz mono 8-bit PCM. The mixer alternates impacts and limits repeated effects during crowds.

These public examples informed the design.

- [jsfxr](https://github.com/chr15m/jsfxr/blob/master/sfxr.js) for envelopes and oversampling, and [Game Music Emu](https://github.com/libgme/game-music-emu/blob/master/gme/Nes_Oscs.cpp) for pulse duty cycles and noise feedback. No samples or source code were imported.

- [Godot platformer player](https://github.com/godotengine/godot-demo-projects/blob/master/2d/platformer/player/player.gd) and [enemy](https://github.com/godotengine/godot-demo-projects/blob/master/2d/platformer/enemy/enemy.gd) for selecting poses from movement and combat states.
- [libGDX Animation](https://github.com/libgdx/libgdx/blob/master/gdx/src/com/badlogic/gdx/graphics/g2d/Animation.java) for timed frame loops.
- [GDQuest steering framework](https://github.com/GDQuest/godot-steering-ai-framework) and gdx-ai [Pursue](https://github.com/libgdx/gdx-ai/blob/master/gdx-ai/src/com/badlogic/gdx/ai/steer/behaviors/Pursue.java) and [Separation](https://github.com/libgdx/gdx-ai/blob/master/gdx-ai/src/com/badlogic/gdx/ai/steer/behaviors/Separation.java) for combining movement, limited prediction and crowd spacing.

Run the following from the project folder after importing in Godot.

```powershell
godot --headless --path . --script res://tests/physics_parity.gd
godot --headless --path . --script res://tests/smoke.gd
godot --headless --path . --script res://tests/arcade.gd
godot --headless --path . --script res://tests/v2.gd
godot --headless --path . --script res://tests/soak.gd
godot --headless --path . --script res://tests/music_rotation.gd
godot --path . --script res://tests/benchmark.gd
```

The v2 test checks the gear catalog, suspended runs, reward banking, boss rotation and enemy attacks using an isolated save. The progression test forces wave clears. The soak test runs simulated movement with three loadouts. The physics test compares two recorded player and stone trajectories on the original reference layout. The arcade test checks all eight new layouts, tutorial completion with three loadouts, practice isolation, health, enemy damage and the imported sound bank. Use the Windows export preset with matching Godot templates. Distribute both engine license files with the build.
