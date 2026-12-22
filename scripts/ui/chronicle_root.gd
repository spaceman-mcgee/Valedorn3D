class_name ValChronicleRoot
extends VBoxContainer

const SECTIONS := ["Quests", "Discoveries", "Bestiary", "People", "Lore", "Legacy", "Notes"]
const ICONS := ["side", "compass", "paw", "people", "main", "medal", "quill"]
const COLORS := ["#C4AA76", "#8CA9B5", "#91A684", "#B47B65", "#CDBB97", "#C4AA76", "#B49B76"]
var quests: ValChronicleView
var recorder: ValChronicleRecorder
var adventure_loot: ValLootLedger3D
var demo: ValKnowledgeDemo
var section := "Quests"
var preferences := {}
var selection := {}
var filters := {}
var queries := {}
var folded := {}
var history: Array = []
var tabs: Array[Button] = []
var panel: HBoxContainer
var list: VBoxContainer
var detail: VBoxContainer
var tools_row: HBoxContainer
var search: LineEdit
var filter: OptionButton
var note_fields: Dictionary = {}
var note_dirty := false
var confirm: ConfirmationDialog
var debug_panel: PanelContainer
var rendered_list_limit := 120
var back: Button

func _ready() -> void:
	size_flags_vertical = SIZE_EXPAND_FILL
	var nav := HBoxContainer.new()
	add_child(nav)
	for index in SECTIONS.size():
		var name_text: String = SECTIONS[index]
		var button := ValUIStyle.button(name_text, navigate.bind(name_text))
		button.icon = load("res://assets/ui/chronicle/" + ICONS[index] + ".svg")
		button.add_theme_constant_override("icon_max_width", 19)
		button.add_theme_color_override("icon_normal_color", Color(COLORS[index]))
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.toggle_mode = true
		nav.add_child(button)
		tabs.append(button)
	back = ValUIStyle.button("Back", _go_back)
	nav.add_child(back)
	add_child(HSeparator.new())
	debug_panel = PanelContainer.new()
	add_child(debug_panel)
	debug_panel.hide()
	quests = ValChronicleView.new()
	add_child(quests)
	quests.quest_links = _quest_backlinks
	panel = HBoxContainer.new()
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(panel)
	var left := _column(0.60)
	tools_row = HBoxContainer.new()
	left.add_child(tools_row)
	search = LineEdit.new()
	search.placeholder_text = "Search known entries"
	search.size_flags_horizontal = SIZE_EXPAND_FILL
	search.text_changed.connect(func(value): queries[section] = value; _list_entries(); _refresh_legacy())
	tools_row.add_child(search)
	filter = OptionButton.new()
	filter.item_selected.connect(func(index): filters[section] = index; _list_entries(); _refresh_legacy())
	tools_row.add_child(filter)
	list = _scroller(left)
	detail = _scroller(_column(1.0))
	confirm = ConfirmationDialog.new()
	confirm.title = "Delete note?"
	confirm.dialog_text = "This will permanently remove the selected note."
	confirm.confirmed.connect(_delete_note)
	add_child(confirm)
	navigate("Quests")

func _column(ratio: float) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = SIZE_EXPAND_FILL
	frame.size_flags_stretch_ratio = ratio
	panel.add_child(frame)
	var content := VBoxContainer.new()
	frame.add_child(content)
	return content

func _scroller(parent: VBoxContainer) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.follow_focus = true
	parent.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 9)
	scroll.add_child(content)
	return content

func bind(source: ValChronicleRecorder, fixture: ValKnowledgeDemo, prefs := {}) -> void:
	if source == recorder and is_same(prefs, preferences):
		return
	flush_note()
	if recorder != null:
		recorder.changed.disconnect(_changed)
	recorder = source
	demo = fixture
	preferences = prefs
	selection = preferences.get_or_add("entries", {})
	filters = preferences.get_or_add("filters", {})
	queries = preferences.get_or_add("queries", {})
	folded = preferences.get_or_add("folded", {})
	history.clear()
	debug_panel.hide()
	if recorder != null:
		recorder.changed.connect(_changed)
	navigate("Quests")

func navigate(target: String, id := "") -> void:
	flush_note()
	if target != section or not id.is_empty():
		history.push_back([section, selection.get(section, "")])
		if history.size() > 50:
			history.pop_front()
	_show(target, id)

func _go_back() -> void:
	if not history.is_empty():
		flush_note()
		var previous: Array = history.pop_back()
		_show(previous[0], previous[1])

func _show(target: String, id: String) -> void:
	if target != section:
		rendered_list_limit = 120
	section = target
	if not id.is_empty():
		selection[section] = id
	quests.visible = section == "Quests"
	panel.visible = not quests.visible
	back.visible = not history.is_empty()
	_update_tabs()
	if quests.visible:
		if not id.is_empty():
			quests.prefs.filter = 0
			quests.prefs.search = ""
			var key := id.substr(2)
			var line_id: String = quests.state.quests[key].storyline_id if id.begins_with("q:") else key
			var line: ValStoryline = quests.state.lines[line_id]
			quests.prefs.get_or_add("expanded", {})["c:" + line.category_id] = true
			quests.prefs.expanded["l:" + line_id] = true
			quests._select(id)
		return
	search.text = queries.get(section, "")
	filter.clear()
	var options := ["All", "Unread"]
	if section == "Notes":
		options = ["Modified", "Created", "Pinned"]
	elif section == "Legacy":
		options = ["Overview", "Timeline", "Titles", "Reputation", "Dungeons", "Decisions"]
	for option in options:
		filter.add_item(option)
	filter.select(clampi(filters.get(section, 0), 0, options.size() - 1))
	if recorder != null:
		recorder.mark_read(selection.get(section, ""))
	_list_entries()
	_show_details()

func _update_tabs() -> void:
	for index in tabs.size():
		var name_text: String = SECTIONS[index]
		var unread := false
		if recorder != null:
			for key: String in recorder.records:
				if key.begins_with(name_text + ":") and recorder.records[key].unread:
					unread = true
					break
		tabs[index].text = name_text + ("  +" if unread else "")
		tabs[index].tooltip_text = "New knowledge" if unread else ""
		tabs[index].set_pressed_no_signal(name_text == section)

func _changed(changed_section: String) -> void:
	_update_tabs()
	if section != "Quests" and (changed_section == section or changed_section.is_empty()):
		_list_entries()
		if section != "Notes":
			_show_details()

func _clear(host: Node) -> void:
	for child in host.get_children():
		host.remove_child(child)
		child.queue_free()

func _label(host: Control, value: String, role := &"ChronicleNote") -> Label:
	var label := ValUIStyle.label(value, role)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.add_child(label)
	return label

func _row_button(host: Control, title: String, callback: Callable) -> Button:
	var button := ValUIStyle.button(title, callback)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.tooltip_text = title
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.theme_type_variation = &"ChronicleRow"
	host.add_child(button)
	return button

func _choose(id: String) -> void:
	flush_note()
	selection[section] = id
	recorder.mark_read(id)
	_list_entries()
	_show_details()

