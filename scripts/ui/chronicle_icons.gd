class_name ValChronicleIcons
extends RefCounted

const SYMBOLS := {
	"active": preload("res://assets/ui/chronicle/active.svg"),
	"tracked": preload("res://assets/ui/chronicle/tracked.svg"),
	"completed": preload("res://assets/ui/chronicle/completed.svg"),
	"branching": preload("res://assets/ui/chronicle/branching.svg"),
	"waiting": preload("res://assets/ui/chronicle/waiting.svg"),
	"unavailable": preload("res://assets/ui/chronicle/unavailable.svg"),
	"pin": preload("res://assets/ui/chronicle/pin.svg")
}
const LABELS := {"active": "Active", "tracked": "Tracked", "completed": "Completed",
	"branching": "Branching", "waiting": "Awaiting development", "unavailable": "Unavailable", "pin": "Pinned"}

static func image(texture: Texture2D, minimum := 21) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = Vector2(minimum, minimum)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon
