# Character animation guide

## Playtesting

Open the 3D project and press **F5**. The player starts with the starter sword. Walk with **WASD** and release movement to return to the idle for the weapon in hand. Press **I** to inspect the animated character or unequip the sword. In the training grounds south of the starting trail, walk onto the **Ranger** pad to equip the Training Bow. **T** stows or redraws the training weapon. Hold and release **left mouse** to test bow draw and release. Press **F8** in a debug build to show the active clip, requested state, movement speed, playback speed, blend, weapon and socket.

## Import and rig

The active body wrapper is `res://scenes/player/authored_body.tscn`. It instances `res://playermodel.glb` under `ModelBasis/Imported` with the existing presentation scale and facing. The wrapper copies the four named clips from `res://playeranimations.glb` into a single AnimationPlayer on the current body. The new export has a single skinned humanoid and matches the previous export's 49 joint names, hierarchy and rest transforms. The player collision capsule stays on `res://scenes/player/player.tscn`. Movement is driven by the character controller. Keep future locomotion clips in place and preserve the authored pelvis motion.

| Logical key | Imported clip | Use |
| --- | --- | --- |
| `idle` | `idle_empty` | Empty hands, including the current Magister and Hierophant fallback |
| `idle_sword` | `idle_warrior` | Stationary with the one-handed sword |
| `idle_bow` | `idle_ranger` | Stationary with the Training Bow |
| `walk` | `walking_empty` | Ground locomotion with any loadout |

The four clips loop. Real horizontal movement after collision resolution selects walking. In `res://scenes/player/character_visual.tscn`, select the root to edit **Animation Player Path**, **Clips**, **Locomotion Blend** (0.12 s), **Idle Blend** (0.16 s), **Walking Playback Speed** (4.0× in the scene) and **Movement Threshold** (0.12 m/s). The lower stopping threshold prevents flicker. The inventory shares the rig and idle selection in its isolated view and suppresses imported gameplay-related tracks.

## Adding clips

Export the updated skinned character with the same armature and named actions, reimport it, then verify each clip and its bone track paths in Godot. Set **Animation Source** and **Animation Names** on the authored body wrapper, then update **Clips** to map replacement names or add existing action keys such as `dodge`, `attack`, `charge`, `shield_hold` and `channel`. A wrapper may instead provide an **Animation Tree Path** for authored state-machine transitions. Keep combat timing in the combat controller and test action poses against its hit and release frames.

`ModelBasis/RightHand/Grip.R` follows `forearm.r` and holds the sword. `ModelBasis/LeftHand/Grip.L` follows `forearm.l` and holds the bow. To refine grip, adjust the item's **Grip Transform**. The body wrapper derives each animated socket from its imported rest marker. The bow and nocked arrow inherit the left grip and their existing weapon wrapper orientation.

Weapon-specific walking, character draw/release, dodge, shield and attack clips are pending. Walking uses the empty-hand pose while weapons stay attached. The bow's existing shape-key animation and sword swing presentation supply combat feedback in the meantime.