func _list_entries() -> void:
	_clear(list)
	if recorder == null:
		return
	var source: Dictionary = recorder.notes if section == "Notes" else recorder.records
	if section == "Notes":
		_row_button(list, "New note", _new_note)
	var groups := {}
	var query := search.text.strip_edges().to_lower()
	for key: String in source:
		if section != "Notes" and not key.begins_with(section + ":"):
			continue
		var row: Dictionary = source[key]
		if section not in ["Notes", "Legacy"] and filter.selected == 1 and not row.unread:
			continue
		if section == "Notes" and filter.selected == 2 and not row.pinned:
			continue
		if section == "Legacy" and filter.selected >= 2:
			var choices := ["Titles", "Reputation", "Dungeon milestones", "Decisions"]
			if choices[filter.selected - 2] not in [row.category, row.get("event_type", "")]:
				continue
		var haystack := "%s %s %s %s" % [row.title, row.text, row.get("region", ""), row.get("tags", "")]
		for fact: Dictionary in row.get("facts", {}).values():
			haystack += " " + fact.text
		if not query.is_empty() and not haystack.to_lower().contains(query):
			continue
		var group: String = ("Pinned" if row.pinned else "Notebook") if section == "Notes" else (row.category if not row.category.is_empty() else section)
		if section in ["Discoveries", "People"] and not row.region.is_empty():
			group += "  /  " + row.region
		groups.get_or_add(group, []).append(key)
	if groups.is_empty():
		_label(list, "No matching entries." if not query.is_empty() else "No entries recorded.")
	var shown := 0
	for group: String in groups:
		var group_key := section + ":" + group
		var header := HBoxContainer.new()
		list.add_child(header)
		var chevron := preload("res://scripts/ui/chronicle_chevron.gd").new()
		chevron.expanded = not folded.get(group_key, false)
		chevron.pressed.connect(_toggle.bind(group_key))
		header.add_child(chevron)
		_label(header, group, &"Section").size_flags_horizontal = SIZE_EXPAND_FILL
		if not chevron.expanded:
			continue
		var keys: Array = groups[group]
		if section == "Notes":
			var sort_key := "first" if filter.selected == 1 else "last"
			keys.sort_custom(func(a, b): return source[a][sort_key] > source[b][sort_key])
		for key: String in keys:
			if shown >= rendered_list_limit:
				_row_button(list, "Show more entries", _show_more)
				return
			shown += 1
			var row: Dictionary = source[key]
			var button := _row_button(list, row.title if not row.title.is_empty() else "Untitled note", _choose.bind(key))
			button.toggle_mode = true
			button.set_pressed_no_signal(selection.get(section, "") == key)

func _toggle(group: String) -> void:
	folded[group] = not folded.get(group, false)
	_list_entries()

func _show_details() -> void:
	_clear(detail)
	note_fields.clear()
	if recorder == null:
		return
	if demo != null:
		var demo_row := HBoxContainer.new()
		detail.add_child(demo_row)
		_label(demo_row, "Development demonstration", &"Section").size_flags_horizontal = SIZE_EXPAND_FILL
		demo_row.add_child(ValUIStyle.button("Recording controls", _toggle_debug))
	var id: String = selection.get(section, "")
	if section == "Notes":
		if recorder.notes.has(id):
			_note_editor(id, recorder.notes[id])
		else:
			_label(detail, "Select or create a note.")
		return
	if section == "Legacy":
		_legacy()
		if id.is_empty() or filter.selected == 1:
			return
	var row: Dictionary = recorder.records.get(id, {})
	if row.is_empty():
		_label(detail, "Select an entry to read it.")
		return
	_label(detail, row.category + ("  /  " + row.region if not row.region.is_empty() else ""), &"Section")
	_label(detail, row.title, &"Heading")
	_label(detail, "First recorded  ·  " + ValChronicleRecorder.date(row.first))
	if row.last > row.first:
		_label(detail, "Last recorded  ·  " + ValChronicleRecorder.date(row.last))
	var definition: ValChronicleEntry = recorder.definitions.get(id)
	if definition != null and definition.portrait != null:
		var portrait := TextureRect.new()
		portrait.texture = definition.portrait
		portrait.custom_minimum_size.y = 120
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		detail.add_child(portrait)
	_label(detail, row.text, &"Label")
	if section == "Bestiary":
		_label(detail, "%d encounters  ·  %d defeats" % [row.encounters, row.defeats])
	if row.has("depth"):
		_label(detail, "Deepest recorded layer  ·  %d" % row.depth)
	for fact: Dictionary in row.facts.values():
		_label(detail, fact.text, &"Label")
		if not fact.source.is_empty():
			_label(detail, fact.source)
	for event: Dictionary in row.events:
		_label(detail, ValChronicleRecorder.date(event.date) + "  ·  " + event.text)
	_links(detail, row.links)

