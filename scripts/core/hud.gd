class_name ValHud3D
extends CanvasLayer

const HEALTH := preload("res://ui/HUD/resources/health.tres")
const ENERGY := preload("res://ui/HUD/resources/energy.tres")
const EXPERIENCE_SHADER := preload("res://ui/HUD/resources/experience.gdshader")

var health_bar: ValResourceBar
var energy_bar: ValResourceBar
var xp_bar: ValResourceBar
var status: Label
var hint: Label
var level_label: Label
var journal: AcceptDialog
var journal_button: Button
var journal_content: Label

func _ready() -> void:
	var screen := Control.new()
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health_bar = _bar(screen, HEALTH, Vector2(24, 19))
	energy_bar = _bar(screen, ENERGY, Vector2(24, 50))
	status = Label.new()
	status.position = Vector2(26, 87)
	status.add_theme_font_size_override("font_size", 16)
	screen.add_child(status)
	hint = Label.new()
	screen.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_left = -380
	hint.offset_right = 380
	hint.offset_top = -67
	hint.offset_bottom = -31
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	journal_button = Button.new()
	journal_button.text = "Journal"
	journal_button.icon = preload("res://assets/HUD/journalicon.png")
	journal_button.add_theme_constant_override("icon_max_width", 20)
	screen.add_child(journal_button)
	journal_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	journal_button.offset_left = -122
	journal_button.offset_right = -24
	journal_button.offset_top = 20
	journal_button.offset_bottom = 54
	journal = AcceptDialog.new()
	journal.process_mode = Node.PROCESS_MODE_ALWAYS
	journal.title = "Discoveries"
	journal.exclusive = true
	add_child(journal)
	journal_content = Label.new()
	journal_content.custom_minimum_size = Vector2(350, 100)
	journal.add_child(journal_content)
	xp_bar = ValResourceBar.new()
	xp_bar.art = HEALTH
	xp_bar.show_icon = false
	xp_bar.vertical_crop = Vector2i(12, 12)
	xp_bar.stretch_to_size = true
	xp_bar.edge_width = 8
	var material := ShaderMaterial.new()
	material.shader = EXPERIENCE_SHADER
	xp_bar.palette_override = material
	screen.add_child(xp_bar)
	xp_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	xp_bar.offset_left = 58
	xp_bar.offset_right = -58
	xp_bar.offset_top = -24
	xp_bar.offset_bottom = -14
	level_label = Label.new()
	screen.add_child(level_label)
	level_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	level_label.offset_top = -43
	level_label.offset_bottom = -24
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.add_theme_font_size_override("font_size", 13)

func _bar(screen: Control, art: ValResourceArt, at: Vector2) -> ValResourceBar:
	var bar := ValResourceBar.new()
	bar.art = art
	bar.position = at
	screen.add_child(bar)
	return bar

func display_journal(entries: Dictionary) -> void:
	var lines := PackedStringArray()
	for title: String in entries.values():
		lines.append(title)
	journal_content.text = "The journal is empty." if lines.is_empty() else "\n".join(lines)
	journal.popup_centered()
