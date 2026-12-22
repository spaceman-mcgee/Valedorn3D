class_name ValResourceMeter
extends Control

var fill_color := Color("#a95a50")
var fraction := 1.0
var displayed := 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(false)

func set_resource(current: float, limit: float) -> void:
	fraction = clampf(current / limit, 0.0, 1.0) if limit > 0.0 else 0.0
	if not is_equal_approx(fraction, displayed):
		set_process(true)

func _process(delta: float) -> void:
	displayed = move_toward(displayed, fraction, delta * 6.5)
	queue_redraw()
	if is_equal_approx(displayed, fraction):
		set_process(false)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), ValUIStyle.BRONZE)
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), ValUIStyle.OBSIDIAN)
	draw_rect(Rect2(Vector2(3, 3), Vector2(maxf(0, size.x - 6) * displayed, maxf(0, size.y - 6))), fill_color)
