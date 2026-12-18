class_name ValCombatVisuals3D
extends RefCounted

static func pulse(parent: Node3D, center: Vector3, radius: float, color: Color, lifetime := 0.28) -> void:
	var visual := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = maxf(0.04, radius - 0.12)
	ring.outer_radius = radius
	ring.rings = 20
	ring.ring_segments = 6
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	visual.mesh = ring
	visual.material_override = material
	parent.add_child(visual)
	visual.global_position = center + Vector3.UP * 0.10
	visual.scale = Vector3(0.70, 0.55, 0.70)
	var tween := visual.create_tween()
	tween.tween_property(visual, "scale", Vector3(1, 0.08, 1), lifetime)
	tween.tween_callback(visual.queue_free)
