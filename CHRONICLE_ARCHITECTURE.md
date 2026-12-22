# Chronicle architecture

`scripts/chronicle/recorder.gd` is a save-scoped projection of authoritative gameplay. Its `record(kind, ref, occurrence, data, stamp)` method validates the event family, updates the matching record and emits `changed(section)`. A reference uses `Section:stable_id`, for example `People:tamsin`. Quest references use `Quests:l:<storyline_id>` or `Quests:q:<quest_id>`. The UI resolves a link only when its target is known. Ordinary record updates do not write Legacy entries.

World identity combines the geography version and world seed. Use the authored structure ID for fixed discoveries and the deterministic feature ID for procedural structures. Within that world use a persistent entity and encounter identity for recurring observations. Traversal, opening the journal and save restoration do not themselves generate combat encounters. The authoritative sender must reuse the same occurrence ID on retries. A defeat and an encounter can share the same occurrence ID because deduplication also includes the event kind. Each save retains the occurrence keys used by its knowledge records.

## Gameplay and authoring boundaries

The production game records landmark discovery and deliberate revisits, plus legitimate quest completion, storyline completion and committed outcomes. Training combat is excluded. The current 3D branch has training targets and landmarks, with no production NPC dialogue, authored dungeons, companion progression, merchant pricing or field creature spawns wired to the recorder. The demonstration exercises those input contracts using the same recorder.

| Section | Supported event kinds |
| --- | --- |
| Discoveries | discover, visit, checkpoint, conquer, price |
| Bestiary | encounter, defeat, fact |
| People | introduce, visit, fact, relationship |
| Lore | learn, read, fact |
| Legacy | milestone |

Definition-only facts remain private until an exact fact event or an encounter threshold reveals them. Snapshot passages preserve original wording, source and date. Timeline events require a deliberate milestone call or an authoritative quest transition. A recorded manuscript does not add an inventory item. A recorded title does not award a title. Price observations describe historical transactions in their original denominations.

The nested knowledge schema version is 1 in the existing `user://adventure.cfg`. Older landmark saves migrate with an unknown discovery date. Old quests remain in their existing archive. The game does not infer missing historical milestones. Runtime clocks use elapsed world days and format Day and time. Notes are plain text and live with the character save. The demo uses separate world scope and files. Selected entries, group folds and filters are saved separately from records. The Chronicle starts on Quests.

The seven-section UI is built by `scripts/ui/chronicle_root.gd` within `scripts/ui/adventure_menu.gd`. Quest rendering remains in `scripts/ui/chronicle_view.gd`. Knowledge lists render up to 120 rows at a time with a Show more action. Portraits use static Godot textures. Map actions, animated creature or NPC previews, dedicated seasonal dates and automatic journal flush to disk remain extension points.
