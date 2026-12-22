# Valedorn 3D treasure

## Playtest

Open the 3D project in Godot and press **F5** in a debug build. Walk to the existing **Training grounds** south of the starting trail. Follow **Treasure testing** on the east side of the field near world X 11, Z 26. The **Woodland chest** is at X 11, Z 29. **All six treasures** is at X 11, Z 34. Six individually labeled samples sit just beyond the chests. Approach from the training field, press **E** to open a chest, then walk near the drops to collect. Press **I** to inspect the three balances and gemstone stacks. Press **Y** while in training to reset both chests, all samples and the practice inventory. Leaving training discards practice loot. Saving remains unavailable inside the field.

## Author a chest

Instance `res://scenes/loot/chest.tscn`. Set **Stable Id** to a unique and immutable world ID and **Loot Table** to a `ValLootTable3D` resource. Procedural placements should use their stable generator feature ID. Set **Opening Duration**, **Open Angle**, **Interaction Radius** and **Ejection Distance** on the chest. The opening plays a small optional particle burst through **Opening Effect**. **Opening Sound** accepts an AudioStream. There were no suitable existing treasure recordings in the 3D project.

Replace the `Visual` mesh children with the Blender model wrapper. Set **Visual Lid** to a separate rear-hinge Node3D whose local X axis rotates the lid. Set **Loot Spawn** to a Marker3D inside the chest and fit the StaticBody3D collider to the new mesh. Local +Z is the default spill direction. Retain the root script and stable ID to preserve saved state.

`res://scenes/loot/pickup.tscn` is common to all rewards. **Spin Speed**, **Hover Height**, **Bob Amplitude**, **Bob Period**, **Attraction Radius**, **Ejection Duration**, **Collection Duration**, **Collection Spin Speed**, **Collection Target** and **Final Scale** are pickup Inspector properties. Defaults are 120°/s idle, 0.15 m hover, 0.04 m bob over 1.5 s, 1.25 m attraction, 0.55 s ejection, 0.26 s attraction and 540°/s collection spin. The chest raycasts for reachable terrain and caches the landing offsets when materializing drops. Pickups use kinematic animation and suspend idle rendering outside 20 m. Each reward entry renders one model regardless of quantity.

Future enemies, gathering and dungeon sources can call `ValLootLedger3D.resolve(stable_source_id, rewards)` and instantiate the same pickup scene with matching source and index through `setup()`. The author of the source is responsible for defining a meaningful stable occurrence ID and reconstructing its pending pickups on streaming. The chest handles both for its own drops.

## Recovered 2D rules

Read-only references were `data/loot/woodland_chest.tres`, `data/economy/chest_treasure.tres`, `data/economy/treasures.tres`, `systems/economy/treasure_pool.gd`, `systems/economy/coins.gd`, and `systems/loot/{chance,loot_service,inventory,world_loot}.gd` in the original 2D checkout.

| Stage | Recovered rule |
| --- | --- |
| Ordinary woodland chest | Three guaranteed selection rolls. Weights are gear 5, currency 5, Healing Tonic 2. |
| Independent treasure pass | 3/7 chance. Neutral weights are currency 21, Ruby 7, Emerald 7, Sapphire 7. |
| Neutral gemstone frequency | Each gemstone is 1/14 per opened woodland chest, with a uniform quantity of 1–2. Any gemstone is 3/14 per chest. |
| Currency denomination | Bronze 4/7, Silver 2/7, Gold 1/7 after a currency outcome. |
| Currency quantity | Bronze 14–35, Silver 4–12, Gold 1–3, inclusive. These replace the old raw Gold entry quantity. |
| Culture | Human doubles the treasure-pass currency weight, Goblin quadruples Ruby, Dwarf quadruples Emerald. Standard demonstration uses the neutral table. |
| Woodland gear path | Gear selects a rarity, then has a 4/7 Fateknot chance and conditional 1/343 Perfect chance. The 3D prototype leaves gear and tonic results unfilled, with their original selection weights intact. |

Expected projected coin rewards per chest are 3 × 5/12 + (3/7 × 1/2) = 1.4643. The 3D table preserves the supported outcome probabilities. Exact 2D seed-to-chest equivalence is outside this port because equipment realization consumes additional 2D RNG draws. Regional and cultural weight overrides and separate quantity ranges are exposed in the table. The neutral standard chest uses the original woodland rate with no rich-cache modifier.

## Validation

`godot --headless --script tests/loot_smoke.gd` samples 70,000 chest openings and 70,000 independent denomination rolls. It validates distributions, exact quantities, chest opening and identity, all six visual wrappers, pickup attraction, full-bag rejection, exact denomination changes, persistence and training isolation.

| Outcome | Rewards in 70,000 chest trials | Quantity |
| --- | ---: | --- |
| Bronze | 58,453 | 14–35 |
| Silver | 29,508 | 4–12 |
| Gold | 14,694 | 1–3 |
| Ruby | 4,987 | 1–2 |
| Emerald | 5,035 | 1–2 |
| Sapphire | 4,996 | 1–2 |

The projected chests produced 117,673 rewards across 210,000 ordinary selections and 70,000 bonus attempts. Currency accounted for 102,655 reward entries and gems for 15,018. The standalone conditional test recorded 40,115 Bronze, 19,846 Silver and 10,039 Gold. The test logs the complete histogram and compares frequencies using a six-standard-deviation tolerance.
