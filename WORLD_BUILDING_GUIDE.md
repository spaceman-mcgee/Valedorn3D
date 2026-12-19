# World building guide

Open `scenes/settlements/greenmere.tscn` to move or replace cottages and markers. The tavern and shop have exterior shells. Door, market, logging yard and north road markers are authored anchors for future interaction placement. To add a modular building, create a wrapper from the exported GLB, set a static collision hull, and place that wrapper in Greenmere. Test the route around the complete footprint from camera height.

## Ground and streaming

The first surface is a finite 192 m × 192 m test world, with 24 m chunks, 2 m default vertex spacing (1 m and 3 m are supported), and the default seed 42017. Public Inspector properties on **World** include **Seed Value**, **Preload Distance**, **Backend** and **Biomes**. Player speed is 4.6 m/s at the initial balance. The streamer builds a square around the player, keeps a one-cell unload margin, and removes old chunk nodes. It loads collision before nearby chunks are entered. Border stone blocks bound the prototype.

For terrain shaping in this backend, edit `scripts/world/geography.gd` and run F5. **ROAD** is the authored X/Z polyline. `protected()` guards the road, settlement footprint and arena. Add logical flattening in `height_at()` for new building plots and update `protected()` before placing props. Colors blend to dirt on the road and gravel in the square. There is no terrain sculpt brush in the mesh backend.

Three biome definitions live in `resources/world/`. Duplicate a `.tres`, assign its ID, **Ground Color**, **Roughness**, **Vegetation Count**, **Minimum Spacing**, and **Maximum Prop Slope**, register it in **World → Biomes**, and map the region to the corresponding array index in `biome_index()`. Adjust terrain shaping in `height_at()`. Grassland, Greenfold and rocky terrain are the current palettes and prop rules.

To add a handmade tree, wrap a GLB in a Node3D scene with narrow trunk collision, set its origin to the trunk base, and place it in the settlement. To use it for wilderness, replace the tree assembly in `ValWorld3D._place_props()` with a shared PackedScene and evaluate instance count before increasing density. The current trees use shared logic with individual placeholder meshes. Large-scale instancing is future work.

## Structures

`scenes/structures/woodland_shrine.tscn` wraps the placeholder shrine. In **World → Landmarks**, add a Marker3D using `scripts/world/structure.gd`, assign **Stable Id**, **Title**, **Scene**, and **Policy**. The Greenmere Wayshrine uses this approach. The wilderness placement pass makes one independent seeded 1/7 attempt per eligible northern chunk. It checks terrain, slope, biome and road distance. Successful placements have stable IDs based on coordinates. Structures regenerate from the same seed and version and discoveries persist in the save. Conditional and guaranteed policy values are available for authored registration. Linked mysteries, footprints across chunks, and quest-driven placement remain to be wired.

## Terrain3D evaluation

