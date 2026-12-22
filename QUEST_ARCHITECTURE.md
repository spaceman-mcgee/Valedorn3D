# Quest architecture

`ValQuestState` in `scripts/quests/quest_state.gd` owns discovery, availability, objective counts, completion, selected narrative outcomes, tracking and journal pins. The HUD and Chronicle subscribe to its change signal. Existing landmark discoveries remain field notes. The world emits a `discover:<landmark_id>` event on a legitimate discovery. Future dialogue, combat and inventory integrations can send their own authored events.

## Definitions and runtime

The production catalog is `resources/quests/chronicle.tres`. Its three arrays contain category, storyline and quest resources. The scripts under `scripts/quests/` define those resources and the embedded objective type. `ValQuestCatalog.validate()` checks IDs and references, duplicate objectives, dependency and successor cycles, and reachable completion quests.

Call `discover_line(id)` or `discover(id)` from an authored interaction. Call `activate(id)` when the interaction accepts the quest. Discovery and activation each check their configured gates. `record_event(event_id, count)` advances matching visible objectives of active quests. `complete(id)` checks required objectives and completion flags. Use `record_outcome(id, result)` from the narrative action that actually commits a choice. Tracking decisions perform none of these actions.

Discovery, lifecycle, tracking, pins and branching are independent. Hidden objective text is gated by Reveal Flags. Write summaries, character names and locations for the moment they become visible. Reward text requires the authored Reward Reveal Flags and confers no gameplay reward. A line has an explicit ending through Completion Quests and/or Completion Flags.

## Tracking and saves

Individual tracking ends when its quest completes. Storyline tracking retains a chosen eligible branch, follows a single eligible successor, offers a choice among multiple successors, and waits when no successor is active. Story completion clears HUD tracking. Completed entries can be reviewed with the Completed filter.

`scripts/core/game.gd` saves stable quest IDs, objectives, outcomes, flags and tracking through the existing save writer. Journal preferences have their own section for selected entry, filter, expansions and list scroll. On load, unknown IDs are ignored and tracking is revalidated. Keep published IDs stable. Renaming an already released ID requires an explicit migration before restore. Old saves without the sections load with an empty Chronicle and retain existing landmark discoveries.

The debug demonstration uses a separate catalog and `user://chronicle_demo.cfg`. Quest rewards, a production dialogue bridge, repeatable quests, and canonical story content remain future authoring work.

Successful quest completion, storyline completion and recorded decisions emit `ValQuestState.accomplished`. The game projects these into Legacy using stable quest-linked identities. Restoring quest state preserves its history without replaying accomplishment events.
