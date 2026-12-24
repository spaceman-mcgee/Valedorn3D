class_name ValHud3D
extends CanvasLayer

var health_bar: ValResourceMeter
var energy_bar: ValResourceMeter
var xp_bar: ValResourceMeter
var status: Label
var hint: Label
var level_label: Label
var journal_button: Button
var menu: ValAdventureMenu
var screen: Control
var actor: ValPlayerCombat3D
var health_value: Label
var energy_value: Label
var menu_discoveries: Dictionary
var chronicle: ValQuestState
var chronicle_prefs := {}
var knowledge: ValChronicleRecorder
var knowledge_preferences := {}
var demo_knowledge_preferences := {}
var knowledge_demo: ValKnowledgeDemo
var demo_state: ValQuestState
var demo_prefs := {}
var demo_class_index := 0
var demo_specialization_index := 0
var loot: ValLootLedger3D
var adventure_loot: ValLootLedger3D
var receipts: VBoxContainer
var receipt_rows := {}
var tracker: PanelContainer
var tracker_text: Label
@export var reduced_motion := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().min_size = Vector2i(900, 540)
	screen = Control.new()
	add_child(screen)
	screen.theme = ValUIStyle.THEME
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var vitals_panel := PanelContainer.new()
	vitals_panel.position = Vector2(36, 28)
	vitals_panel.custom_minimum_size.x = 320
	vitals_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(vitals_panel)
	var vitals := VBoxContainer.new()
	vitals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitals_panel.add_child(vitals)
	health_bar = _add_meter(vitals, "♥", Color("#aa5d52"))
	health_value = health_bar.get_parent().get_node("Value")
	energy_bar = _add_meter(vitals, "ϟ", Color("#c2a366"))
	energy_value = energy_bar.get_parent().get_node("Value")
	status = ValUIStyle.label("", &"Muted")
	vitals.add_child(status)

	var nav := HBoxContainer.new()
	screen.add_child(nav)
	nav.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	nav.offset_left = -335
	nav.offset_right = -34
	nav.offset_top = 28
	nav.offset_bottom = 69
	var inventory := ValUIStyle.button("Character   I", open_menu.bind(0))
	journal_button = ValUIStyle.button("Journal   J", open_menu.bind(1))
	for button in [inventory, journal_button]:
		button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nav.add_child(button)

	tracker = PanelContainer.new()
	tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(tracker)
	tracker.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tracker.offset_left = -400
	tracker.offset_right = -34
	tracker.offset_top = 82
	var track_row := HBoxContainer.new()
	track_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tracker.add_child(track_row)
	track_row.add_child(ValChronicleIcons.image(ValChronicleIcons.SYMBOLS["tracked"]))
	tracker_text = ValUIStyle.label("", &"ChronicleNote")
	tracker_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tracker_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track_row.add_child(tracker_text)
	tracker.hide()

	receipts = VBoxContainer.new()
	screen.add_child(receipts)
	receipts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	receipts.position = Vector2(36, 225)

	var footer := VBoxContainer.new()
	screen.add_child(footer)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_left = 115
	footer.offset_right = -115
	footer.offset_top = -115
	footer.offset_bottom = -24
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint = ValUIStyle.label("", &"Muted")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline_hud_text(hint)
	footer.add_child(hint)
	level_label = ValUIStyle.label("", &"Muted")
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline_hud_text(level_label)
	footer.add_child(level_label)
	xp_bar = ValResourceMeter.new()
	xp_bar.fill_color = Color("#688e5c")
	xp_bar.custom_minimum_size.y = 10
	footer.add_child(xp_bar)

func _outline_hud_text(node: Label) -> void:
	node.add_theme_color_override("font_color", ValUIStyle.IVORY)
	node.add_theme_color_override("font_outline_color", ValUIStyle.OBSIDIAN)
	node.add_theme_constant_override("outline_size", 5)

