# Feature parity

| System | 3D status |
| --- | --- |
| Fixed camera and collision | Implemented in 3D. Orthographic tracking, camera-relative ground movement, terrain snapping, mouse rays, world and prop collision, dodge, impulse and ray-based camera shortening. |
| Asset import | Implemented wrapper slots and documented Blender export. Actual final GLB and animated rigs are pending. |
| Health and Energy | Energy component reused from 2D. Health, damage and respawn adapted to the prototype. |
| HUD | Reused authored Health, Energy, journal icon and green 101-frame XP presentation. Discovery journal and controls are adapted. Fortune Slot and status UI remain planned. |
| Four class inputs | Adapted 3D prototype. Placeholder visuals, combat constants and simplified target responses. |
| Warrior specializations | Placeholder training-only profiles for displacement and Bastion shield rules. Separate mastery, Rhythm, skill points and full trees remain unported. |
| Combat feedback | Primitive 3D weapon motion, pulse, projectile and beam art. PVFX Foundry billboard and ground-plane adoption remains planned. |
| Greenmere and terrain | Implemented from scratch for 3D. Editable placeholder exterior, fixed road, streamed terrain, biome palettes, and collidable trees, stones and structures. |
| Persistent world | Versioned seed, cell ordering independence and stable shrines in the prototype. Continental map, dungeon/interior transitions, persistent looted containers, resource regrowth and encounter respawn beyond the training dummies are planned. |
| XP and discovery | Adapted basic XP curve, first Wayfarer cap and permanent discovery journal. The complete milestone gates and Adaptive Fortune remain unported. |
| NPCs and quests | The original checkout includes procedural NPC profiles, animal agents, dialogue and quest infrastructure. These have yet to be adapted. Merchant and tavern in the 3D scene are exterior placeholders. |
| Wisps | The original checkout includes placeholder art. Companion ownership, affinity, Bond, retrieval and 3D behavior remain planned. |
| Equipment, loot and economy | 2D data and behavior were reviewed for later migration. Inventory, equipment state, three denominations, Fateknot appraisal, bank and trader UI remain unported. |
| Training | Implemented debug-only physical class and Warrior specialization pads, targets and refill. Wisp and equipment controls remain planned. |
| Save and game clock | Versioned separate 3D slot, backup recovery and game-clock persistence implemented. Schema coverage grows with playable systems. 2D migration is planned. |

## Interface foundation

The themed 3D HUD uses live resource meters. A paused character screen shows the actual starter item and the live 3D loadout in an isolated preview. The themed journal presents persistent discoveries. General inventory stacks, Fortune, currency, status UI, quests and tracking await their gameplay sources. The shared visual wrapper supports body replacement, rigid attachment and validated compatible skin binding, with final Blender fits and appearance customization pending.

## Quest journal

Valedorn 3D has a hierarchical Chronicle, quest catalog, objective state, tracking, archive, pins and save integration. The debug-only catalog demonstrates all six categories. Production landmark discoveries remain field notes. Canonical quest authoring, dialogue hooks, and reward delivery remain pending.

The 3D Chronicle now has seven sections, per-fact disclosure, cross-links, a Legacy timeline and persistent player notes. Landmark visits and quest accomplishments feed live records. Bestiary progression, dungeon milestones, people, documents, prices and companion events have isolated demonstration data and recorder contracts.

The 3D prototype ports woodland coin and gemstone rates, physical denominations, automatic collection, inventory stacks and persistent one-time chest claims. Gear, Fateknots, tonics, and merchant and banking interfaces remain outside the current treasure fixture.
