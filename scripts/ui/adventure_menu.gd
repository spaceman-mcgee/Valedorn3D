class_name ValAdventureMenu
extends PanelContainer

const PREVIEW := preload("res://scenes/ui/character_preview.tscn")
const TRAINING_ARMOR := preload("res://resources/ui/training_cuirass.tres")
const SLOT_TITLES := ["Headpiece", "Chestpiece", "Gauntlets", "Greaves", "Boots", "Main Hand", "Off Hand"]

signal close_requested
var combat: ValPlayerCombat3D
var source: ValCharacterModel3D
var preview: ValCharacterPreview
var character: HBoxContainer
var journal: HBoxContainer
var tabs: Array[Button] = []
var class_title: Label
var equipped_label: Label
var stats: Label
var item_title: Label
var item_kind: Label
var item_description: Label
var item_action: Button
var item_slot: Button
var discoveries := {}
var selected_discovery := ""
var journal_list: VBoxContainer
var entry_title: Label
var entry_body: Label
var armor_slot: Label
var training_buttons: HBoxContainer
var current_page := 0
var displayed_weapon: ValWeaponDefinition3D
var title: Label
var temporary_skin := false
var item_selected := true

func build(actor: ValPlayerCombat3D) -> void:
	combat = actor
	source = actor.avatar.get_node("Visual") as ValCharacterModel3D
	theme = ValUIStyle.THEME
	theme_type_variation = &"MenuSurface"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margins := MarginContainer.new()
	for side in ["left", "right"]:
		margins.add_theme_constant_override("margin_" + side, 54)
	for side in ["top", "bottom"]:
		margins.add_theme_constant_override("margin_" + side, 30)
	add_child(margins)
	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", 18)
	margins.add_child(frame)
	var header := HBoxContainer.new()
	frame.add_child(header)
	title = ValUIStyle.label("Character", &"Heading")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	for index in 2:
		var tab := ValUIStyle.button(["Inventory", "Journal"][index], show_page.bind(index))
		tab.toggle_mode = true
		tab.custom_minimum_size.x = 132
		tabs.append(tab)
		header.add_child(tab)
	var close_button := ValUIStyle.button("Close   Esc", func(): close_requested.emit())
	close_button.custom_minimum_size.x = 120
	header.add_child(close_button)
	frame.add_child(HSeparator.new())
	_build_character(frame)
	_build_journal(frame)
	combat.equipment.changed.connect(_equipment_changed)
	show_page(0)

func _column(parent: Control, ratio := 1.0) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = ratio
	parent.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	return column

func _scroll(parent: Control) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(scroll)
	var entries := VBoxContainer.new()
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(entries)
	return entries

func _build_character(frame: VBoxContainer) -> void:
	character = HBoxContainer.new()
	character.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(character)
	var left := _column(character, 1.15)
	var banner := HBoxContainer.new()
	left.add_child(banner)
	class_title = ValUIStyle.label("", &"Section")
	class_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.add_child(class_title)
	banner.add_child(ValUIStyle.button("Reset view", func(): preview.reset_view()))
	preview = PREVIEW.instantiate() as ValCharacterPreview
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(preview)
	preview.bind_source(source)
	left.add_child(ValUIStyle.label("Drag to rotate  ·  Scroll to zoom", &"Muted"))
	var right_shell := _column(character)
	var right := _scroll(right_shell)
	right.add_child(ValUIStyle.label("Equipment", &"Section"))
	var slot_grid := GridContainer.new()
	slot_grid.columns = 2
	right.add_child(slot_grid)
	for slot in SLOT_TITLES:
		var slot_panel := PanelContainer.new()
		slot_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_grid.add_child(slot_panel)
		var row := VBoxContainer.new()
		slot_panel.add_child(row)
		row.add_child(ValUIStyle.label(slot, &"Muted"))
		var value := ValUIStyle.label("Empty")
		row.add_child(value)
		if slot == "Main Hand":
			equipped_label = value
		elif slot == "Chestpiece":
			armor_slot = value
	right.add_child(HSeparator.new())
	right.add_child(ValUIStyle.label("Inventory", &"Section"))
	var item_row := HBoxContainer.new()
	right.add_child(item_row)
	item_slot = ValUIStyle.button("", _inspect_weapon)
	item_slot.expand_icon = true
	item_slot.custom_minimum_size = Vector2(90, 90)
	item_row.add_child(item_slot)
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item_row.add_child(detail)
	item_title = ValUIStyle.label("", &"Section")
	item_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(item_title)
	item_kind = ValUIStyle.label("", &"Muted")
	item_kind.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(item_kind)
	item_description = ValUIStyle.label("")
	item_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(item_description)
	stats = ValUIStyle.label("", &"Muted")
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(stats)
	item_action = ValUIStyle.button("Equip", _toggle_weapon)
	right.add_child(item_action)
	training_buttons = HBoxContainer.new()
	right.add_child(training_buttons)
	training_buttons.add_child(ValUIStyle.button("Test cuirass", _toggle_fixture))
	training_buttons.add_child(ValUIStyle.button("Preview skin tone", _preview_skin))