func _legacy() -> void:
	_label(detail, "Your Legacy", &"Heading")
	if filter.selected == 0:
		var locations := 0
		var defeats := 0
		var stories := 0
		var dungeons := 0
		for key: String in recorder.records:
			var row: Dictionary = recorder.records[key]
			if key.begins_with("Discoveries:"):
				locations += 1
				dungeons += int(row.actions.has("conquer"))
			elif key.begins_with("Bestiary:"):
				defeats += int(row.defeats)
			elif key.begins_with("Legacy:story:") or row.category == "Stories":
				stories += 1
		_label(detail, "%d places discovered  ·  %d recorded defeats  ·  %d stories completed  ·  %d dungeons conquered" % [locations, defeats, stories, dungeons])
		if adventure_loot != null and demo == null and adventure_loot.totals.chests > 0:
			_label(detail, "Treasure chests opened  ·  %d" % adventure_loot.totals.chests)
			var receipts := PackedStringArray()
			for id in adventure_loot.totals.received:
				var item := ValLootLedger3D.CATALOG.item(id)
				if item != null:
					receipts.append("%s %d" % [item.title, adventure_loot.totals.received[id]])
			if not receipts.is_empty():
				_label(detail, "Treasure collected  ·  " + "  /  ".join(receipts))
	if filter.selected == 1:
		_label(detail, "The Story So Far", &"Section")
		var keys: Array = recorder.records.keys().filter(func(key): return key.begins_with("Legacy:"))
		keys.sort_custom(func(a, b): return recorder.records[a].first < recorder.records[b].first)
		for key: String in keys:
			var row: Dictionary = recorder.records[key]
			if not search.text.is_empty() and not (row.title + " " + row.text + " " + row.category).to_lower().contains(search.text.to_lower()):
				continue
			detail.add_child(HSeparator.new())
			_label(detail, ValChronicleRecorder.date(row.first))
			_label(detail, row.title, &"Section")
			_label(detail, row.text, &"Label")
			_links(detail, row.links)

func _known_title(ref: String) -> String:
	if recorder.records.has(ref):
		return recorder.records[ref].title
	if ref.begins_with("Quests:") and quests.state != null:
		var id := ref.substr(9)
		if ref.begins_with("Quests:l:") and quests.state.discovered_lines.has(id):
			return quests.state.lines[id].title
		if ref.begins_with("Quests:q:") and quests.state.progress.has(id):
			return quests.state.quests[id].title
	return ""

func _links(host: Control, links: Array) -> void:
	for ref: String in links:
		var title := _known_title(ref)
		if not title.is_empty():
			_row_button(host, "View " + title, navigate.bind(ref.get_slice(":", 0), ref.substr(ref.find(":") + 1) if ref.begins_with("Quests:") else ref))

func _new_note() -> void:
	flush_note()
	_choose(recorder.save_note("", "", "", "", false, []))

func _note_editor(id: String, row: Dictionary) -> void:
	_label(detail, "Personal Notes", &"Heading")
	_label(detail, "Created  ·  " + ValChronicleRecorder.date(row.first) + "    Edited  ·  " + ValChronicleRecorder.date(row.last))
	var title := LineEdit.new()
	title.placeholder_text = "Note title"
	title.max_length = 120
	title.text = row.title
	detail.add_child(title)
	var body := TextEdit.new()
	body.text = row.text
	body.placeholder_text = "Write your observations here."
	body.custom_minimum_size.y = 235
	body.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	detail.add_child(body)
	var tags := LineEdit.new()
	tags.placeholder_text = "Tags"
	tags.max_length = 240
	tags.text = row.tags
	detail.add_child(tags)
	var pin := CheckButton.new()
	pin.text = "Pin note"
	pin.button_pressed = row.pinned
	detail.add_child(pin)
	var links: Array = row.links.duplicate()
	var link_picker := OptionButton.new()
	link_picker.add_item("Attach a discovered entry")
	for ref: String in recorder.records:
		link_picker.add_item(recorder.records[ref].title)
		link_picker.set_item_metadata(link_picker.item_count - 1, ref)
	detail.add_child(link_picker)
	var save_row := HBoxContainer.new()
	detail.add_child(save_row)
	var status := _label(save_row, "Saved in journal")
	status.size_flags_horizontal = SIZE_EXPAND_FILL
	save_row.add_child(ValUIStyle.button("Save note", func(): flush_note(); status.text = "Saved in journal · F6 saves adventure"))
	save_row.add_child(ValUIStyle.button("Delete", func(): confirm.popup_centered()))
	note_fields = {"id": id, "title": title, "body": body, "tags": tags, "pin": pin, "links": links}
	title.text_changed.connect(func(_value): _dirty(status))
	tags.text_changed.connect(func(_value): _dirty(status))
	body.text_changed.connect(_dirty.bind(status))
	pin.toggled.connect(func(_value): _dirty(status))
	var attached := VBoxContainer.new()
	detail.add_child(attached)
	_note_links(attached, links, status)
	link_picker.item_selected.connect(func(index):
		if index > 0 and link_picker.get_item_metadata(index) not in links:
			links.append(link_picker.get_item_metadata(index))
			_dirty(status)
			_note_links(attached, links, status)
		link_picker.select(0))

