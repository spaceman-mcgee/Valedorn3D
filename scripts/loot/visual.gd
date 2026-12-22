class_name ValLootVisual3D
extends Resource

@export var model: PackedScene
@export var orientation := Quaternion.IDENTITY
@export var display_height := 0.30
@export var model_scale := 1.0
@export var center_offset := Vector3.ZERO
@export var ground_clearance := 0.015
@export var spin_axis := Vector3.UP
@export var icon: Texture2D

func mount(pivot: Node3D) -> float:
	if model == null:
		return 0.0
	var wrapper := Node3D.new()
	pivot.add_child(wrapper)
	var instance := model.instantiate() as Node3D
	if instance == null:
		wrapper.queue_free()
		return 0.0
	wrapper.add_child(instance)
	wrapper.quaternion = orientation.normalized()
	var bounds := AABB()
	var found := false
	for child in wrapper.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null:
			continue
		var local_bounds: AABB = (pivot.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
		bounds = bounds.merge(local_bounds) if found else local_bounds
		found = true
	var factor := display_height * model_scale / maxf(0.001, bounds.size.y)
	wrapper.scale = Vector3.ONE * factor
	wrapper.position = -bounds.get_center() * factor + center_offset
	return maxf(0.0, bounds.size.y * factor * 0.5 - center_offset.y + ground_clearance)
