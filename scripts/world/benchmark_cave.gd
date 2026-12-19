extends Node3D

func _ready() -> void:
	for side in [-1.0, 1.0]:
		var pier := ValPropFactory3D.box(self, Vector3(1.2, 2.8, 2.3),
			Vector3(side * 1.75, 1.32, 0.0), Color("#5d605b"))
		pier.rotation.y = side * 0.14
	var cap := ValPropFactory3D.box(self, Vector3(4.5, 0.67, 2.7), Vector3(0, 2.6, 0), Color("#76796d"), false)
	cap.rotation.z = -0.06
	ValPropFactory3D.box(self, Vector3(2.35, 2.35, 0.16), Vector3(0, 1.15, -1.02), Color("#20221e"))
