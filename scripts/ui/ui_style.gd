class_name ValUIStyle
extends RefCounted

const THEME := preload("res://resources/ui/valedorn_theme.tres")
const OBSIDIAN := Color("#171C1A")
const CHARCOAL := Color("#262C27")
const BRONZE := Color("#8F7954")
const GOLD := Color("#C4AA76")
const IVORY := Color("#E3DCCB")
const PARCHMENT := Color("#CDBB97")
const CLASS_ACCENTS := {&"warrior": Color("#975548"), &"ranger": Color("#54784D"),
	&"magister": Color("#517FA8"), &"hierophant": Color("#8263A4")}
const RARITY_ACCENTS := {"Common": PARCHMENT}

static func label(value: String, variant := &"") -> Label:
	var node := Label.new()
	node.text = value
	if not variant.is_empty():
		node.theme_type_variation = variant
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

static func button(value: String, action: Callable) -> Button:
	var node := Button.new()
	node.text = value
	node.pressed.connect(action)
	return node
