# Combat guide

`scripts/combat/player_combat.gd` owns action commitment, active frames, recovery, per-class effects, and damage reception. `ValTargeting3D` filters melee and area impacts by elevation and line of sight. Player projectiles sweep between their previous and next location, stop at scenery or a target, and resolve once. An enemy uses a short visible windup and makes one damage attempt per completed attack. The ring, beam segments, and sword swing are visual feedback to the authoritative rules.

| Class | Left click | Right click | 1 |
| --- | --- | --- | --- |
| Warrior | Three-hit sword sequence | Charge and release a lunging slash | Whirlwind |
| Ranger | Arrow | Charged arrow | Three shots at −25°, 0°, +25° |
| Magister | Bolt | Charge and release an Energy-draining beam | Fireball |
| Hierophant | Ground-targeted spiritual damage | Radiance with restricted movement while charging | Area tendril attack |

Energy starts at 100. Regeneration uses 14/s in combat and 28/s out of combat, with a 0.5 s expenditure delay. Charging, guarding and sustained beam time suppress regeneration. Tune costs in `resources/classes/`, Warrior combo values and shield rules on **Player → Combat**, and movement on **Player**. Combat ranges and timing are in the prototype controller. Blade Dancer increases heavy displacement. Bastion uses the ported guard rules for frontal reduction, depletion and parry. Guarded strikes test a 120° cone with 70% damage reduction and the first timely parry restores Energy. The specialization pads are temporary profiles.

The walkable range is `scenes/testing/training.tscn`. In a debug build, use the class pads, Warrior profiles, two stationary dummies, and the telegraphed attacker. Press **R** to restore resources. To inspect aiming or terrain slopes, tweak **Camera → Pitch Degrees**, **Heading Degrees** and **Size**, then walk off the north road onto the rolling woodland. A dedicated animation and VFX preview interface, critical hit calculation, and specialization mastery have yet to be implemented.
