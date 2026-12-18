extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://scenes/core/game.tscn")
	await scene_changed
	var game := current_scene
	var player := game.get_node("Player") as ValPlayer3D
	var world := game.get_node("World") as ValWorld3D
	var camera := game.get_node("Camera") as ValFixedCamera
	for index in 12:
		await physics_frame
	if not player.is_on_floor() or world.chunks.size() != 9:
		fail("Spawn floor collision or preload ring missing")
		return
	var position_before := player.global_position
	Input.action_press("move_forward")
	for index in 36:
		await physics_frame
	Input.action_release("move_forward")
	var motion := player.global_position - position_before
	if motion.length() < 1.8 or motion.normalized().dot(camera.ground_direction(Vector2.UP)) < 0.95:
		fail("Camera-relative movement or floor collision failed")
		return
	var seed_map := ValGeography3D.new(world.seed_value)
	var probe := Vector2(39, -67)
	if not is_equal_approx(seed_map.height_at(probe), world.map.height_at(probe)):
		fail("Seeded height changed")
		return
	var identity := player.get_instance_id()
	player.global_position = Vector3(4, 3, -51)
	for index in 80:
		await physics_frame
	if identity != player.get_instance_id() or world.chunks.has(Vector2i(0, 1)) or not player.is_on_floor():
		fail("Chunk loading lost the persistent player or left a collision gap")
		return
	print("PASS world smoke. %d loaded chunks, peak chunk %.2f ms, %d nodes" % [
		world.chunks.size(), world.generation_peak_ms, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
