# CinderTether: Reforged

## Endless arcade build

Survive the foundry with a stone on a tether in a top-down arena. Use the left and right arrows to preview eight starting arenas. Press T for the seven-step tutorial or Enter for an Endless run. Your starting arena is saved between sessions.

Each arena has its own floor, center seal and pillar layout. Star Court leaves the entire floor clear. The other seven have two to five pillars with open space around spawn.

### Playing

Extract the Windows ZIP and run CinderTether-Reforged.exe. No Godot installation is needed to play. To work on the game, import project.godot in Godot 4.8 Standard.

- Circle with WASD to swing. The gold meter shows when the stone can deal damage. Moving the rope fast also cuts enemies along the line.
- Hold Shift to reel the weight closer. Release to extend it. Click to flick towards the pointer or press J to flick in the direction you face. The narrow teal line shows flick recovery.
- Clear the first wave to unlock Space permanently. Dash through enemies to kill them. A Warden takes 14 damage per dash. Only non-dash kills reload your dash.
- K or right click parries. Catch bolts to return them, or block a ring as it crosses you. A fast stone can break incoming bolts.
- Start with 500 HP. Contact costs 3 HP, special attacks cost 5 to 7. The lore book shows damage by enemy. Green armor pickups restore 50 HP up to your maximum. At full health they stay on the floor.
- In Settings / Audio, Test Sound cycles through six of the original 8-bit cues. Music and effects have separate volume controls.
- Esc pauses, shows your run perks and opens settings. F11 toggles fullscreen.
- In the main menu use F for the Forge, E for Equipment, H for the guide and L for the lore book. Use the arrow keys in the book.

### Progression

Every third clear offers three different perks. Click a card or press 1, 2 or 3. Each choice rotates the arena and restores 10 HP. Iron Heart adds 50 maximum HP and heals 75 instead. Every sixth wave has a Warden whose attacks intensify at half health. Ember-trail elites move faster. Teal-armored elites have extra health. Both pay double base rewards.

Spend cinders between runs on six stones, six ropes and six five-tier upgrades. Sunburst hits groups, Rime slows targets, Briar cuts harder and Aegis extends the parry window. Cinders are banked on wave clears, defeat, restart and normal exit. Active runs do not resume after quitting.

Progress and settings go to the Godot user file `user://endless.json`. With no Endless save, compatible values are imported from the previous `user://save.json` or the older Windows save. Old campaign saves remain untouched.

### Development

The solver runs at 120 Hz. The simulation handles combat, the perk draft and arenas. Enemy decisions and staggered navigation queries live in scripts/combat_patterns.gd. The hand-authored sprite rows in scripts/sprites.gd generate the new animation frames in memory. The music player shuffles Foundry Heart, The Clockwork Tomb and Pneumatic Labyrinth.

The arena generator in tools/arenas.py requires Pillow. The effects generator in tools/chipbank.py uses the Python 3 standard library. Both write directly to assets. The committed assets are ready to play without Python. The 18 cues use hand-sequenced pulse and triangle voices, shift-register noise, stepped sweeps and volume envelopes. They are stored as 32 kHz mono 8-bit PCM. The mixer alternates impacts and limits repeated effects during crowds.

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
godot --headless --path . --script res://tests/soak.gd
godot --headless --path . --script res://tests/music_rotation.gd
godot --path . --script res://tests/benchmark.gd
```

The progression test forces wave clears. The soak test runs simulated movement with three loadouts. The physics test compares two recorded player and stone trajectories on the original reference layout. The arcade test checks all eight new layouts, tutorial completion with three loadouts, practice isolation, health, enemy damage and the imported sound bank. Use the Windows export preset with matching Godot templates. Distribute both engine license files with the build.
