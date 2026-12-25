# Modular bow testing ground

Open `scenes/ranged/bow_testing_ground.tscn` and run it with **F6** in Godot. Aim with the mouse, hold left click to draw, and release to fire. **Escape** cancels, **R** resets the range, and **F3** toggles the nock, ArrowTip, aim line, final sweep and impact markers. The three dummies stand at approximately 5, 9 and 13 meters. A wall to the left tests blocked shots. The range has no player or skeleton dependency.

## Training Grounds in the main game

Run the main game with **F5**, follow the south trail to the Training Grounds, and step onto the green **Ranger** pad. The Training Bow mounts on the imported player rig’s left forearm attachment, with its grip positioned in the palm. The Ranger leaves the right hand empty. Hold **LMB** and release for the standalone bow's draw-dependent shot. **RMB** retains the Ranger charged shot and **1** retains multishot. Both fire the imported Wooden Arrow with the existing Ranger costs and attack tuning. Dodge and menu entry cancel a nocked draw. Changing class or leaving training clears the bow and its arrows. The pad keeps its existing temporary-loadout rules.

## Asset orientation and placement

The unmodified GLBs are under `assets/items/weapons/ranged/`. Both reusable scenes apply a single **+90° Y** rotation on their `Visual` node. Godot's Y stays up and the imported +X now points down gameplay -Z.

The bow adapter finds named attachments recursively below the imported scene, centers the gameplay pivot on **GripPoint**, and drives **Bow_Draw** on **BowString**. **Limb_Flex** on **BowBody** is optional and absent from the supplied export. The exported bow attachments sit beside the meshes under the imported GLB wrapper.

The arrow export calls its nocking origin **Arrow_Root** and places **ArrowTip** beside it. Both inherit the same correction through the imported scene as a whole. The adapter offsets the imported scene as a unit so the gameplay root coincides with the authored nock origin. The authored **ArrowRest** is 1.46 cm off the nock centerline. The nocked arrow aims through it, and launch uses that arrow gameplay root's -Z so the pose does not snap on release.

## Tuning

- `resources/ranged/training_bow.tres` exposes **Model**, **Ammunition**, **Full Draw Seconds** (1.0), **Release Seconds** (0.08 at full draw), **Recovery Seconds** (0.06), **Minimum/Maximum Speed** (12/40 m/s) and **Minimum/Maximum Damage** (4/12 HP).
- `resources/ranged/wooden_arrow.tres` exposes **Model**, **Nock Origin Name**, **Tip Name**, **Gravity** (9.81 m/s²), **Lifetime** (10 s), **Impact Lifetime** (1 s) and **Collision Mask** (World and Enemy). Put a damageable body's hurtbox on a layer included by the mask. An Area3D can forward damage itself or have a parent implementing `receive_hit(damage, knockback)`.

A partial shot uses its attained charge for both speed and damage and returns the string proportionally faster. The projectile sweeps the imported ArrowTip between consecutive physics transforms and stops its tip at contact. Impact commits before damage callbacks can run again. The prototype holds stopped arrows in world space, so they do not follow moving targets.

## Future character integration

Instance `scenes/ranged/bow.tscn`, assign data and a persistent **Projectile Container**, and assign **Firing Entity** so the shot ignores its collision objects. Drive `set_aim_target()`, `begin_draw()`, `update_draw(delta)`, `release()`, and `cancel_draw()` from the owning input or AI adapter. The controller stays independent of that adapter. When attaching to a hand socket, put the gameplay bow root at the grip and leave the authored orientation correction in the visual scene. Inventory, Energy, and ability accounting belong in the owning combat code. Ranger combat outside this training loadout retains its existing attack implementation.

Run `godot --headless --script tests/bow_smoke.gd` after import to exercise asset axes, charge, nock motion, release continuity, gravity, thin hurtbox collision, obstacle collision and duplicate damage prevention.

## Updated authoring exports

`resources/ranged/training_bow.tres` and `resources/ranged/wooden_arrow.tres` use the case-sensitive root files `res://TrainingBow.glb` and `res://WoodenArrow.glb`. The delivered GLBs both contain a complete bow-and-arrow assembly. **Embedded Arrow** and **Embedded Bow** select the appropriate geometry at runtime. With separate future exports, clear the respective option and retain the named markers. The new bow and arrow render with their authored materials and dimensions.

| Rest mesh bounds (Godot X × Y × Z, meters) | Previous | Updated |
| --- | --- | --- |
| Bow | 0.100 × 0.565 × 0.037 | 0.203 × 1.153 × 0.075 |
| Arrow | 0.370 × 0.007 × 0.010 | 0.756 × 0.014 × 0.020 |

`GripPoint` defines the bow pivot. `NockPoint` interpolates between `NockPoint_Rest` and `NockPoint_Drawn` with the `Bow_Draw` shape key. The shaft aligns through `ArrowRest`. The projectile wrapper aligns `Arrow_Root` to the nock and uses `ArrowTip` 0.753 m ahead of that origin as its swept collision point. The actual nocked node becomes the projectile, retaining its transform and authored scale. Both wrappers convert imported +X to gameplay −Z with +90° Y in their **Visual** child. Trail and hit effects remain in the projectile wrapper.
