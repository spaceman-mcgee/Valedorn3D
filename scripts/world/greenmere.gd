extends Node3D

func _ready() -> void:
	for offset in [-5.0, 5.0]:
		ValPropFactory3D.box(self, Vector3(0.14, 0.95, 0.14), Vector3(offset, 0.48, 4), Color("#5e4230"))
		var light := OmniLight3D.new()
		light.position = Vector3(offset, 1.15, 4)
		light.light_color = Color("#ecb46f")
		light.light_energy = 1.7
		light.omni_range = 6.0
		add_child(light)
	for index in 8:
		ValPropFactory3D.box(self, Vector3(0.16, 0.95, 0.16),
			Vector3(7.0 + index * 0.92, 0.48, -10.0), Color("#67533a"))
	ValPropFactory3D.box(self, Vector3(6.6, 0.14, 0.16), Vector3(10.2, 0.61, -10.0), Color("#775e3f"))
	for index in 5:
		var log_mesh := CylinderMesh.new()
		log_mesh.height = 2.8
		log_mesh.top_radius = 0.20
		log_mesh.bottom_radius = 0.24
		log_mesh.radial_segments = 7
		var log_visual := ValPropFactory3D.solid(self, log_mesh,
			Vector3(9.5 + index * 0.42, 0.24, -12.0), Color("#71523b"))
		log_visual.rotation.x = PI / 2.0
