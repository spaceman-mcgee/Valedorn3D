class_name ValCharacterModel3D
extends Node3D

## Import a GLB wrapper with a skeleton, animation player and named clips.
@export var body_model: PackedScene
@export var animation_player_path: NodePath
@export var animation_tree_path: NodePath
@export var equipment_socket_path: NodePath
@export var left_grip_path: NodePath
@export var equipment_model: PackedScene
@export_group("Animation")
@export var clips: Dictionary[StringName, StringName] = {
	&"idle": &"idle_empty", &"idle_sword": &"idle_warrior",
	&"idle_bow": &"idle_ranger", &"walk": &"walking_empty",
}
@export_range(0.0, 1.0, 0.01) var locomotion_blend := 0.12
@export_range(0.0, 1.0, 0.01) var idle_blend := 0.16
@export_range(0.1, 4.0, 0.05) var walking_playback_speed := 1.0
@export_range(0.01, 1.0, 0.01) var movement_threshold := 0.12
const LOOP_STATES := [&"idle", &"idle_sword", &"idle_bow", &"walk"]
signal appearance_changed

@export var appearance: ValCharacterAppearance3D = ValCharacterAppearance3D.new()
var layers: ValCharacterLayers3D
var body_instance: Node3D
var weapon_mount: Node3D
var right_grip: Node3D
var left_grip: Node3D
var weapon_visual: Node3D
var held_definition: ValWeaponDefinition3D
var held_fallback := false
var visual_layers: Array[ValEquipmentVisual3D] = []
@onready var fallback_weapon := $MainHand/Sword as Node3D
var preview_only := false
var requested_state := &"idle"
var playing_state := &""
var walking := false
var blend_left := 0.0
var preview_bow: Node3D
var animator: AnimationPlayer
var animation_state: AnimationNodeStateMachinePlayback

func _ready() -> void:
	if appearance.body_model != null:
		body_model = appearance.body_model
		animation_player_path = appearance.animation_player_path
		animation_tree_path = appearance.animation_tree_path
		equipment_socket_path = appearance.equipment_sockets.get(&"main_hand", NodePath())
	var socket: Node3D = $MainHand
	left_grip = $LeftGrip
	body_instance = self
	if body_model != null:
		var body := body_model.instantiate() as Node3D
		body_instance = body
		add_child(body)
		for part in get_children():
			if part is MeshInstance3D:
				part.hide()
		if not animation_player_path.is_empty():
			animator = body.get_node_or_null(animation_player_path) as AnimationPlayer
		if not animation_tree_path.is_empty():
			var tree := body.get_node_or_null(animation_tree_path) as AnimationTree
			if tree != null:
				tree.active = not preview_only
				if not preview_only:
					animation_state = tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
		if animator != null:
			_configure_clips()
		if not equipment_socket_path.is_empty():
			var authored_socket := body.get_node_or_null(equipment_socket_path) as Node3D
			if authored_socket != null:
				socket = authored_socket
		if not left_grip_path.is_empty():
			var authored_left := body.get_node_or_null(left_grip_path) as Node3D
			if authored_left != null:
				left_grip = authored_left

	right_grip = socket
	weapon_mount = Node3D.new()
	weapon_mount.name = "WeaponMount"
	socket.add_child(weapon_mount)
	fallback_weapon.reparent(weapon_mount, false)
	layers = ValCharacterLayers3D.new()
	layers.appearance = appearance
	layers.model_root = body_instance
	add_child(layers)
	layers.apply_layers([])
	set_skin_tint(appearance.skin_color, false)
	show_state(&"idle")

func set_skin_tint(color: Color, notify := true) -> void:
	for path in ["Head", "Neck", "LeftHand", "RightHand"]:
		var part := get_node_or_null(path) as MeshInstance3D
		if part != null and body_instance == self:
			var material := StandardMaterial3D.new()
			material.albedo_color = color
			material.roughness = 0.94
			part.material_override = material
	if notify:
		appearance = appearance.duplicate() as ValCharacterAppearance3D
		appearance.skin_color = color
		layers.appearance = appearance
		appearance_changed.emit()

func show_layers(items: Array[ValEquipmentVisual3D]) -> void:
	if visual_layers != items:
		visual_layers = items.duplicate()
		layers.apply_layers(items)

func grip_socket(id: StringName) -> Node3D:
	if id == &"Grip.L":
		return left_grip
	if id == &"Grip.R":
		return right_grip
	var path: NodePath = appearance.equipment_sockets.get(id, NodePath())
	return body_instance.get_node_or_null(path) as Node3D if not path.is_empty() else null

