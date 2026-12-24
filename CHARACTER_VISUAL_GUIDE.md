# Character visual guide

Open `scenes/player/character_visual.tscn`. This is the visual scene instanced by both the gameplay player and character preview. Assign a `ValCharacterAppearance3D` resource to **Visual → Appearance**. For the finished model, set **Body Model** on that shared resource to a Node3D wrapper around the imported GLB. Attach an AnimationPlayer in the wrapper and assign **Animation Player Path** relative to its root. Set **Animation Tree Path** when using gameplay animation states. The showcase plays the idle clip from the visual wrapper. No player controller is instantiated in the showcase.

Set **Race** and **Body Type** for the visual fitting rules, plus **Skeleton Path** relative to the wrapper. Supply the finished rig and compare the rest poses and bind transforms before locking proportions. **Equipment Sockets** maps slot names such as `main_hand` and `headpiece` to Marker3D or BoneAttachment3D paths in the wrapper. Preserve each GLB's originals and make adjustments in its Godot wrapper.

**Body Regions** maps names such as `torso`, `shins`, and `feet` to visible body sections. **Hair Path** references a render node that equipment may hide. Use **Base Garments** and **Racial Attachments** for separate resources. Region masks and hair visibility are recomputed when layers change. Skin tint is implemented for the shared placeholder. Eye color, hair style, head variations, facial values and imported model material targeting are authoring fields for future Blender integration. A character-creation UI and saved customization are pending.

## Current player model

The shared character scene instances `scenes/player/authored_body.tscn`, which uses the original `playermodel.glb`. `ModelBasis` faces the imported model forward and fits its 2.28 m rest height to the existing 1.8 m capsule. The left and right grip markers sit beneath forearm bone attachments and keep equipment at its authored world scale. Adjust their local transforms when adding animated grip poses. The model currently displays its authored T-pose. The main orthographic camera size is 12 in `scenes/core/game.tscn`.
