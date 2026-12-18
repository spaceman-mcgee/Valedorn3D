extends Node3D

@export var width := 4.7
@export var depth := 3.8
@export var wall_color := Color("#ae9780")
@export var roof_color := Color("#694a3e")
@export var building_name := ""

func _ready() -> void:
	ValPropFactory3D.box(self, Vector3(width, 2.3, depth), Vector3(0, 1.15, 0), wall_color)
	for side in [-1.0, 1.0]:
		var panel := ValPropFactory3D.box(self,
			Vector3(width * 0.63, 0.20, depth + 0.53),
			Vector3(side * width * 0.24, 2.82, 0), roof_color, false)
		panel.rotation.z = -side * 0.45
	for x in [-width * 0.37, width * 0.37]:
		ValPropFactory3D.box(self, Vector3(0.16, 2.25, 0.12),
			Vector3(x, 1.15, depth * 0.5 + 0.04), Color("#4f3c2a"), false)
	ValPropFactory3D.box(self, Vector3(0.82, 1.6, 0.08),
		Vector3(0, 0.8, depth * 0.5 + 0.06), Color("#63462e"), false)
	for x in [-width * 0.23, width * 0.23]:
		ValPropFactory3D.box(self, Vector3(0.5, 0.57, 0.07),
			Vector3(x, 1.42, depth * 0.5 + 0.07), Color("#e6a862"), false)
	if not building_name.is_empty():
		var signpost := Label3D.new()
		signpost.text = building_name
		signpost.position = Vector3(0, 2.21, depth * 0.5 + 0.12)
		signpost.font_size = 36
		signpost.pixel_size = 0.009
		signpost.modulate = Color("#ffdcb4")
		add_child(signpost)
