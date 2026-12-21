# Equipment asset guide

Keep item statistics in the gameplay definition. Assign **Visual Definition** on a weapon when migrating from the existing **Equipped Model** field. The item ID stays stable. Use one visual wrapper scene per fit, with as many mesh children as needed.

Create a `ValEquipmentVisual3D` resource and set **Id**, **Slot**, **Model**, **Male Fit**, **Female Fit**, and **Fallback**. To place a helmet, set **Binding** to **Rigid**, set **Socket** to the authored `headpiece` socket, and adjust **Local Transform**. Choose **Covered Regions**, **Hide Hair**, **Allowed Races** and **Material Override** according to the model. Use an open or fallback fit if horns, tusks, or other racial parts require it.

For flexible clothing, export the garment with its original Skin and matching skeleton and select **Skinned**. The shared visual layer checks source and active skeleton names, ordering, hierarchy and bone rest transforms, then verifies each skin bind reference. It rebinds compatible meshes to the active Skeleton3D and removes the imported garment rig. Incompatible fits are skipped in presentation. Validate bind-pose geometry, mesh transforms, and deformation with the finished Blender assets before relying on a new garment. The current training fixture is rigid.

Assign the item's **Icon** to a 256 × 256 transparent PNG rendered from the GLB where possible. The existing 128 px starter sword icon is retained. The prototype includes all seven slot labels, with permanent gameplay equipping implemented for Main Hand. The debug cuirass exercises the same shared presentation path.