func _note_links(host: VBoxContainer, links: Array, status: Label) -> void:
	_clear(host)
	for ref: String in links:
		var title := _known_title(ref)
		if title.is_empty():
			continue
		var row := HBoxContainer.new()
		host.add_child(row)
		_links(row, [ref])
		row.add_child(ValUIStyle.button("Remove link", func(): links.erase(ref); _dirty(status); _note_links(host, links, status)))

func _dirty(status: Label) -> void:
	note_dirty = true
	status.text = "Editing · preserved when you leave this page"

func flush_note() -> void:
	if note_dirty and recorder != null and not note_fields.is_empty():
		note_dirty = false
		recorder.save_note(note_fields.id, note_fields.title.text, note_fields.body.text,
			note_fields.tags.text, note_fields.pin.button_pressed, note_fields.links)

func _delete_note() -> void:
	if not note_fields.is_empty():
		note_dirty = false
		recorder.delete_note(note_fields.id)
		selection.erase("Notes")
		_show_details()

func _toggle_debug() -> void:
	if demo == null:
		return
	if debug_panel.visible:
		debug_panel.hide()
		return
	_clear(debug_panel)
	var row := HBoxContainer.new()
	debug_panel.add_child(row)
	var picker := OptionButton.new()
	for action: String in ValKnowledgeDemo.ACTIONS:
		picker.add_item(action)
	row.add_child(picker)
	var status := _label(row, "Noncanonical records")
	status.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(ValUIStyle.button("Record", func():
		flush_note()
		status.text = "Recorded · " + ValChronicleRecorder.date(demo.elapsed) if demo.trigger(picker.selected) else "Already recorded or requires prior knowledge."
	))
	row.add_child(ValUIStyle.button("Save demo", func():
		flush_note()
		var result := ValSave3D.write({"records": recorder.snapshot(), "clock": demo.elapsed, "serial": demo.serial}, "user://chronicle_knowledge_demo.cfg")
		status.text = "Saved demo." if result == OK else "Save failed."
	))
	row.add_child(ValUIStyle.button("Load demo", func():
		flush_note()
		var data := ValSave3D.read("user://chronicle_knowledge_demo.cfg")
		if recorder.restore(data.get("records")):
			demo.elapsed = float(data.clock)
			demo.serial = int(data.serial)
			_show_details()
			status.text = "Loaded demo."
	))
	row.add_child(ValUIStyle.button("Reset", func():
		var target := section
		var new_demo := ValKnowledgeDemo.new()
		bind(new_demo.recorder, new_demo)
		navigate(target)
	))
	debug_panel.show()

func _refresh_legacy() -> void:
	if section == "Legacy":
		_show_details()

func _show_more() -> void:
	rendered_list_limit += 120
	_list_entries()

func _quest_backlinks(host: Control, target: String) -> void:
	if recorder == null:
		return
	for ref: String in recorder.records:
		if target in recorder.records[ref].links:
			_links(host, [ref])
