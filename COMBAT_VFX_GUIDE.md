# Combat presentation

The rendered practice bow and arrows use separate presentation geometry. `scenes/ranged/bow.tscn` exposes **Limb Overlay** and **String Overlay**, backed by the adjustable **Width M** and **Ink** uniforms in `resources/presentation/*_outline.tres`. The overlays follow imported mesh deformation, including **Bow_Draw**. Set either overlay slot empty to inspect the untouched imported surfaces.

`scenes/ranged/arrow.tscn` exposes **Readability Model**, **Authored Material Override**, **Trail Style** and **Impact Style**. The supplied readability scene uses an opaque 18 mm shaft, a faceted head and ivory fletching. It is present both while nocked and in flight. Its forward extent is fitted to the imported tip. Use a separate mesh without physics for replacement visuals and leave the material override empty to retain imported materials. The stock arrow mesh is about 4 mm thick vertically, equivalent to approximately 0.18 pixels at 540p and camera size 12 before projection losses. The extra visual surfaces have no collision, and the imported **ArrowTip** still determines the ray.

## Trails and impacts

**Trail Style** accepts `ValTrailStyle3D`. **Color**, **Width**, **Duration** and **Opacity** on `resources/presentation/arrow_trail.tres` control the pale ivory streak. The initial 0.032 m width projects to about 2.9 pixels at 1080p with camera size 12. The trail lasts up to 0.11 seconds and a full draw raises its opacity by up to 25%. It depth-tests against world geometry, uses one billboard MultiMesh per arrow, and reuses a fixed 20-point buffer. On hit or expiry it disappears with the flight state.

**Impact Style** accepts `ValImpactStyle3D`. Assign **Terrain Effect**, **Target Effect**, optional **Sound** and **Cleanup Seconds**. The defaults are small dust and target motes. Leave Sound empty for silent playback. Effect scenes begin emitting when instanced. They receive surface orientation and clean up independently without affecting a hit's damage or timing.

For a future sword, sample its animated tip into `ValMotionTrail3D` during an active swing. For casts, attach an optional effect scene to the visual caster socket and emit from the action's presentation signal. An impact profile can also carry magical emissive or ground effects. These are authoring interfaces. This pass enables them for the modular arrow and adds no new combat abilities.

Run the visual benchmark with **F6** to vary trail width and duration. Press **F4** to hide its tuning panel and use the Ranger controls to shoot. For isolated testing open `scenes/ranged/bow_testing_ground.tscn`. Legacy Ranger effects outside the modular training loadout use their existing presentation.
