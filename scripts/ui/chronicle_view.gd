class_name ValChronicleView
extends HBoxContainer

const CHEVRON := preload("res://scripts/ui/chronicle_chevron.gd")
const FILTERS := ["All Discovered", "Ongoing", "Tracked and Pinned", "Completed"]
const SAGE := Color("#969D8D")

signal demo_request(action: String, selection: String)
var state: ValQuestState
var prefs := {}
var discoveries := {}
var demo := false
var tree: VBoxContainer
var tree_scroll: ScrollContainer
var details: VBoxContainer
var details_scroll: ScrollContainer
var row_buttons := {}
var summary: Label
var heading: Label
var filter_picker: OptionButton
var search_field: LineEdit
var quest_links: Callable
var legend := false
var debug_open := false
var show_branches := false
var debug_notice := ""
var render_pending := false

func _ready() -> void:
	add_theme_constant_override("separation", 17)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := _panel(self, 0.62)
	left.add_child(ValUIStyle.label("Stories & Quests", &"Section"))
	var controls := HBoxContainer.new()
	left.add_child(controls)
	controls.add_child(ValUIStyle.button("Expand all", set_expansion.bind(true)))
	controls.add_child(ValUIStyle.button("Collapse all", set_expansion.bind(false)))
	controls.add_child(ValUIStyle.button("Legend", _toggle_legend))
	filter_picker = OptionButton.new()
	for label in FILTERS:
		filter_picker.add_item(label)
	filter_picker.item_selected.connect(func(index: int):
		prefs.filter = index
		prefs.scroll = 0
		refresh())
	left.add_child(filter_picker)
	search_field = LineEdit.new()
	search_field.placeholder_text = "Search discovered quests"
	search_field.text_changed.connect(func(query): prefs.search = query; refresh())
	left.add_child(search_field)
	tree_scroll = _scroll(left)
	tree = VBoxContainer.new()
	tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree.add_theme_constant_override("separation", 5)
	tree_scroll.add_child(tree)
	tree_scroll.get_v_scroll_bar().value_changed.connect(func(value: float):
		if not render_pending and not prefs.is_empty():
			prefs.scroll = int(value))
	var right := _panel(self)
	var header := HBoxContainer.new()
	right.add_child(header)
	summary = ValUIStyle.label("", &"ChronicleNote")
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_child(summary)
	header.add_child(ValUIStyle.button("Go to tracked", jump_to_tracked))
	right.add_child(HSeparator.new())
	details_scroll = _scroll(right)
	details = VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 13)
	details_scroll.add_child(details)

func bind(source: ValQuestState, preferences: Dictionary, known: Dictionary, is_demo: bool) -> void:
	if state != source:
		if state != null and state.changed.is_connected(_state_changed):
			state.changed.disconnect(_state_changed)
		state = source
		state.changed.connect(_state_changed)
		show_branches = false
	prefs = preferences
	discoveries = known
	demo = is_demo
	refresh()

func _panel(host: Control, ratio := 1.0) -> VBoxContainer:
	var shell := PanelContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.size_flags_stretch_ratio = ratio
	host.add_child(shell)
	var body := VBoxContainer.new()
	shell.add_child(body)
	return body