The candidate is **Terrain3D 1.1.0-stable**, MIT licensed. The release lists Godot 4.5–4.8+ and its platform documentation lists Compatibility support. Its native plugin provides region height/control maps, runtime data APIs, sculpting tools, and terrain collision. Application-owned structure IDs, save/version rules, preload distances, and world streaming would still live outside Terrain3D. This project uses the portable mesh backend for the initial slice. No Terrain3D plugin, editor sculpting, export artifacts, or plugin performance results are included. A separate adoption spike should exercise region edits, collision at region boundaries, exports with native libraries, and runtime memory in the target renderer. [Pinned release](https://github.com/TokisanGames/Terrain3D/releases/tag/v1.1.0-stable) · [Terrain3D data API](https://terrain3d.readthedocs.io/en/1.1/api/class_terrain3ddata.html)

## Terrain art benchmark

Open `scenes/testing/terrain_benchmark.tscn` and run the current scene with **F6**. It starts on flat grassland. Follow the winding dirt road north (roughly **W+D** with the default camera) through the rolling hills and cottage plot, down alongside the forest slope and cave, then through the gap between the ridges. This scene has its own height sampler, protected stamps, and no discovery or save writes.

| Live control | Effect |
| --- | --- |
| WASD / Space | Walk / dodge |
| 1 / 2 / 3 | Rebuild at 1 / 2 / 3 meters between vertices |
| F | Swap flat and smooth normals |
| C | Toggle subtle seeded color variation |
| V | Compare the two matte roughness settings |
| Minus / Equals | Lower / raise elevation amplitude |
| Left / right bracket | Zoom in / out |
| R | Return to the trailhead |

The project uses the **2 m flat** preset. One meter follows the height profile more closely. Three meters makes facets larger and softens smaller road bends. Each interval divides the 24 m chunk width and the mesh uses one global grid. Smooth normals sample both sides of an edge. The renderer, collider and prop placement use the same triangle planes.

### Inspector controls and authoring

1. Select **World → Terrain Style**. Set **Vertex Spacing**, **Flat Shading**, **Color Variation**, and **Roughness**. Under **Palette**, tune **Temperate Grass**, **Forest Ground**, **Dirt**, **Gravel**, **Bedrock**, **Mountain Stone**, **Mud**, **Sand**, and **Snow**. Slope, elevation and seeded moisture inform the blend. The road and plaza masks take priority over the natural material blend.
2. For a handmade plot or landmark, add or duplicate a `ValTerrainStamp3D` resource in **World → Terrain Stamps**. **Center** is world X/Z, and **Radius** sets the two ellipse radii in meters. Raise **Feather** to widen the edge blend. Enable **Flatten** and set **Elevation** for a pad or local sculpt. Enable **Paint** and choose **Color** to override its material color. **Protect Props** keeps generated vegetation and rocks out of that footprint. Later stamps paint over earlier ones. Run the scene to preview edits.
3. For larger forms and road alignment, edit the height sampler referenced by **World → Geography Script**. The benchmark uses `scripts/world/benchmark_geography.gd`. The game uses `scripts/world/geography.gd`. **Elevation Amplitude** multiplies natural terrain before authored flattening. Keep required paths clear and validate traversal with the intended spacing.
4. For an authored rock, cliff, arch, bridge, or cave, add a Blender GLB wrapper with its own simplified collision as appropriate. Keep waterline, bridge decks and entrance pads in the authored layer. Match the ground with a terrain stamp or reference `terrain.surface_height(map, point)` when generating a placement. The sample cave is an exterior landmark.
5. Select **Camera** to tune **Pitch Degrees**, **Heading Degrees**, orthographic **Size**, **Follow Speed**, and **Resolve Obstructions**. Select **Environment** or **Sun** to tune fog, ambient light and shadows. The benchmark defaults to 55° pitch, 45° heading, and an 18 m orthographic size.

The shared shader is `shaders/terrain.gdshader`. **Surface Overrides → Tint**, **Wetness**, and **Snow Cover** are manual parameters. Wetness darkens the ground while keeping a matte finish. Snow coverage favors upward-facing slopes. No calendar logic changes these parameters. The mesh backend offers Inspector-based sculpt and color stamps rather than brush editing. Walking navigation is available through physical collision. NavigationMesh baking and the cave interior are outside this benchmark.

### Terrain3D flat normals comparison

The pinned Terrain3D 1.1.0-stable main shader and its included **Lightweight** and **Minimum** shader examples all declare `flat_terrain_normals`. The setting derives a face normal from screen-space position gradients, while terrain detail and collision follow the heightmap spacing. In a Terrain3D evaluation project, enable **Flat Terrain Normals** in the terrain material’s shader parameters. For textured experiments, the documented nearest texture filter and a low UV scale give a coarser appearance. Terrain3D remains a viable authoring option. The benchmark uses the existing SurfaceTool backend so tessellation, tint, exact face collision and streamed placement can be compared together. Terrain3D was inspected at source level and was not installed for an in-engine A/B test. [Terrain3D main shader](https://github.com/TokisanGames/Terrain3D/blob/v1.1.0-stable/src/shaders/main.glsl) · [Included shader examples](https://github.com/TokisanGames/Terrain3D/tree/v1.1.0-stable/project/addons/terrain_3d/extras/shaders)
