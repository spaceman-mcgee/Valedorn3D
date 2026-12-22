# The Adventurer’s Chronicle

Open `project.godot` in Godot and press F5. Press J for the regular Chronicle. In a debug build press F7 to open the six-category demonstration from anywhere. The training grounds also mark the shortcut. Press Escape to see the tracked quest in the HUD, J to reopen the journal, and F7 again to leave demonstration mode.

Click a chevron to expand a category or storyline. Click a storyline title for its summary or a quest title for its details. Use Go to tracked to open the current entry and its parents. Use Legend for the status symbols. The Completed filter preserves the discovered history. Pin a quest to include it under Tracked and Pinned without changing the HUD.

Use **Test controls** in the demonstration to reveal and activate quests, advance objectives, complete quests, open successor branches, release conditions, end a storyline, and save or reload an isolated fixture. To see a branch choice, untrack Whispers in the Greenfold, select The Mother of Magic, and choose Track storyline. Tracking either active branch leaves the other available.

## Author a storyline in Godot

1. Open `resources/quests/chronicle.tres` in the Inspector. For a new category, add a `ValQuestCategory` to **Categories**. Set **Id**, **Title**, **Icon**, **Accent** and **Order**. The shipped category IDs are `main`, `side`, `class`, `regional`, `profession` and `companion`.
2. Add a `ValStoryline` to **Storylines**. Give it a stable **Id**, set **Category Id** and enter the **Title**, **Summary** and optional **Characters**. Use **Discovery Flags** when the player must learn something before finding the story. Set **Completion Quests** or **Completion Flags** to define its actual ending.
3. Add a `ValQuestDefinition` to **Quests**. Set **Id**, **Storyline Id**, **Title** and **Description**. Set **Order** for display. Add known **Locations** and **Characters** only when appropriate for the quest’s reveal.
4. Add a `ValQuestObjective` to **Objectives** for each objective. Set **Id**, **Title**, **Event Id** and **Target**. A target of 7 displays count progress. Use **Reveal Flags** for a later objective and clear **Required** for an optional objective.
5. Add another quest ID under **Prerequisites** to require its completion before activation. Each entry in this array must be satisfied.
6. Add two quest IDs to a quest’s **Successors** to describe a fork. The actual story interaction can activate either or both branches when eligible.
7. For a converging quest, point each branch’s **Successors** to the shared quest, then list both branch IDs in the shared quest’s **Any Prerequisite** field. Use **Prerequisites** instead if both branches must be completed.
8. For a class story use category `class` and set **Class Id** or **Specialization Id** on the storyline. The demo exercises these gates. Wire specialization context to the current character when canonical content needs it.
9. For a profession story use category `profession` and set **Profession Id**. Use authored **Discovery Flags** for eligibility. The association does not introduce a profession system.
10. For a Wisp story use category `companion` and set **Companion Id**. Set the appropriate discovery flag from the future companion interaction. Keep a companion secret out of the visible summary until that interaction has occurred.

Add the actual state calls from the authored world or dialogue interaction using [QUEST_ARCHITECTURE.md](QUEST_ARCHITECTURE.md). For examples inspect `resources/quests/chronicle_demo.tres`. Keep prototypes in that isolated catalog until approved for production.

## Files

- `scripts/ui/chronicle_view.gd` renders the journal inside `scripts/ui/adventure_menu.gd`.
- `scripts/ui/chronicle_icons.gd` and `assets/ui/chronicle/` supply the reusable SVG icons.
- `scripts/core/hud.gd` renders primary tracking in the upper-right.
- `tests/chronicle_smoke.gd` covers quest state, UI navigation and persistence.

## Seven-section Chronicle

Press J for Quests, Discoveries, Bestiary, People, Lore, Legacy and Notes. Select a known entry to read it. Legacy’s **Timeline** shows the adventure in world-time order. In Notes, choose **New note**, enter a title and text, optionally tag and pin it, and attach a known entry. Edits are retained when leaving the editor. Close the menu and press F6 to persist the ordinary adventure, then F9 to reload it.

From F5 in a debug build, press F7. The existing quest fixtures open first. Select any other section and choose **Recording controls**. Select an event and press **Record**. Use **Save demo**, **Load demo** and **Reset** for the isolated knowledge fixture. Quests retains its separate Test controls. F7 exits the demonstration. See [CHRONICLE_CONTENT_GUIDE.md](CHRONICLE_CONTENT_GUIDE.md) for registering new content.
