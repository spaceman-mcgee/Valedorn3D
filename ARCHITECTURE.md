# Architecture

- `scenes/core/game.tscn` owns the player, orthographic camera, HUD, world streamer, training state and clock. Streaming adds and removes children under `World/Chunks`.
- `scenes/player/player.tscn` owns movement, presentation, Energy and combat. `ValPlayer3D` turns camera-relative input into physics velocity. Combat commits actions and resolves damage. The presentation wrapper consumes combat state and never spends resources.
- `ValWorld3D` coordinates loaded chunks. `ValGeography3D` supplies global height, road and exclusion data. `ValMeshTerrain3D` builds render and collision meshes. A backend must implement `build(chunk, origin, map, biomes)`.
- `ValSave3D` writes a versioned ConfigFile to a temporary file, retains a backup, then moves the temporary file into place. `user://adventure.cfg` stores class ID, vitals, discovery records, level/XP, clock time, world seed, generator version and 3D location. Loading requires matching seed and generator. A historical 2D save would need explicit ID, units, coordinate and version mapping. Portable fields include class, XP, inventory IDs and currency, where a later importer can validate their 3D counterparts.
- `ValTraining3D` snapshots class, specialization, Health, Energy and recovery on entry and restores them when leaving the field. Training projectiles are cleared on class changes and exit, and saves and discovery gains are gated while training.
- `ValClock3D` runs under the game root, with a configurable elapsed day length and minute/day signals. The journal pauses gameplay and the clock.

The 2D checkout provided the shared Energy implementation, authored HUD draw logic and sheets, shield rules, and progression curve. Persistent world state and class combat were adapted to 3D. The source uses body/area physics, an authored dialogue addon, a 2D chunk streamer, an active specialization system, physical coin lanes, trading, Fateknots and procedural NPCs. The source tree has Wisp art but no working Wisp ownership or Bond system to port.

The surface already keeps player, camera and HUD alive across regions. Isolated interiors and dungeon transition ownership still need implementation.
