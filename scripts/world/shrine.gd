extends Node3D

func _ready() -> void:
	ValPropFactory3D.box(self, Vector3(3.2, 0.24, 2.8), Vector3(0, 0.06, 0), Color("#636964"), false)
	for x in [-1.05, 1.05]:
		ValPropFactory3D.box(self, Vector3(0.46, 2.7, 0.48), Vector3(x, 1.35, -0.46), Color("#70736d"))
	ValPropFactory3D.box(self, Vector3(2.6, 0.38, 0.52), Vector3(0, 2.65, -0.46), Color("#85867b"), false)
	var gem := SphereMesh.new()
	gem.radius = 0.32
	gem.height = 0.90
	gem.radial_segments = 5
	gem.rings = 2
	ValPropFactory3D.solid(self, gem, Vector3(0, 1.0, -0.45), Color("#72dbbc"))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 1.1, 0)
	light.light_color = Color("#8ceccb")
	light.omni_range = 3.0
	add_child(light)
