# Weapon asset guide

The Warrior starts with the Traveler's Sword. The original asset is `assets/equipment/weapons/swords/startersword.glb`. Its wrapper is `scenes/equipment/weapons/starter_sword.tscn`, its item definition is `resources/equipment/starter_sword.tres`, and its temporary transparent icon is `assets/equipment/icons/starter_sword.png`. The icon is a 128 × 128 orthographic render of the actual model.

## Blender and import

1. Model in meters. Use the center of the handle as the object origin when authoring a new weapon. With Blender's glTF **+Y Up** export, make sure the intended grip and tip end up where you expect in Godot. For wrappers, the local blade convention is **−Z toward the tip** and **+Y up**.
2. Export selected objects using **File → Export → glTF 2.0 → glTF Binary (.glb)**. Include materials and textures if used. Use `assets/equipment/weapons/swords/` for swords. Other families can use sibling `axes/`, `bows/`, `staffs/` and `wands/` folders. Keep shields under `assets/equipment/shields/`, and UI render PNGs under `assets/equipment/icons/`.
3. Instance the imported GLB below **VisualRoot** in a weapon wrapper. In the Inspector, use **VisualRoot → Transform → Position, Rotation, Scale** to align it with **GripPoint** and keep that marker at the weapon root's origin. Put **BladeBase**, **BladeTip**, and **VFXOrigin** at the matching locations. These markers can serve future trails and effects.
4. Keep the GLB as a render-only child of the wrapper. Replacing or reimporting a GLB at the same path preserves the wrapper's transform and markers. Recheck its local axes and grip if the Blender export changes.

The submitted GLB has one mesh node with four material surfaces and no embedded textures. It imports at roughly 3.92 m tip to pommel with the blade toward +Y. The wrapper uses 0.30 uniform scale and a −90° X rotation to make it about 1.18 m long and point down −Z. A local −0.103 m Z offset puts the handle center on the socket. The original GLB bytes, materials and geometry were retained.

## Slot and item configuration

Create a `ValWeaponDefinition3D` resource or duplicate the starter definition. Set **Id**, **Display Name**, **Description**, **Weapon Type**, **Rarity**, **Compatible Classes**, **Equipped Model** and **Icon**. The weapon category is non-stackable. Use **Grip Transform** for an item-specific mounting adjustment. Adjust **Base Damage**, **Attack Reach**, and **Attack Speed Multiplier** to tune the light attack. The starter values are 12, 2 m, and 1.0, matching the existing Warrior baseline. Critical, animation profile and trail fields are reserved for their respective runtime consumers.

Add the definition to **Player → Equipment → Available Weapons** in `scenes/player/player.tscn`. To make it a default, assign **Starting Weapon** on the appropriate class resource in `resources/classes/`. The equipment component tracks one main-hand selection by item ID. Inventory ownership, loot registration, off-hand equipping and item picking UI are future integrations.

The placeholder socket is **Player → Visual → MainHand**. A finished rig can expose a BoneAttachment3D inside the imported character wrapper. Assign its path on **Player → Visual → Equipment Socket Path**. For future shields, author a separate off-hand BoneAttachment3D on that rig. At runtime, inspect the **WeaponMount** child of the active main-hand socket. Combat uses its own hit detection and can still be exercised with the sword stowed for visual comparison.

## Playtest and icons

Press **F5** and aim the Warrior with the mouse. Walk south from Greenmere into training. While using the Warrior, Blade Dancer, or Bastion pad, press **T** to stow or equip the sword. Test the three-hit light sequence with left clicks, hold and release right click for Warrior or Blade Dancer heavy attacks, press **1** for Whirlwind and **Space** for dodge. Bastion keeps its guard and parry behavior on right click. Leaving training restores the outside loadout.

To render a replacement icon in Blender, frame the actual model with an orthographic camera against a transparent film, light the blade and handle, and export a square RGBA PNG at 128 × 128 pixels. Assign it to the item's **Icon** property.

For small weapons at gameplay zoom, use presentation-only outlines or replacement render geometry and preserve the grip and swept tip markers. See [COMBAT_VFX_GUIDE.md](COMBAT_VFX_GUIDE.md) for the bow and arrow Inspector properties.

## Animated player grips

Use **Grip Socket** on weapon definitions to select `Grip.R` (sword or wand) or `Grip.L` (bow or shield). Custom sockets can be added to the appearance resource's **Equipment Sockets** map once there is an authored marker. Both gameplay and the inventory use the same mounted visual. The current hierarchy is:

- `ModelBasis/RightHand/Grip.R/WeaponMount/StarterSword`
- `ModelBasis/LeftHand/Grip.L/Bow/Visual/TrainingBow`
- The drawn arrow follows `NockPoint` and moves into the world projectile container on release.

The starter sword's **Grip Transform** in `resources/equipment/starter_sword.tres` applies a temporary −90° X rotation with zero translation. The current sword wrapper keeps its existing local asset adjustment. The Blender sword can replace this temporary rotation once it matches the standardized grip axes.

Use **Grip Rotation Degrees** and **Grip Position** in `resources/ranged/training_bow.tres` to adjust the resting bow relative to the hand socket. It uses −90° Y at rest to cancel the visual child's +90° Y projectile-axis conversion, preserving the imported grip orientation. The bow tracks the target during draw/release while keeping its handle on the socket. Press **F8** in debug gameplay for RGB axes at both hand sockets, mounted weapon, nock, arrow tip and latest shot spawn.
