extends Node3D

const SIGNS := [
	["Flat grassland", Vector2(-3, 6)],
	["Rolling hills and cottage", Vector2(-7, -13)],
	["Forested slope", Vector2(9, -27)],
	["Valley and cave", Vector2(9, -40)],
	["Mountain pass", Vector2(-2, -61)]
]
@onready var world: ValWorld3D = $World
@onready var player: ValPlayer3D = $Player
@onready var camera: ValFixedCamera = $Camera

func _enter_tree() -> void:
	for binding in [["move_left", KEY_A], ["move_right", KEY_D], ["move_forward", KEY_W],
			["move_back", KEY_S], ["dodge", KEY_SPACE]]:
		if InputMap.has_action(binding[0]):
			continue
		InputMap.add_action(binding[0])
		var key := InputEventKey.new()
		key.physical_keycode = binding[1]
		InputMap.action_add_event(binding[0], key)

func _ready() -> void:
	world.terrain_style = world.terrain_style.duplicate()
	world.target = player
	player.view = camera
	camera.target = player
	player.get_node("Combat").set_physics_process(false)
	_place_player(Vector2(0, 8))
	for entry in SIGNS:
		var label := Label3D.new()
		label.text = entry[0]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size = 0.010
		label.modulate = Color("#e9ddc2")
		label.outline_modulate = Color("#272a23")
		var point: Vector2 = entry[1]
		label.position = Vector3(point.x, world.terrain.surface_height(world.map, point) + 1.45, point.y)
		label.add_to_group("benchmark_ground_anchor")
		label.set_meta("ground_offset", 1.45)
		add_child(label)
	_refresh()

func _place_player(point: Vector2) -> void:
	player.position = Vector3(point.x, world.terrain.surface_height(world.map, point) + 0.18, point.y)
	player.velocity = Vector3.ZERO
	world.update_at(player.position)
	camera.snap()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_1, KEY_2, KEY_3:
			world.terrain_style.vertex_spacing = event.physical_keycode - KEY_1 + 1
		KEY_F:
			world.terrain_style.flat_shading = not world.terrain_style.flat_shading
		KEY_C:
			world.terrain_style.color_variation = 0.0 if world.terrain_style.color_variation > 0.0 else 0.035
		KEY_V:
			world.terrain_style.roughness = 0.75 if world.terrain_style.roughness > 0.85 else 0.97
		KEY_MINUS, KEY_EQUAL:
			world.elevation_amplitude = clampf(world.elevation_amplitude +
				(0.15 if event.physical_keycode == KEY_EQUAL else -0.15), 0.4, 1.6)
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			camera.size = clampf(camera.size + (2.0 if event.physical_keycode == KEY_BRACKETRIGHT else -2.0), 12.0, 32.0)
			_refresh()
			return
		KEY_R:
			_place_player(Vector2(0, 8))
			return
		_:
			return
	_rebuild.call_deferred()

func _rebuild() -> void:
	world.rebuild_surface()
	for node: Node3D in get_tree().get_nodes_in_group("benchmark_ground_anchor"):
		var point := Vector2(node.position.x, node.position.z)
		node.position.y = world.terrain.surface_height(world.map, point) + float(node.get_meta("ground_offset", 0.0))
	_place_player(Vector2(player.position.x, player.position.z))
	_refresh()

func _refresh() -> void:
	$Overlay/Readout.text = ("Terrain benchmark  ·  %d m  ·  %s  ·  Variation %.3f  ·  Roughness %.2f  ·  Elevation %.2f\n"
		+ "WASD Walk  ·  1–3 Density  ·  F Shading  ·  C Variation  ·  V Roughness  ·  −/+ Elevation  ·  [ ] Zoom  ·  R Restart") % [
		world.terrain_style.vertex_spacing, "Flat" if world.terrain_style.flat_shading else "Smooth",
		world.terrain_style.color_variation, world.terrain_style.roughness, world.elevation_amplitude]
