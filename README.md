# Valedorn 3D

Valedorn is a fixed-camera, low-poly fantasy action RPG prototype. Open `project.godot` in **Godot 4.7.2 stable** and press **F5**. The project uses the Compatibility renderer and runs with primitive meshes and the original HUD PNGs. Blender and native addons are optional for this checkout.

If an editor switch leaves combat reporting a generic `Resource` instead of `ValClassProfile3D`, check **Help → About Godot** against `.godot-version`. Close every editor instance for this project, rename the project's generated `.godot` directory to `.godot-backup` (use a different backup name if it already exists), and reopen `project.godot` with the pinned editor. Let imports finish before running. Keep `project.godot`, the shipped assets and the `user://` save directory in place.

## First playtest

1. You start on the road in Greenmere. Walk with **WASD**, aim with the mouse, and dodge with **Space**. Movement follows the camera's axes.
2. Follow the road north into Greenfold. Find the stone arch near the northwestern cottages, walk up to it, and press **E** when prompted. **J** opens the discoveries journal.
3. From the starting area, follow the road south into the training grounds in an editor or debug build. With the default camera, world south is approximately down and left on screen. Walk across a colored pad to choose a class, then use **left click**, **hold and release right click**, and **1** for its actions.
4. The second row of pads selects Warrior, Blade Dancer, or Bastion. The moving enemy on the east side telegraphs its strike with an expanding ring. Hold right click as Bastion just before the hit to parry. **R** refills Health and Energy in the training area.
5. Leave the arena to restore your outdoor character. Use **F6** to save and **F9** to load the single 3D prototype slot outside training.

The entry point is `scenes/core/game.tscn`. The validated development branch is `development` in the separate [Valedorn3D repository](https://github.com/spaceman-mcgee/Valedorn3D).

- [Game design](GAME_DESIGN.md)
- [Architecture](ARCHITECTURE.md)
- [Blender asset guide](BLENDER_ASSET_GUIDE.md)
- [World building guide](WORLD_BUILDING_GUIDE.md)
- [Character animation guide](CHARACTER_ANIMATION_GUIDE.md)
- [Combat guide](COMBAT_GUIDE.md)
- [Feature parity](FEATURE_PARITY.md)
- [Development roadmap](DEVELOPMENT_ROADMAP.md)

## Terrain art benchmark

Open `scenes/testing/terrain_benchmark.tscn` and press **F6** to run that scene. Walk the dirt road past the cottage and cave to the mountain pass. Press **1–3** to compare vertex spacing and **F** to switch between flat and smooth shading. [Terrain palette, sculpting and camera controls](WORLD_BUILDING_GUIDE.md#terrain-art-benchmark)

## Automated checks

```sh
godot --headless --editor --import --quit
godot --headless --quit-after 40
godot --headless --script tests/world_smoke.gd
godot --headless --script tests/terrain_benchmark.gd
godot --headless --script tests/combat_smoke.gd
```

## Character interface

Press **I** for Inventory, **J** for the discoveries Journal and **Esc** to return to play. Drag the model to orbit, scroll to inspect, and use **Reset view** for full-body framing. [UI architecture](UI_ARCHITECTURE.md) · [Character visuals](CHARACTER_VISUAL_GUIDE.md) · [UI style](UI_STYLE_GUIDE.md)