func _build_journal(frame: VBoxContainer) -> void:
	journal = HBoxContainer.new()
	journal.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(journal)
	var list := _column(journal, 0.54)
	list.add_child(ValUIStyle.label("Discoveries", &"Section"))
	journal_list = _scroll(list)
	var right := _column(journal)
	var details := _scroll(right)
	entry_title = ValUIStyle.label("", &"Heading")
	entry_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(entry_title)
	entry_body = ValUIStyle.label("", &"Muted")
	entry_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(entry_body)

func show_page(page: int) -> void:
	current_page = page
	if page != 0 and temporary_skin:
		preview.model.set_skin_tint(source.appearance.skin_color, false)
		temporary_skin = false
	title.text = "Character" if page == 0 else "Adventurer’s Journal"
	character.visible = page == 0
	journal.visible = page == 1
	for index in tabs.size():
		tabs[index].set_pressed_no_signal(index == page)
	preview.set_active(is_visible_in_tree() and page == 0)
	if page == 0:
		_equipment_changed()
	else:
		refresh_journal()

func close_page() -> void:
	preview.set_active(false)
	if temporary_skin:
		preview.model.set_skin_tint(source.appearance.skin_color, false)
		temporary_skin = false

func _equipment_changed() -> void:
	if not is_visible_in_tree() or current_page != 0:
		return
	displayed_weapon = combat.profile.starting_weapon
	preview.reflect_equipment(combat.equipment)
	var equipped := combat.equipment.active_weapon
	class_title.text = combat.profile.label
	var class_color: Color = ValUIStyle.CLASS_ACCENTS[combat.class_id]
	class_title.add_theme_color_override("font_color", class_color.lightened(0.52))
	equipped_label.text = equipped.display_name if equipped != null else "Empty"
	training_buttons.visible = combat.training
	armor_slot.text = "Test cuirass" if not combat.equipment.training_layers.is_empty() else "Empty"
	item_slot.visible = displayed_weapon != null
	item_slot.icon = displayed_weapon.icon if displayed_weapon != null else null
	item_slot.text = "◇" if item_slot.icon == null else ""
	_update_item_detail()

func _inspect_weapon() -> void:
	item_selected = true
	_update_item_detail()

func _update_item_detail() -> void:
	var item := displayed_weapon if item_selected else null
	item_title.text = item.display_name if item != null else "No items"
	item_kind.text = "%s  ·  %s  ·  Main Hand  ·  1 owned" % [item.rarity, item.weapon_type] if item != null else ""
	item_description.text = item.description if item != null else "This profile has no registered inventory items."
	item_action.visible = item != null
	stats.text = ""
	if item == null:
		return
	var equipped := combat.equipment.active_weapon
	item_kind.add_theme_color_override("font_color", ValUIStyle.RARITY_ACCENTS.get(item.rarity, ValUIStyle.PARCHMENT))
	item_slot.tooltip_text = "%s\n%s · %s\n%s" % [item.display_name, item.rarity, item.weapon_type, item.description]
	item_action.text = "Unequip" if equipped == item else "Equip"
	stats.text = "Light damage  %.0f     Reach  %.1f m     Speed  ×%.2f" % [item.base_damage, item.attack_reach, item.attack_speed_multiplier]
	if equipped != null and equipped != item:
		stats.text += "\nCompared with %s  ·  Damage %+.0f  ·  Reach %+.1f m" % [
			equipped.display_name, item.base_damage - equipped.base_damage, item.attack_reach - equipped.attack_reach]

func _toggle_weapon() -> void:
	if displayed_weapon != null:
		combat.equipment.equip(&"" if combat.equipment.active_weapon == displayed_weapon else displayed_weapon.id)

func _toggle_fixture() -> void:
	if combat.training:
		combat.equipment.set_training_layer(TRAINING_ARMOR if combat.equipment.training_layers.is_empty() else null)

func _preview_skin() -> void:
	if combat.training:
		temporary_skin = not temporary_skin
		preview.model.set_skin_tint(Color("#8e5c44") if temporary_skin else source.appearance.skin_color, false)

func refresh_journal() -> void:
	for child in journal_list.get_children():
		journal_list.remove_child(child)
		child.queue_free()
	if discoveries.is_empty():
		journal_list.add_child(ValUIStyle.label("No discoveries recorded.", &"Muted"))
		entry_title.text = "The road ahead"
		entry_body.text = "Discoveries are recorded here after you visit and inspect them."
		selected_discovery = ""
		return
	if not discoveries.has(selected_discovery):
		selected_discovery = String(discoveries.keys().front())
	for id in discoveries:
		var key := String(id)
		var button := ValUIStyle.button(String(discoveries[id]), _select_discovery.bind(key))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.toggle_mode = true
		button.set_pressed_no_signal(key == selected_discovery)
		journal_list.add_child(button)
	_select_discovery(selected_discovery)

func _select_discovery(id: String) -> void:
	selected_discovery = id
	entry_title.text = discoveries[id]
	entry_body.text = "Recorded discovery"
	var index := discoveries.keys().find(id)
	for child in journal_list.get_children():
		if child is Button:
			child.set_pressed_no_signal(child.get_index() == index)
