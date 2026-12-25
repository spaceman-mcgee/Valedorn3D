class_name ValCharacterPreview
extends SubViewportContainer

const VISUAL := preload("res://scenes/player/character_visual.tscn")
@onready var stage := $Viewport as SubViewport
@onready var pivot := $Viewport/Stage/Pivot as Node3D
@onready var camera := $Viewport/Stage/Camera as Camera3D
var model: ValCharacterModel3D
var yaw := 2.65
var pitch := 0.12
var zoom := 2.64
var dragging := false

func bind_source(source: ValCharacterModel3D) -> void:
	model = VISUAL.instantiate() as ValCharacterModel3D
	model.preview_only = true
	model.appearance = source.appearance
	model.body_model = source.body_model
	model.equipment_socket_path = source.equipment_socket_path
	model.left_grip_path = source.left_grip_path
	model.clips = source.clips.duplicate()
	model.idle_blend = source.idle_blend
	model.equipment_model = source.equipment_model
	model.animation_player_path = source.animation_player_path
	# The preview explicitly uses its idle clip and never drives the gameplay tree.
	pivot.add_child(model)
	model.show_state(&"idle")
	source.appearance_changed.connect(func(): model.set_skin_tint(source.appearance.skin_color, false))
	reset_view()

func reflect_equipment(equipment: ValPlayerEquipment3D) -> void:
	model.show_weapon(equipment.active_weapon, equipment.uses_placeholder_weapon())
	model.show_layers(equipment.training_layers)
	model.show_preview_bow(equipment.training_bow_held)
	model.show_motion(0.0, &"", equipment.training_bow_held)

func set_active(active: bool) -> void:
	dragging = false
	stage.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if active else SubViewport.UPDATE_DISABLED
	model.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	set_process(active)

func reset_view() -> void:
	yaw = 2.65
	pitch = 0.12
	zoom = 2.64

func _ready() -> void:
	set_process(false)

func _process(delta: float) -> void:
	var blend := 1.0 - exp(-delta * 15.0)
	pivot.rotation.y = lerp_angle(pivot.rotation.y, yaw, blend)
	camera.size = lerpf(camera.size, zoom, blend)
	var focus := Vector3(0, lerpf(1.55, 0.94, smoothstep(0.6, 2.64, camera.size)), 0)
	var desired := focus + Vector3(0, sin(pitch), cos(pitch)) * 4.5
	camera.position = camera.position.lerp(desired, blend)
	if camera.position.distance_to(focus) > 0.1:
		camera.look_at(focus)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				dragging = event.pressed
				accept_event()
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					zoom = clampf(zoom + (-0.24 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.24), 0.6, 3.8)
					accept_event()
	elif event is InputEventMouseMotion and dragging:
		if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			dragging = false
			return
		yaw += event.relative.x * 0.008
		pitch = clampf(pitch - event.relative.y * 0.006, -0.22, 0.62)
		accept_event()
