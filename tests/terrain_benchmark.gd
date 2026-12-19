extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func _settle() -> void:
	for frame in 12:
		await physics_frame

func run() -> void:
	change_scene_to_file("res://scenes/testing/terrain_benchmark.tscn")
	await scene_changed
	var game := current_scene
	var world := game.get_node("World") as ValWorld3D
	var player := game.get_node("Player") as ValPlayer3D
	var camera := game.get_node("Camera") as ValFixedCamera
	var map := world.map
	if absf(map.height_at(Vector2(-10, -18))) > 0.001 or not map.protected(Vector2(-10, -18)) \
			or map.height_at(Vector2(17, -66)) - map.height_at(Vector2(0, -61)) < 9.0 \
			or map.road_distance(Vector2(7, -34)) > 0.01:
		fail("Cottage pad, ridge elevation, or authored winding road is wrong")
		return
	for spacing in [1, 2, 3]:
		world.terrain_style.vertex_spacing = spacing
		world.terrain_style.flat_shading = spacing != 2
		game._place_player(Vector2(3, -46))
		game._rebuild()
		await _settle()
		for sample in [Vector2(3, -48.01), Vector2(3, -47.99), Vector2(5.6, -49.4), Vector2(11.1, -44.2)]:
			var query := PhysicsRayQueryParameters3D.create(Vector3(sample.x, 45, sample.y),
				Vector3(sample.x, -30, sample.y), 1)
			# Exclude the authored cave shell. The sample measures ground under it.
			var exclusions: Array[RID] = []
			for child in game.get_node("Cave").find_children("*", "StaticBody3D", true, false):
				exclusions.append(child.get_rid())
			query.exclude = exclusions
			var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
			if hit.is_empty() or absf(hit.position.y - world.terrain.surface_height(map, sample)) > 0.015:
				fail("Render-height/collision mismatch at %s with %d m spacing" % [sample, spacing])
				return
		if not player.is_on_floor():
			fail("Player lost floor contact after rebuild")
			return
	world.elevation_amplitude = 1.6
	game._place_player(Vector2(0.45, -61.0))
	game._rebuild()
	await _settle()
	var start := player.global_position
	Input.action_press("move_forward")
	Input.action_press("move_right")
	for frame in 130:
		await physics_frame
	Input.action_release("move_forward")
	Input.action_release("move_right")
	if player.position.z > start.z - 7.0 or not player.is_on_floor():
		fail("Camera-relative input could not traverse the mountain pass and chunk seam")
		return
	var screen := camera.unproject_position(player.position + Vector3.UP * 0.9)
	if not player.get_viewport().get_visible_rect().has_point(screen):
		fail("Player left the camera viewport during pass traversal")
		return
	print("PASS terrain benchmark. Three spacings, both normal modes, ray/collision alignment, pass traversal and camera framing.")
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