func _add_meter(parent: VBoxContainer, icon: String, tint: Color) -> ValResourceMeter:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var glyph := ValUIStyle.label(icon)
	glyph.custom_minimum_size.x = 24
	glyph.add_theme_color_override("font_color", tint)
	row.add_child(glyph)
	var meter := ValResourceMeter.new()
	meter.fill_color = tint
	meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meter.custom_minimum_size = Vector2(176, 14)
	row.add_child(meter)
	var value := ValUIStyle.label("", &"Muted")
	value.name = "Value"
	value.custom_minimum_size.x = 76
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	return meter

func bind_actor(combat: ValPlayerCombat3D, discoveries: Dictionary, state: ValQuestState, preferences: Dictionary) -> void:
	actor = combat
	menu_discoveries = discoveries
	chronicle_prefs = preferences
	if chronicle != state:
		chronicle = state
		chronicle.changed.connect(_quest_changed)
	_update_tracker()
	if menu != null and menu.visible and menu.current_page == 1:
		_bind_chronicle()

func _quest_changed(_id: String, _structure: bool) -> void:
	_update_tracker()

func _update_tracker() -> void:
	var state := demo_state if demo_state != null else chronicle
	if state == null or state.mode.is_empty():
		tracker.hide()
		return
	var quest := state.hud_quest()
	var message := "Development tracking
" if demo_state != null else ""
	if quest.is_empty():
		message += state.lines[state.tracked].title + "
"
		message += "Choose a branch in the journal" if state.candidates().size() > 1 else "Awaiting development"
	else:
		message += state.quests[quest].title
		var listed := 0
		for objective in state.known_objectives(quest):
			var count := state.amount(quest, objective.id)
			if count < objective.target:
				message += "
%s%s" % [objective.title, "  %d/%d" % [count, objective.target] if objective.target > 1 else ""]
				listed += 1
				if listed == 2:
					break
	tracker_text.text = message
	tracker.show()

func _bind_chronicle() -> void:
	menu.chronicle_root.bind(knowledge_demo.recorder if knowledge_demo != null else knowledge, knowledge_demo, demo_knowledge_preferences if knowledge_demo != null else knowledge_preferences)
	menu.journal.bind(demo_state if demo_state != null else chronicle,
		demo_prefs if demo_state != null else chronicle_prefs,
		{} if demo_state != null else menu_discoveries, demo_state != null)

func display_resources(health: float, health_limit: float, energy: float, energy_limit: float) -> void:
	health_bar.set_resource(health, health_limit)
	energy_bar.set_resource(energy, energy_limit)
	health_value.text = "%d / %d" % [roundi(health), roundi(health_limit)]
	energy_value.text = "%d / %d" % [roundi(energy), roundi(energy_limit)]

func open_menu(page: int) -> void:
	if actor == null:
		return
	if menu == null:
		menu = ValAdventureMenu.new()
		screen.add_child(menu)
		menu.close_requested.connect(close_menu)
		menu.build(actor)
		menu.chronicle_root.adventure_loot = adventure_loot
		menu.journal.demo_request.connect(_demo_action)
	if not menu.visible or not get_tree().paused:
		if actor.charging or actor.drawing_primary or actor.guarding:
			actor._cancel_actions()
		get_tree().paused = true
		menu.show()
		if not reduced_motion:
			menu.modulate.a = 0.0
			menu.create_tween().tween_property(menu, "modulate:a", 1.0, 0.13)
	menu.bind_loot(loot)
	menu.show_page(page)
	if page == 1:
		_bind_chronicle()
	menu.tabs[page].grab_focus()

func close_menu() -> void:
	if menu != null and menu.visible:
		menu.close_page()
		menu.hide()
		get_tree().paused = false

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("chronicle_demo") and OS.is_debug_build():
		if demo_state == null:
			_start_demo()
		else:
			_end_demo()
	elif event.is_action_pressed("journal"):
		open_menu(1)
	elif event.is_action_pressed("inventory"):
		open_menu(0)
	elif event.is_action_pressed("ui_cancel") and menu != null and menu.visible:
		close_menu()
	else:
		return
	get_viewport().set_input_as_handled()