func show_weapon(definition: ValWeaponDefinition3D, show_fallback: bool) -> void:
	if definition == held_definition and show_fallback == held_fallback:
		fallback_weapon.visible = show_fallback and weapon_visual == null
		return
	held_definition = definition
	held_fallback = show_fallback
	if is_instance_valid(weapon_visual):
		weapon_mount.remove_child(weapon_visual)
		weapon_visual.queue_free()
		weapon_visual = null
	var socket := grip_socket(definition.grip_socket) if definition != null else right_grip
	if socket == null:
		socket = right_grip
	if weapon_mount.get_parent() != socket:
		weapon_mount.reparent(socket, false)
	var model := definition.equipped_model if definition != null else (equipment_model if show_fallback else null)
	if definition != null and definition.visual_definition != null:
		model = definition.visual_definition.model_for(appearance.body_type)
	fallback_weapon.visible = show_fallback and model == null
	if model != null:
		weapon_visual = model.instantiate() as Node3D
		weapon_mount.add_child(weapon_visual)
		if definition != null:
			weapon_visual.transform = definition.grip_transform

func set_weapon_swing(angle: float) -> void:
	if animation_state == null and (animator == null or not animator.has_animation(clips.get(&"attack", &"attack"))):
		weapon_mount.rotation.y = angle

func _configure_clips() -> void:
	for library_name in animator.get_animation_library_list():
		var library := animator.get_animation_library(library_name)
		var replacement: AnimationLibrary
		for clip_name in library.get_animation_list():
			var qualified := clip_name if library_name.is_empty() else StringName("%s/%s" % [library_name, clip_name])
			var loop := LOOP_STATES.any(func(state): return clips.get(state) == qualified)
			var clip := library.get_animation(clip_name)
			if not loop and not preview_only:
				continue
			if replacement == null:
				replacement = library.duplicate() as AnimationLibrary
			var safe := clip.duplicate() as Animation
			if loop:
				safe.loop_mode = Animation.LOOP_LINEAR
			if preview_only:
				for track in safe.get_track_count():
					if safe.track_get_type(track) in [Animation.TYPE_METHOD, Animation.TYPE_AUDIO, Animation.TYPE_ANIMATION]:
						safe.track_set_enabled(track, false)
			replacement.remove_animation(clip_name)
			replacement.add_animation(clip_name, safe)
		if replacement != null:
			animator.remove_animation_library(library_name)
			animator.add_animation_library(library_name, replacement)

func _process(delta: float) -> void:
	blend_left = maxf(0.0, blend_left - delta)

func show_motion(horizontal_speed: float, action: StringName, has_bow: bool) -> void:
	var threshold := movement_threshold * (0.55 if walking else 1.0)
	walking = horizontal_speed >= threshold
	var idle := &"idle_bow" if has_bow else (&"idle_sword" if held_definition != null and held_definition.animation_profile == &"one_handed_sword" else &"idle")
	var fallback := &"walk" if walking else idle
	if not action.is_empty() and (animation_state != null or (animator != null and animator.has_animation(clips.get(action, action)))):
		show_state(action)
	else:
		show_state(fallback)

func show_state(state: StringName) -> void:
	requested_state = state
	if animation_state != null:
		if animation_state.get_current_node() != state:
			animation_state.travel(state)
		return
	if animator == null:
		return
	var clip: StringName = clips.get(state, state)
	if not animator.has_animation(clip):
		clip = clips.get(&"idle", &"idle")
	if not animator.has_animation(clip) or animator.current_animation == clip:
		return
	var blend := locomotion_blend if state == &"walk" or playing_state == &"walk" else idle_blend
	blend_left = blend if animator.is_playing() else 0.0
	animator.play(clip, blend, walking_playback_speed if state == &"walk" else 1.0)
	playing_state = state

func show_preview_bow(enabled: bool) -> void:
	if not preview_only or enabled == is_instance_valid(preview_bow):
		return
	if enabled:
		preview_bow = attach_bow()
	else:
		preview_bow.hide()
		preview_bow.queue_free()
		preview_bow = null


func attach_bow() -> ValModularBow3D:
	var bow := preload("res://scenes/ranged/bow.tscn").instantiate() as ValModularBow3D
	bow.data = preload("res://resources/ranged/training_bow.tres")
	var socket := grip_socket(bow.data.grip_socket)
	if socket == null:
		bow.free()
		return null
	bow.hand_mounted = true
	socket.add_child(bow)
	return bow
