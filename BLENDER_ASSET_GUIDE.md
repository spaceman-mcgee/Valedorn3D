# Blender asset guide

1. Model in meters. Set Unit System to Metric and Unit Scale to 1.0. Use about 1.8 m for a humanoid. Place ground-contact origins at the feet or base. Use a deliberate grip origin for weapons.
2. Apply object rotation and scale with **Object → Apply → Rotation & Scale** before rigging or export. In Godot, use +Y up and -Z forward. Verify orientation with an asymmetric marker in the wrapper scene. Name meshes and materials consistently, such as `greenmere_oak_large` and `wood_bark_warm`.
3. In Blender use **File → Export → glTF 2.0** and choose **glTF Binary (.glb)**. Use **Selected Objects** for the intended asset. Keep **+Y Up**, include materials, and enable **Animations** for rigged assets. Keep source .blend files in a separate authoring directory or repository. The Godot runtime reads GLB directly.
4. Put GLBs under `assets/environment/vegetation/`, `assets/environment/architecture/`, `assets/characters/`, or `assets/equipment/` as appropriate. Import the project, instance the GLB in a Godot wrapper scene, and edit the wrapper to set scale, collisions and attachment points.
5. Test replacements before removing a placeholder. Keep collision shapes or a separate low-detail static collision mesh in the wrapper so a GLB reimport leaves physics properties intact. Put reusable material overrides on wrapper MeshInstance3D nodes, or use the imported scene's Advanced Import material remap for an externally saved `.tres`. Prefer a few rough, opaque materials shared across related models.
6. Keep an optional lower-detail mesh for large objects as an authoring convention. Runtime distance/LOD policy for imported GLBs is still planned.

For characters, assign the wrapper scene on **Player → Visual → Body Model** and follow the [animation guide](CHARACTER_ANIMATION_GUIDE.md). Test buildings inside `scenes/settlements/greenmere.tscn`, and keep the authored roadside and building mask aligned with the new footprint.

See the [weapon asset guide](WEAPON_ASSET_GUIDE.md) for grip alignment, weapon definitions and icon rendering.

For the shared body wrapper used by gameplay and inventory, see [Character visual guide](CHARACTER_VISUAL_GUIDE.md). For rigid fits, skin binding, masking, and icons, see [Equipment asset guide](EQUIPMENT_ASSET_GUIDE.md).

For treasure models, use [ITEM_ASSET_GUIDE.md](ITEM_ASSET_GUIDE.md). To replace the placeholder chest mesh and hinge, follow [LOOT_SYSTEM_GUIDE.md](LOOT_SYSTEM_GUIDE.md).

Keep the source weapons at their authored dimensions. Apply stylized readability adjustments in Godot wrapper scenes. The [Combat VFX guide](COMBAT_VFX_GUIDE.md) documents the arrow tip and optional render layers.

## Exporting handheld equipment

Place `Grip.L` and `Grip.R` at the intended weapon pivot in the player rest pose. Keep their authored orientations in `playermodel.glb`; Godot sanitizes the imported names to `Grip_L` and `Grip_R`. The current authored +90° X orientation is already present after import. The Godot body wrapper binds those transforms to the corresponding forearm bones and preserves equipment meter scale independently of the character's display fit.

For bows and arrows use Blender +X forward and +Z up, with standard glTF Y-up export. Keep `GripPoint`, `BowString` with `Bow_Draw`, `ArrowRest`, the named nock markers, `Arrow_Root` and `ArrowTip` as described in [the bow guide](BOW_SYSTEM_GUIDE.md). Keep the filenames and skeleton rest pose compatible when replacing files. If you change the rig, re-export matching animation clips and validate track paths before testing attachments. See [the weapon guide](WEAPON_ASSET_GUIDE.md) for Inspector offsets and the F8 grip overlay.
