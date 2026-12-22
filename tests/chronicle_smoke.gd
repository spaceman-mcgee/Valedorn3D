extends SceneTree

var errors: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(valid: bool, note: String) -> void:
	if not valid:
		errors.append(note)

func finish(state: ValQuestState, id: String) -> void:
	for objective in state.known_objectives(id):
		state.advance(id, objective.id, objective.target)
	check(state.complete(id), "Could not complete " + id)

func run() -> void:
	var state := ValChronicleDemo.create()
	check(state.catalog.validate().is_empty() and state.categories.size() == 6, "Six valid category definitions")
	check(state.hud_quest() == "greenfold_whispers", "Initial tracking")
	check(state.known_objectives("greenfold_whispers").size() == 2 and not state.meets(state.quests.greenfold_whispers.reward_reveal_flags), "Hidden objectives and rewards remain concealed")
	check(not state.discover("lost_testament") and not state.progress.has("rhythm"), "Undiscovered quests remain concealed")
	state.toggle_pin("tools")
	check(state.hud_quest() == "greenfold_whispers" and state.pins.has("tools"), "Pins separate from tracking")
	state.untrack()
	check(state.hud_quest().is_empty() and state.lifecycle("greenfold_whispers") == ValQuestState.ACTIVE, "Untracking leaves progression")
	check(state.track_line("alder") and state.hud_quest() == "timberline", "Line tracks the only active quest")
	finish(state, "timberline")
	check(state.mode == "line" and state.hud_quest().is_empty(), "Waiting state with no active successor")
	for id in ["camp", "ruins", "alder_return"]:
		state.discover(id)
	check(not state.activate("alder_return"), "Convergence gated")
	check(state.activate_many(["camp", "ruins"]) == 2 and state.candidates().size() == 2 and state.hud_quest().is_empty(), "Parallel successors require a choice")
	check(state.choose_branch("ruins") and state.lifecycle("camp") == ValQuestState.ACTIVE, "Branch selection leaves parallel quest active")
	var restored := ValChronicleDemo.create()
	restored.restore(state.snapshot())
	check(restored.hud_quest() == "ruins" and restored.mode == "line" and restored.pins.has("tools"), "Tracking round trip")
	finish(state, "ruins")
	check(state.activate("alder_return") and state.hud_quest() == "alder_return", "Eligible convergence follows automatically")
	finish(state, "alder_return")
	check(state.completed_lines.has("alder") and state.mode.is_empty() and state.known_quests("alder").has("promise"), "Authored ending clears tracking but keeps history")
	check(state.discover("ranger_lesson") and not state.activate("ranger_lesson"), "Wrong class gated")
	state.context.class_id = "ranger"
	check(state.activate("ranger_lesson"), "Matching class activates")
	state.track_quest("ranger_lesson")
	finish(state, "ranger_lesson")
	check(state.mode.is_empty(), "Individually tracked completion clears HUD")
	change_scene_to_file("res://scenes/core/game.tscn")
	await scene_changed
	var game := current_scene
	var hud: ValHud3D = game.ui
	hud._start_demo()
	await process_frame
	var panel := hud.menu.journal
	check(panel.heading != null and panel.heading.text == "Whispers in the Greenfold", "Fixture selection")
	var rows := panel.tree.get_child_count()
	panel._toggle("c:main")
	check(panel.tree.get_child_count() < rows and panel.heading.text == "Whispers in the Greenfold" and hud.tracker.visible, "Collapsed parent preserves selection and HUD")
	panel._toggle("c:main")
	panel._select("l:mother")
	check(panel.heading.text == "The Mother of Magic" and hud.demo_state.hud_quest() == "greenfold_whispers", "Story selection independent of tracking")
	panel.set_expansion(true)
	var full := panel.tree.get_child_count()
	panel.set_expansion(false)
	check(full > panel.tree.get_child_count() and panel.tree.get_child_count() == 6, "All six categories can expand and collapse")
	var clean := ValJournalPreferences.sanitize({"selected": "q:rhythm", "filter": 99, "expanded": {"c:side": true, "l:missing": true}}, hud.demo_state, {})
	check(clean.selected.is_empty() and clean.filter == 3 and clean.expanded.size() == 1, "Saved view preferences reject stale IDs")
	for resolution in [Vector2i(1280, 720), Vector2i(1920,1080), Vector2i(2560,1440), Vector2i(3840,2160), Vector2i(2560,1080)]:
		root.size = resolution
		await process_frame
		check(panel.size.x >= panel.get_minimum_size().x, "Responsive Chronicle layout")
	hud.close_menu()
	var path := "user://chronicle_smoke_character.cfg"
	check(game.save_game(path) == OK and ValSave3D.read(path).quests.progress.is_empty(), "Demo never writes into a normal save")
	hud._end_demo()
	check(game.load_game(path) and game.quests.progress.is_empty() and not hud.tracker.visible, "Normal load stays isolated")
	for error in errors:
		push_error(error)
	if errors.is_empty():
		print("PASS Chronicle. Hierarchy, all categories, tracking, branching, waiting, endings, spoiler gates, layouts, and isolated persistence.")
	quit(0 if errors.is_empty() else 1)
