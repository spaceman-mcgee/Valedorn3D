extends Node

const LOOT := preload("res://scenes/loot/pickup.tscn")
const SWORD := preload("res://resources/equipment/starter_sword.tres")
const PROP_SOURCE := "visual_benchmark"
@onready var game = get_parent()
@onready var lighting: ValWorldLighting3D = game.get_node("WorldLighting")
var trial_ledger := ValLootLedger3D.new()
var status: Label
var controls: VBoxContainer
var outline_limb: Material
var outline_string: Material
var arrow_overlay := true
var sliders: Dictionary = {}
var style: ValTrailStyle3D

func _ready() -> void:
	call_deferred("_setup")

func _setup() -> void:
	if not OS.is_debug_build():
		get_tree().quit()
		return
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	layer.add_child(panel)
	panel.theme = ValUIStyle.THEME
	panel.position = Vector2(24, 176)
	controls = VBoxContainer.new()
	panel.add_child(controls)
	controls.add_child(ValUIStyle.label("Visual benchmark", &"Section"))
	var presets := OptionButton.new()
	for title in ["Warm daylight", "Overcast", "Late sun"]:
		presets.add_item(title)
	controls.add_child(presets)
	presets.item_selected.connect(_preset)
	_slider("Camera size", 10, 14, 1, game.camera.size, func(v): game.camera.size = v)
	_slider("Camera elevation", 35, 65, 1, game.camera.pitch_degrees, func(v): game.camera.pitch_degrees = v)
	_slider("Sun direction", -180, 180, 1, lighting.sun_heading, func(v): lighting.sun_heading = v; lighting.apply_sun())
	_slider("Sun elevation", 20, 75, 1, lighting.sun_elevation, func(v): lighting.sun_elevation = v; lighting.apply_sun())
	_slider("Sun energy", 0, 2, 0.05, lighting.sun_energy, func(v): lighting.sun_energy = v; lighting.apply_sun())
	_slider("Ambient energy", 0, 1, 0.05, 0.45, func(v): lighting.environment.environment.ambient_light_energy = v)
	style = preload("res://resources/presentation/arrow_trail.tres").duplicate() as ValTrailStyle3D
	_slider("Trail width", 0.01, 0.07, 0.002, style.width, func(v): style.width = v)
	_slider("Trail lifetime", 0.06, 0.18, 0.005, style.duration, func(v): style.duration = v)
	var aa := OptionButton.new()
	for title in ["MSAA off", "MSAA 2×", "MSAA 4×", "MSAA 8×"]:
		aa.add_item(title)
	aa.select(lighting.msaa)
	controls.add_child(aa)
	aa.item_selected.connect(func(index): lighting.msaa = index; lighting.apply_quality())
	var enhanced := CheckButton.new()
	enhanced.text = "Equipment readability"
	enhanced.button_pressed = true
	controls.add_child(enhanced)
	enhanced.toggled.connect(_enhancements)
	status = ValUIStyle.label("", &"Muted")
	controls.add_child(status)
	game._place_player(Vector3(-2, 0.15, 28))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var bow: ValModularBow3D = game.combat.training_bow
	if is_instance_valid(bow):
		outline_limb = bow.limb_overlay
		outline_string = bow.string_overlay
	game._place_player(Vector3(-3, 0.15, 34.9))
	_place_fixtures()

func _process(_delta: float) -> void:
	if status != null and Engine.get_process_frames() % 15 == 0:
		var fps := Engine.get_frames_per_second()
		status.text = "%s · %d fps · %.1f ms/frame" % [RenderingServer.get_current_rendering_method(), fps, 1000.0 / maxf(1.0, fps)]
	var bow: ValModularBow3D = game.combat.training_bow
	if is_instance_valid(bow) and style != null and is_instance_valid(bow.arrow):
		bow.arrow.trail_style = style
		var visual := bow.arrow.get_node_or_null("Readability") as Node3D
		if visual != null:
			visual.visible = arrow_overlay

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F4 and controls != null:
		controls.get_parent().visible = not controls.get_parent().visible
		get_viewport().set_input_as_handled()

