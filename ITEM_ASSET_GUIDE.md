# Loot item assets

The original GLBs remain byte-for-byte identical. Coins are in `assets/items/currency/` as `bronzepiece.glb`, `silverpiece.glb` and `goldpiece.glb`. Gems are in `assets/items/gemstones/` as `emerald.glb`, `ruby.glb` and `sapphire.glb`.

Create a `ValLootItem3D` resource under `resources/loot/`. Set **Id**, **Title**, **Description**, **Category**, **Stack Limit**, **Base Value** and optional **Rarity**. Assign a `ValLootVisual3D` resource to **Visual**. Set **Model**, **Orientation**, **Display Height**, **Model Scale**, **Center Offset**, **Ground Clearance**, **Spin Axis** and **Icon**. Add the resource to **Items** on `resources/loot/catalog.tres` and refer to the stable ID in the desired table's **Ordinary Weights**, **Treasure Weights** or **Guaranteed** entries. Set **Quantities** for random stack sizes.

Each wrapper measures the transformed mesh bounds, scales to presentation height and offsets that center to the spin pivot. Coins use 0.26 m display height and gems 0.34 m. Sapphire's authored mesh has its longest axis along local Y. Its exported node quaternion tilts that axis out of vertical. The wrapper applies the inverse quaternion `(-0.04852167, 0.05768266, 0.51062524, 0.85649312)` before centering. The source model and materials remain intact.

The icon files under `assets/items/icons/` are transparent 256×256 orthographic renders from the actual corrected models. After importing the models, run `godot --script tools/render_loot_icons.gd` with a graphical display to regenerate. Reimport the PNGs and set **Icon** on the visual resource. Inventory and receipts share the same texture. Fully metallic authored coin materials need environmental reflections. The gameplay scene and thumbnail tool provide reflection skies.