## Future settings panels should route their UI scale through this method.
func set_interface_scale(value: float) -> void:
	get_window().content_scale_factor = clampf(value, 0.85, 1.20)

func _start_demo() -> void:
	knowledge_demo = ValKnowledgeDemo.new()
	demo_knowledge_preferences = {}
	demo_state = ValChronicleDemo.create()
	demo_state.changed.connect(_quest_changed)
	demo_prefs = ValChronicleDemo.preferences()
	demo_class_index = 0
	demo_specialization_index = 0
	_update_tracker()
	open_menu(1)

func _end_demo() -> void:
	knowledge_demo = null
	demo_state = null
	demo_prefs.clear()
	if menu != null:
		menu.journal.debug_open = false
		menu.journal.debug_notice = ""
		_bind_chronicle()
	_update_tracker()

func _demo_action(action: String, selection: String) -> void:
	if demo_state == null or not OS.is_debug_build():
		return
	var id := selection.substr(2)
	var quest: ValQuestDefinition = demo_state.quests.get(id) if selection.begins_with("q:") else null
	var message := "Updated demonstration state."
	match action:
		"reset":
			_start_demo()
			return
		"exit":
			_end_demo()
			return
		"save":
			var ok := ValSave3D.write({"state": demo_state.snapshot(), "preferences": demo_prefs.duplicate(true)}, ValChronicleDemo.FILE)
			message = "Demo saved separately." if ok == OK else "Demo save failed."
		"load":
			var saved := ValSave3D.read(ValChronicleDemo.FILE)
			if saved.has("state"):
				demo_state.restore(saved.state)
				demo_prefs = ValJournalPreferences.sanitize(saved.get("preferences", {}), demo_state, {})
				_bind_chronicle()
				message = "Demo restored."
			else:
				message = "No saved demonstration."
		"class":
			var classes := ["warrior", "ranger", "magister", "hierophant"]
			demo_class_index = (demo_class_index + 1) % classes.size()
			var simulated: String = classes[demo_class_index]
			var lesson := simulated + "_lesson" if simulated != "warrior" else "purpose"
			demo_state.context.class_id = simulated
			demo_state.context.specialization_id = ""
			demo_state.discover(lesson)
			demo_state.activate(lesson)
			_demo_select(lesson)
			message = "Simulated class: " + simulated.capitalize()
		"specialization":
			var modes := ["blade_dancer", "bastion"]
			var current: String = modes[demo_specialization_index % modes.size()]
			demo_specialization_index += 1
			demo_state.context.class_id = "warrior"
			demo_state.context.specialization_id = current
			var lesson := "momentum" if current == "blade_dancer" else "ground"
			_demo_select(lesson)
			message = "Simulated specialization: " + current.replace("_", " ").capitalize()
		"companion":
			var companions := ["trinket", "bramble", "sprig", "glimmer", "cinder"]
			var current: String = demo_state.lines[quest.storyline_id].companion_id if quest != null else ""
			var next: String = companions[(companions.find(current) + 1) % companions.size()]
			_demo_select(next + "_story")
			message = "Companion story: " + next.capitalize()
		"end":
			var line_id := quest.storyline_id if quest != null else id
			if demo_state.lines.has(line_id):
				var line: ValStoryline = demo_state.lines[line_id]
				for key in line.completion_quests:
					_demo_finish_chain(key)
				for flag in line.completion_flags:
					demo_state.set_flag(flag)
				if not demo_state.completed_lines.has(line_id):
					message = "This storyline has no authored ending condition."
		_:
			if quest == null:
				message = "Select an individual quest for this action."
			else:
				message = _demo_quest_action(action, quest)
	menu.journal.debug_notice = message
	menu.journal.refresh()

