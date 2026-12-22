extends SceneTree

var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)

func run() -> void:
	var demo := ValKnowledgeDemo.new()
	var recorder := demo.recorder
	var ref := "Bestiary:thornling"
	check(recorder.records[ref].encounters == 7 and recorder.records[ref].facts.has("habitat"), "Threshold was not applied")
	check(not recorder.records[ref].facts.has("weakness"), "Concealed fact was disclosed")
	check(demo.trigger(9) and demo.trigger(10) and recorder.records[ref].facts.has("research"), "Document failed to unlock research")
	check(not demo.trigger(10), "Duplicate reading accepted")
	check(recorder.record("defeat", ref, "test-defeat") and not recorder.record("defeat", ref, "test-defeat"), "Duplicate defeat counted")
	var first: float = recorder.records["Discoveries:greenmere"].first
	demo.trigger(20)
	demo.trigger(1)
	check(recorder.records["Discoveries:greenmere"].first == first and recorder.records["Discoveries:greenmere"].last == demo.elapsed, "Revisit changed discovery date")
	check(not ValChronicleRecorder.new("wrong world", func(): return 0.0).restore(recorder.snapshot()), "Cross-world record accepted")
	change_scene_to_file("res://scenes/core/game.tscn")
	await scene_changed
	var game := current_scene
	var hud: ValHud3D = game.ui
	hud._start_demo()
	var view := hud.menu.chronicle_root
	for section in ValChronicleRoot.SECTIONS:
		view.navigate(section)
		await process_frame
		check(view.section == section, "Cannot open " + section)
	view.navigate("Discoveries", "Discoveries:shrine")
	check(view._known_title("Lore:inscription").is_empty(), "Hidden link disclosed")
	view.navigate("Quests", "l:alder")
	check(hud.menu.journal.prefs.selected == "l:alder", "Questline link did not select its target")
	hud._end_demo()
	check(game.knowledge.notes.is_empty(), "Demo notes leaked")
	view.navigate("Notes")
	view._new_note()
	view.note_fields.title.text = "Field test"
	view.note_fields.body.text = "A plain-text note."
	view.note_dirty = true
	view.flush_note()
	hud.close_menu()
	var marker: ValStructure3D = game.world.landmarks.values()[0]
	game._visit_landmark(marker)
	game._visit_landmark(marker)
	check(game.knowledge.records.size() == 1, "Duplicate real landmark")
	var path := "user://knowledge_smoke.cfg"
	check(game.save_game(path) == OK, "Cannot save adventure")
	game.knowledge.notes.clear()
	check(game.load_game(path), "Cannot load adventure")
	check(game.knowledge.notes.get("1", {}).get("text") == "A plain-text note.", "Note failed round trip")
	check(game.knowledge.records.size() == 1, "Landmark failed round trip")
	var legacy := ValSave3D.read(path)
	legacy.erase("knowledge")
	legacy.erase("knowledge_preferences")
	check(ValSave3D.write(legacy, "user://knowledge_old_fixture.cfg") == OK, "Cannot write old save fixture")
	check(game.load_game("user://knowledge_old_fixture.cfg"), "Old save failed")
	check(game.knowledge.notes.is_empty() and game.knowledge.records.size() == 1, "Old save fabricated history or lost the landmark")
	var migrated: Dictionary = game.knowledge.records.values()[0]
	check(migrated.first == -1.0, "Unknown legacy date was fabricated")
	check(ValSave3D.write({"knowledge": recorder.snapshot()}, "user://knowledge_demo_fixture.cfg") == OK, "Cannot write demo fixture")
	var restored_demo := ValKnowledgeDemo.new()
	check(restored_demo.recorder.restore(ValSave3D.read("user://knowledge_demo_fixture.cfg").knowledge), "Demo snapshot failed")
	check(restored_demo.recorder.records[ref].defeats == 1, "Demo defeat count failed round trip")
	if not failed:
		print("PASS Knowledge. Seven sections, authored disclosure, stable occurrences, links, real landmarks, and isolated note persistence.")
	quit(1 if failed else 0)