func _enhancements(enabled: bool) -> void:
	arrow_overlay = enabled
	var bow: ValModularBow3D = game.combat.training_bow
	if is_instance_valid(bow):
		bow.string_mesh.material_overlay = outline_string if enabled else null
		if bow.body_mesh != null:
			bow.body_mesh.material_overlay = outline_limb if enabled else null

func _preset(index: int) -> void:
	lighting.sun_energy = [1.0, 0.68, 0.94][index]
	lighting.sun_color = [Color("#fff1da"), Color("#f2f1ea"), Color("#ffdfb8")][index]
	lighting.sun_elevation = [50.0, 55.0, 31.0][index]
	lighting.environment.environment.ambient_light_energy = [0.45, 0.61, 0.43][index]
	lighting.apply_sun()
	for pair in [["Sun energy", lighting.sun_energy], ["Ambient energy", lighting.environment.environment.ambient_light_energy], ["Sun elevation", lighting.sun_elevation]]:
		sliders[pair[0]].value = pair[1]

func _slider(title: String, low: float, high: float, step_size: float, value: float, callback: Callable) -> void:
	var row := HBoxContainer.new()
	controls.add_child(row)
	var label := ValUIStyle.label(title, &"Muted")
	row.add_child(label)
	label.custom_minimum_size.x = 142
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step_size
	slider.value = value
	slider.custom_minimum_size.x = 92
	row.add_child(slider)
	sliders[title] = slider
	var readout := ValUIStyle.label("%.3f" % value, &"Muted")
	row.add_child(readout)
	slider.value_changed.connect(func(v): readout.text = "%.3f" % v; callback.call(v))

func _place_fixtures() -> void:
	var fixtures := Node3D.new()
	game.add_child(fixtures)
	var plinth := Vector3(-6, 0.08, 36)
	ValPropFactory3D.box(fixtures, Vector3(1.25, 0.38, 0.72), plinth, Color("#65513c"), false)
	var sword := SWORD.equipped_model.instantiate() as Node3D
	fixtures.add_child(sword)
	sword.position = plinth + Vector3.UP * 0.29
	sword.rotation_degrees = Vector3(75, 15, 0)
	var items: Array[Dictionary] = []
	for id in ["gold", "silver", "bronze", "ruby", "emerald", "sapphire"]:
		items.append({"id": id, "amount": 1})
	trial_ledger.resolve(PROP_SOURCE, items)
	for index in items.size():
		var item := ValLootLedger3D.CATALOG.item(items[index].id)
		var pickup := LOOT.instantiate() as ValLootPickup3D
		fixtures.add_child(pickup)
		var point := Vector3(-7 + index * 0.56, 0.1, 37.3)
		pickup.setup(item, trial_ledger, game.player, PROP_SOURCE, index, point, point, false)
		pickup.attraction_radius = 0.0
	var tree := CylinderMesh.new()
	tree.top_radius = 0.08
	tree.bottom_radius = 0.17
	tree.height = 1.8
	ValPropFactory3D.solid(fixtures, tree, Vector3(-7.8, 0.9, 37.5), Color("#655347"))
	var crown := SphereMesh.new()
	crown.radius = 0.77
	crown.height = 1.55
	crown.radial_segments = 7
	crown.rings = 4
	ValPropFactory3D.solid(fixtures, crown, Vector3(-7.8, 2.05, 37.5), Color("#596c45"))
	var rock := SphereMesh.new()
	rock.radius = 0.38
	rock.height = 0.48
	rock.radial_segments = 6
	rock.rings = 3
	ValPropFactory3D.solid(fixtures, rock, Vector3(-5.6, 0.20, 39), Color("#77766a"))
