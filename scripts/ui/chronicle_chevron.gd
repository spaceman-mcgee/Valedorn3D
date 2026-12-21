extends Button

var expanded := false

func _ready() -> void:
	theme_type_variation = &"ChronicleRow"
	custom_minimum_size = Vector2(34, 31)
	tooltip_text = "Collapse" if expanded else "Expand"
	resized.connect(queue_redraw)

func _draw() -> void:
	var middle := size * 0.5
	var points := PackedVector2Array([Vector2(-4, -7), Vector2(3, 0), Vector2(-4, 7)])
	if expanded:
		points = PackedVector2Array([Vector2(-7, -3), Vector2(0, 4), Vector2(7, -3)])
	for index in points.size():
		points[index] += middle
	draw_polyline(points, ValUIStyle.GOLD, 1.6, true)