func _scroll(host: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	host.add_child(scroll)
	return scroll

func _clear(host: Node) -> void:
	for child in host.get_children():
		host.remove_child(child)
		child.queue_free()

func _state_changed(id: String, structural: bool) -> void:
	if not is_visible_in_tree():
		return
	if structural:
		refresh()
	else:
		_update_summary()
		var selection := str(prefs.get("selected", ""))
		if selection == "q:" + id or show_branches:
			var offset := details_scroll.scroll_vertical
			_update_details()
			details_scroll.set_deferred("scroll_vertical", offset)

func set_expansion(open: bool) -> void:
	var keys: Dictionary = prefs.get_or_add("expanded", {})
	keys.clear()
	for line_id: String in state.discovered_lines:
		keys["c:" + state.lines[line_id].category_id] = open
		keys["l:" + line_id] = open
	refresh()

func _expanded(key: String) -> bool:
	return prefs.get("expanded", {}).get(key, false)

func _toggle(key: String) -> void:
	prefs.get_or_add("expanded", {})[key] = not _expanded(key)
	refresh()

func _toggle_legend() -> void:
	legend = not legend
	show_branches = false
	_update_details()

func _select(key: String) -> void:
	prefs.selected = key
	legend = false
	show_branches = false
	refresh()

func jump_to_tracked() -> void:
	if state.mode.is_empty():
		return
	var quest := state.hud_quest()
	var line_id: String = state.quests[quest].storyline_id if not quest.is_empty() else state.tracked
	prefs.filter = 0
	prefs.get_or_add("expanded", {})["c:" + state.lines[line_id].category_id] = true
	prefs.expanded["l:" + line_id] = true
	var key := "q:" + quest if not quest.is_empty() else "l:" + line_id
	_select(key)
	_focus_row.call_deferred(key, false, true)
	show_branches = state.candidates().size() > 1 and quest.is_empty()
	_update_details()

func _filter_quest(id: String) -> bool:
	match int(prefs.get("filter", 0)):
		1: return state.lifecycle(id) != ValQuestState.COMPLETED
		2: return state.hud_quest() == id or state.pins.has(id) or (state.mode == "line" and state.quests[id].storyline_id == state.tracked)
		3: return state.lifecycle(id) == ValQuestState.COMPLETED
		_: return true

func _line_visible(id: String, filtered: Array) -> bool:
	var index := int(prefs.get("filter", 0))
	if index == 0:
		return true
	if index == 1:
		return not state.completed_lines.has(id)
	if index == 2:
		return not filtered.is_empty() or (state.mode == "line" and state.tracked == id)
	return not filtered.is_empty() or state.completed_lines.has(id)

func refresh() -> void:
	if state == null:
		return
	var saved_scroll := int(prefs.get("scroll", 0))
	var focus := get_viewport().gui_get_focus_owner()
	var focus_key := str(focus.get_meta("chronicle_row", "")) if focus != null else ""
	var on_chevron := bool(focus.get_meta("chronicle_chevron", false)) if focus != null else false
	render_pending = true
	row_buttons.clear()
	_clear(tree)
	filter_picker.select(clampi(int(prefs.get("filter", 0)), 0, FILTERS.size() - 1))
	search_field.text = str(prefs.get("search", ""))
	var cats: Array = state.categories.values()
	cats.sort_custom(func(a, b): return a.order < b.order)
	var lines: Array = state.discovered_lines.keys()
	lines.sort_custom(func(a, b): return state.lines[a].order < state.lines[b].order)
	for category: ValQuestCategory in cats:
		var visible_lines := []
		var tracked_here := false
		for id: String in lines:
			var line: ValStoryline = state.lines[id]
			if line.category_id != category.id:
				continue
			var list := state.known_quests(id).filter(_filter_quest)
			var query := search_field.text.strip_edges().to_lower()
			if not query.is_empty() and not line.title.to_lower().contains(query):
				list = list.filter(func(key): return state.quests[key].title.to_lower().contains(query))
				if list.is_empty():
					continue
			if _line_visible(id, list):
				visible_lines.append([line, list])
				tracked_here = tracked_here or _line_tracked(id)
		if visible_lines.is_empty():
			continue
		var key := "c:" + category.id
		_row(category.title, key, 0, category.icon, ["tracked"] if tracked_here else [], category.accent)
		if not _expanded(key) and search_field.text.is_empty():
			continue
		for pair in visible_lines:
			var line: ValStoryline = pair[0]
			var extra: Array[String] = [_line_status(line.id)]
			if _line_tracked(line.id):
				extra.append("tracked")
			if _active_in_line(line.id).size() > 1:
				extra.append("branching")
			var line_key := "l:" + line.id
			_row(line.title, line_key, 1, line.icon, extra, line.accent if line.accent.a > 0 else ValUIStyle.PARCHMENT)
			if _expanded(line_key) or not search_field.text.is_empty():
				for id: String in pair[1]:
					var icons: Array[String] = [_quest_status(id)]
					if state.hud_quest() == id:
						icons.append("tracked")
					if state.pins.has(id):
						icons.append("pin")
					if _visible_successors(id) > 1:
						icons.append("branching")
					_row(state.quests[id].title, "q:" + id, 2, null, icons,
						SAGE if state.lifecycle(id) == ValQuestState.COMPLETED else ValUIStyle.IVORY)
	if not discoveries.is_empty() and int(prefs.get("filter", 0)) == 0:
		tree.add_child(ValUIStyle.label("Field notes", &"Section"))
		for id: String in discoveries:
			_row(discoveries[id], "d:" + id, 1, null, [], ValUIStyle.PARCHMENT)
	if tree.get_child_count() == 0:
		_note(tree, "No entries in this view.")
	if str(prefs.get("selected", "")).is_empty() and not discoveries.is_empty():
		prefs.selected = "d:" + str(discoveries.keys()[0])
	_update_summary()
	_update_details()
	_restore_scroll.call_deferred(saved_scroll)
	if not focus_key.is_empty():
		_focus_row.call_deferred(focus_key, on_chevron, false)

func _restore_scroll(value: int) -> void:
	tree_scroll.scroll_vertical = value
	render_pending = false

func _focus_row(key: String, chevron: bool, scroll: bool) -> void:
	var button: Button = row_buttons.get(key + ("/expand" if chevron else ""))
	if is_instance_valid(button) and is_visible_in_tree():
		button.grab_focus()
		if scroll:
			tree_scroll.ensure_control_visible(button)

func _row(label: String, key: String, depth: int, icon: Texture2D, symbols: Array, tint: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	tree.add_child(row)
	if depth > 0:
		var indent := Control.new()
		indent.custom_minimum_size.x = depth * 23.0
		indent.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(indent)
	if key.begins_with("c:") or key.begins_with("l:"):
		var chevron := CHEVRON.new()
		chevron.expanded = _expanded(key)
		chevron.set_meta("chronicle_row", key)
		chevron.set_meta("chronicle_chevron", true)
		row_buttons[key + "/expand"] = chevron
		chevron.pressed.connect(_toggle.bind(key))
		row.add_child(chevron)
	if icon != null:
		row.add_child(ValChronicleIcons.image(icon, 24))
	elif key.begins_with("q:") and not symbols.is_empty():
		row.add_child(ValChronicleIcons.image(ValChronicleIcons.SYMBOLS[symbols[0]]))
		symbols = symbols.slice(1)
	var act := _toggle.bind(key) if key.begins_with("c:") else _select.bind(key)
	var button := ValUIStyle.button(label, act)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.theme_type_variation = &"ChronicleRow" if key.begins_with("q:") else &"ChronicleStory"
	button.toggle_mode = not key.begins_with("c:")
	button.set_pressed_no_signal(prefs.get("selected") == key)
	button.add_theme_color_override("font_color", tint)
	button.set_meta("chronicle_row", key)
	row_buttons[key] = button
	button.tooltip_text = label
	if key.begins_with("q:"):
		button.tooltip_text += "\n" + ValChronicleIcons.LABELS[_quest_status(key.substr(2))]
	for symbol in symbols:
		button.tooltip_text += "\n" + ValChronicleIcons.LABELS[symbol]
	row.add_child(button)
	for symbol in symbols:
		row.add_child(ValChronicleIcons.image(ValChronicleIcons.SYMBOLS[symbol]))

func _quest_status(id: String) -> String:
	match state.lifecycle(id):
		ValQuestState.ACTIVE: return "active"
		ValQuestState.COMPLETED: return "completed"
		_: return "waiting" if not state.meets(state.quests[id].activation_flags) or state.can_activate(id) else "unavailable"

func _active_in_line(id: String) -> Array:
	return state.known_quests(id).filter(func(key): return state.lifecycle(key) == ValQuestState.ACTIVE)

func _visible_successors(id: String) -> int:
	return Array(state.quests[id].successors).filter(func(key): return state.progress.has(key)).size()

func _line_status(id: String) -> String:
	return "completed" if state.completed_lines.has(id) else ("waiting" if _active_in_line(id).is_empty() else "active")

func _line_tracked(id: String) -> bool:
	var target := state.hud_quest()
	return (state.mode == "line" and state.tracked == id) or (not target.is_empty() and state.quests[target].storyline_id == id)

func _update_summary() -> void:
	var id := state.hud_quest()
	if not id.is_empty():
		summary.text = "Tracked  ·  " + state.quests[id].title
		for objective in state.known_objectives(id):
			if state.amount(id, objective.id) < objective.target:
				summary.text += "\n" + objective.title
				break
	elif state.mode == "line":
		summary.text = "%s  ·  %s" % [state.lines[state.tracked].title,
			"Choose a branch" if state.candidates().size() > 1 else "Awaiting development"]
	else:
		summary.text = "No story tracked"

func _note(parent: Control, text: String, variant := &"ChronicleNote") -> Label:
	var label := ValUIStyle.label(text, variant)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func _update_details() -> void:
	_clear(details)
	heading = null
	var key := str(prefs.get("selected", ""))
	var id := key.substr(2)
	if demo:
		var bar := HBoxContainer.new()
		details.add_child(bar)
		var stamp := _note(bar, "Development demonstration", &"Section")
		stamp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(ValUIStyle.button("Test controls", func(): debug_open = not debug_open; _update_details()))
		if debug_open:
			_debug_controls(key)
	if legend:
		heading = _note(details, "Chronicle symbols", &"Heading")
		for action in ValChronicleIcons.SYMBOLS:
			_status_row(action, ValChronicleIcons.LABELS[action])
	elif show_branches and state.mode == "line":
		_branch_choices()
	elif key.begins_with("q:") and state.progress.has(id):
		_quest_details(id)
	elif key.begins_with("l:") and state.discovered_lines.has(id):
		_line_details(id)
	elif key.begins_with("d:") and discoveries.has(id):
		_note(details, "Field notes", &"Section")
		heading = _note(details, discoveries[id], &"Heading")
		_note(details, "Recorded discovery.")
	else:
		heading = _note(details, "The road ahead", &"Heading")
		_note(details, "Choose a known story, quest or field note. New entries appear as you discover them.")
	if state.mode == "line" and state.candidates().size() > 1 and not show_branches:
		details.add_child(ValUIStyle.button("Choose a tracking branch", func(): show_branches = true; legend = false; _update_details()))

func _status_row(symbol: String, message: String) -> void:
	var row := HBoxContainer.new()
	details.add_child(row)
	row.add_child(ValChronicleIcons.image(ValChronicleIcons.SYMBOLS[symbol]))
	_note(row, message).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _line_details(id: String) -> void:
	if quest_links.is_valid():
		quest_links.call(details, "Quests:l:" + id)
	var line: ValStoryline = state.lines[id]
	_note(details, state.categories[line.category_id].title, &"Section")
	heading = _note(details, line.title, &"Heading")
	var status := _line_status(id)
	_status_row(status, "Ongoing" if status == "active" else ValChronicleIcons.LABELS[status])
	_note(details, line.summary, &"")
	var known := state.known_quests(id)
	var completed := known.filter(func(key): return state.lifecycle(key) == ValQuestState.COMPLETED)
	_note(details, "%d of %d discovered quests completed  ·  %d active" % [completed.size(), known.size(), _active_in_line(id).size()])
	_info("Known characters", line.characters)
	for quest_id in known:
		var button := ValUIStyle.button(state.quests[quest_id].title, _select.bind("q:" + quest_id))
		button.theme_type_variation = &"ChronicleRow"
		button.icon = ValChronicleIcons.SYMBOLS[_quest_status(quest_id)]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		details.add_child(button)
	if _line_tracked(id) and state.mode == "line":
		details.add_child(ValUIStyle.button("Untrack storyline", state.untrack))
	elif not state.completed_lines.has(id):
		details.add_child(ValUIStyle.button("Track storyline", state.track_line.bind(id)))

func _quest_details(id: String) -> void:
	if quest_links.is_valid():
		quest_links.call(details, "Quests:q:" + id)
	var quest: ValQuestDefinition = state.quests[id]
	var line: ValStoryline = state.lines[quest.storyline_id]
	_note(details, "%s  /  %s" % [state.categories[line.category_id].title, line.title], &"Section")
	heading = _note(details, quest.title, &"Heading")
	_status_row(_quest_status(id), ValChronicleIcons.LABELS[_quest_status(id)])
	_note(details, quest.description, &"")
	var objectives := state.known_objectives(id)
	if not objectives.is_empty():
		details.add_child(HSeparator.new())
		_note(details, "Objectives", &"Section")
		for objective in objectives:
			var value := state.amount(id, objective.id)
			_status_row("completed" if value >= objective.target else "active",
				"%s  ·  %s" % [objective.title, "Completed" if value >= objective.target else "%d / %d" % [value, objective.target]])
	_info("Known locations", quest.locations)
	_info("Known characters", quest.characters)
	if state.meets(quest.reward_reveal_flags):
		_info("Known rewards", quest.rewards)
	if state.outcomes.has(id):
		_note(details, str(state.outcomes[id]))
	var actions := HBoxContainer.new()
	details.add_child(actions)
	if state.mode == "quest" and state.tracked == id:
		actions.add_child(ValUIStyle.button("Untrack quest", state.untrack))
	elif state.lifecycle(id) == ValQuestState.ACTIVE:
		actions.add_child(ValUIStyle.button("Track quest", state.track_quest.bind(id)))
	actions.add_child(ValUIStyle.button("Unpin" if state.pins.has(id) else "Pin in journal", state.toggle_pin.bind(id)))

func _info(label: String, values: PackedStringArray) -> void:
	if not values.is_empty():
		_note(details, label, &"Section")
		_note(details, ", ".join(values))

func _branch_choices() -> void:
	heading = _note(details, "Choose a tracking branch", &"Heading")
	_note(details, "Tracking guides the HUD. Both paths remain available.")
	for id in state.candidates():
		var quest: ValQuestDefinition = state.quests[id]
		var card := PanelContainer.new()
		details.add_child(card)
		var body := VBoxContainer.new()
		card.add_child(body)
		_note(body, quest.title, &"Section")
		_note(body, quest.description)
		for objective in state.known_objectives(id):
			if state.amount(id, objective.id) < objective.target:
				_note(body, objective.title)
		body.add_child(ValUIStyle.button("Currently tracked" if state.branch == id else "Track this branch",
			func(): state.choose_branch(id); _select("q:" + id)))

func _debug_controls(key: String) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	details.add_child(grid)
	for action in [["advance", "+1 objective"], ["finish", "Complete objective"], ["complete", "Complete quest"],
			["activate", "Activate quest"], ["successors", "Discover successors"], ["branches", "Activate successors"],
			["wait", "Hold successors"], ["release", "Release condition"], ["end", "Finish storyline"],
			["class", "Cycle class example"], ["specialization", "Cycle specialization"], ["companion", "Companion examples"], ["reset", "Reset demo"],
			["save", "Save demo"], ["load", "Load demo"], ["exit", "Exit demo"]]:
		grid.add_child(ValUIStyle.button(action[1], func(): demo_request.emit(action[0], key)))
	if not debug_notice.is_empty():
		_note(details, debug_notice)
