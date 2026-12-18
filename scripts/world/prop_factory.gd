class_name ValPropFactory3D
extends RefCounted

static func solid(parent: Node3D, mesh: PrimitiveMesh, position: Vector3, color: Color,
		collision_size := Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	parent.add_child(instance)
	if collision_size != Vector3.ZERO:
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = collision_size
		collider.shape = box
		instance.add_child(body)
		body.add_child(collider)
	return instance

static func box(parent: Node3D, size: Vector3, position: Vector3, color: Color, collides := true) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return solid(parent, mesh, position, color, size if collides else Vector3.ZERO)
