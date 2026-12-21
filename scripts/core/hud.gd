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

func bind_actor(combat: ValPlayerCombat3D, discoveries: Dictionary) -> void:
	actor = combat
	menu_discoveries = discoveries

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
	menu.discoveries = menu_discoveries
	if not menu.visible or not get_tree().paused:
		if actor.charging or actor.guarding:
			actor._cancel_actions()
		get_tree().paused = true
		menu.show()
		if not reduced_motion:
			menu.modulate.a = 0.0
			menu.create_tween().tween_property(menu, "modulate:a", 1.0, 0.13)
	menu.show_page(page)
	menu.tabs[page].grab_focus()

func close_menu() -> void:
	if menu != null and menu.visible:
		menu.close_page()
		menu.hide()
		get_tree().paused = false

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("journal"):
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
