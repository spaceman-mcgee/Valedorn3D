class_name ValTargeting3D
extends RefCounted

static func visible(origin: Vector3, destination: Vector3, space: PhysicsDirectSpaceState3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(origin + Vector3.UP * 0.8, destination + Vector3.UP * 0.8, 1)
	return space.intersect_ray(query).is_empty()

static func strike(actor: Node3D, center: Vector3, reach: float, damage: float,
		direction := Vector3.ZERO, arc_cos := -1.0, push := 0.0) -> int:
	var landed := 0
	for node in actor.get_tree().get_nodes_in_group("damage_target"):
		var target := node as Node3D
		var offset := target.global_position - center
		if absf(offset.y) > 1.25:
			continue
		offset.y = 0.0
		if offset.length() > reach or (not direction.is_zero_approx() and direction.dot(offset.normalized()) < arc_cos):
			continue
		if visible(actor.global_position, target.global_position, actor.get_world_3d().direct_space_state):
			if target.receive_hit(damage, offset.normalized() * push):
				landed += 1
	return landed
