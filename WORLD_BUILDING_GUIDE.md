# World building guide

Open `scenes/settlements/greenmere.tscn` to move or replace cottages and markers. The tavern and shop have exterior shells. Door, market, logging yard and north road markers are authored anchors for future interaction placement. To add a modular building, create a wrapper from the exported GLB, set a static collision hull, and place that wrapper in Greenmere. Test the route around the complete footprint from camera height.

## Ground and streaming

The first surface is a finite 192 m × 192 m test world, with 24 m chunks, 1 m vertex spacing, and the default seed 42017. Public Inspector properties on **World** include **Seed Value**, **Preload Distance**, **Backend** and **Biomes**. Player speed is 4.6 m/s at the initial balance. The streamer builds a square around the player, keeps a one-cell unload margin, and removes old chunk nodes. It loads collision before nearby chunks are entered. Border stone blocks bound the prototype.

For terrain shaping in this backend, edit `scripts/world/geography.gd` and run F5. **ROAD** is the authored X/Z polyline. `protected()` guards the road, settlement footprint and arena. Add logical flattening in `height_at()` for new building plots and update `protected()` before placing props. Colors blend to dirt on the road and gravel in the square. There is no terrain sculpt brush in the mesh backend.

Three biome definitions live in `resources/world/`. Duplicate a `.tres`, assign its ID, **Ground Color**, **Roughness**, **Vegetation Count**, **Minimum Spacing**, and **Maximum Prop Slope**, register it in **World → Biomes**, and map the region to the corresponding array index in `biome_index()`. Adjust terrain shaping in `height_at()`. Grassland, Greenfold and rocky terrain are the current palettes and prop rules.

To add a handmade tree, wrap a GLB in a Node3D scene with narrow trunk collision, set its origin to the trunk base, and place it in the settlement. To use it for wilderness, replace the tree assembly in `ValWorld3D._place_props()` with a shared PackedScene and evaluate instance count before increasing density. The current trees use shared logic with individual placeholder meshes. Large-scale instancing is future work.

## Structures

`scenes/structures/woodland_shrine.tscn` wraps the placeholder shrine. In **World → Landmarks**, add a Marker3D using `scripts/world/structure.gd`, assign **Stable Id**, **Title**, **Scene**, and **Policy**. The Greenmere Wayshrine uses this approach. The wilderness placement pass makes one independent seeded 1/7 attempt per eligible northern chunk. It checks terrain, slope, biome and road distance. Successful placements have stable IDs based on coordinates. Structures regenerate from the same seed and version and discoveries persist in the save. Conditional and guaranteed policy values are available for authored registration. Linked mysteries, footprints across chunks, and quest-driven placement remain to be wired.

## Terrain3D evaluation

The candidate is **Terrain3D 1.1.0-stable**, MIT licensed. The release lists Godot 4.5–4.8+ and its platform documentation lists Compatibility support. Its native plugin provides region height/control maps, runtime data APIs, sculpting tools, and terrain collision. Application-owned structure IDs, save/version rules, preload distances, and world streaming would still live outside Terrain3D. This project uses the portable mesh backend for the initial slice. No Terrain3D plugin, editor sculpting, export artifacts, or plugin performance results are included. A separate adoption spike should exercise region edits, collision at region boundaries, exports with native libraries, and runtime memory in the target renderer. [Pinned release](https://github.com/TokisanGames/Terrain3D/releases/tag/v1.1.0-stable) · [Terrain3D data API](https://terrain3d.readthedocs.io/en/1.1/api/class_terrain3ddata.html)
