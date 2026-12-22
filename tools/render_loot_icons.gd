extends SceneTree
## Launch with a graphical Godot display. Pass item IDs after -- to render a subset.

func _initialize() -> void:
	call_deferred("render")

func render() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(256, 256)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var world := Node3D.new()
	viewport.add_child(world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#ccd4df")
	sky_material.sky_horizon_color = Color("#f1e9d8")
	sky_material.ground_horizon_color = Color("#afa597")
	sky_material.ground_bottom_color = Color("#544f4a")
	sky.sky_material = sky_material
	environment.environment.sky = sky
	environment.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("#e7e5dc")
	environment.environment.ambient_light_energy = 0.70
	world.add_child(environment)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-34, 34, 0)
	key.light_energy = 1.15
	world.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-22, -65, 0)
	fill.light_energy = 0.6
	world.add_child(fill)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 0.49
	camera.position = Vector3(0.27, 0.16, 1.2)
	world.add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	var selected := OS.get_cmdline_user_args()
	for id in selected:
		if ValLootLedger3D.CATALOG.item(id) == null:
			push_error("Unknown loot item: " + id)
			quit(1)
			return
	var status := 0
	for item in ValLootLedger3D.CATALOG.items:
		if not selected.is_empty() and item.id not in selected:
			continue
		var pivot := Node3D.new()
		world.add_child(pivot)
		item.visual.mount(pivot)
		pivot.rotation.y = -0.38
		await process_frame
		await RenderingServer.frame_post_draw
		var filename := "res://assets/items/icons/%s.png" % item.id
		var outcome := viewport.get_texture().get_image().save_png(filename)
		print(filename, " ", outcome)
		if outcome != OK:
			status = 1
		world.remove_child(pivot)
		pivot.queue_free()
	quit(status)