func _demo_select(id: String) -> void:
	if not demo_state.progress.has(id):
		return
	var line: ValStoryline = demo_state.lines[demo_state.quests[id].storyline_id]
	demo_prefs.get_or_add("expanded", {})["c:" + line.category_id] = true
	demo_prefs.expanded["l:" + line.id] = true
	demo_prefs.selected = "q:" + id
	demo_prefs.filter = 0

func _demo_quest_action(action: String, quest: ValQuestDefinition) -> String:
	var id := quest.id
	match action:
		"advance", "finish":
			for objective in demo_state.known_objectives(id):
				if demo_state.amount(id, objective.id) < objective.target and demo_state.advance(id, objective.id, objective.target if action == "finish" else 1):
					return "Objective progress updated."
			return "No active objective to advance."
		"complete", "wait":
			if action == "wait":
				for objective in demo_state.known_objectives(id):
					demo_state.advance(id, objective.id, objective.target)
			return "Quest completed." if demo_state.complete(id) else "Complete the required objectives and conditions first."
		"activate":
			return "Quest activated." if demo_state.activate(id) else "Quest is active, completed, or waiting on a condition."
		"release":
			for flag in quest.activation_flags:
				demo_state.set_flag(flag)
			return "Quest activated." if demo_state.activate(id) else "Activation still requires an eligible quest."
		"successors", "branches":
			for next in quest.successors:
				for flag in demo_state.quests[next].discovery_flags:
					demo_state.set_flag(flag)
				demo_state.discover(next)
			return "Successors discovered." if action == "successors" else "%d eligible successors activated." % demo_state.activate_many(Array(quest.successors))
	return ""

func _demo_finish_chain(id: String) -> void:
	if demo_state.lifecycle(id) == ValQuestState.COMPLETED:
		return
	var quest: ValQuestDefinition = demo_state.quests[id]
	for prerequisite in quest.prerequisites:
		_demo_finish_chain(prerequisite)
	if not quest.any_prerequisite.is_empty() and not Array(quest.any_prerequisite).any(func(key): return demo_state.lifecycle(key) == ValQuestState.COMPLETED):
		_demo_finish_chain(quest.any_prerequisite[0])
	for flag in quest.discovery_flags + quest.activation_flags + quest.completion_flags:
		demo_state.set_flag(flag)
	demo_state.discover(id)
	demo_state.activate(id)
	for objective in quest.objectives:
		if objective.required:
			for flag in objective.reveal_flags:
				demo_state.set_flag(flag)
			demo_state.advance(id, objective.id, objective.target)
	demo_state.complete(id)

func show_loot_receipt(item: ValLootItem3D, amount: int) -> void:
	var data: Dictionary = receipt_rows.get(item.id, {})
	if data.is_empty():
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		receipts.add_child(panel)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(row)
		if item.visual != null and item.visual.icon != null:
			row.add_child(ValChronicleIcons.image(item.visual.icon, 32))
		var label := ValUIStyle.label("")
		row.add_child(label)
		data = {"panel": panel, "label": label, "amount": 0, "tween": null}
		receipt_rows[item.id] = data
	elif data.tween != null:
		data.tween.kill()
	data.amount += amount
	data.label.text = "+%d %s%s" % [data.amount, item.title, "s" if data.amount != 1 else ""]
	data.panel.modulate.a = 1.0 if reduced_motion else 0.0
	var tween := create_tween()
	data.tween = tween
	if not reduced_motion:
		tween.tween_property(data.panel, "modulate:a", 1.0, 0.14)
	tween.tween_interval(2.0)
	if not reduced_motion:
		tween.tween_property(data.panel, "modulate:a", 0.0, 0.23)
	tween.tween_callback(_remove_receipt.bind(item.id))

func _remove_receipt(id: String) -> void:
	receipt_rows[id].panel.queue_free()
	receipt_rows.erase(id)
