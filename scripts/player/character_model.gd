class_name ValCharacterModel3D
extends Node3D

## Import a GLB wrapper with a skeleton, animation player and named clips.
@export var body_model: PackedScene
@export var animation_player_path: NodePath
@export var animation_tree_path: NodePath
@export var equipment_socket_path: NodePath
@export var left_grip_path: NodePath
@export var equipment_model: PackedScene
signal appearance_changed

@export var appearance: ValCharacterAppearance3D = ValCharacterAppearance3D.new()
var layers: ValCharacterLayers3D
var body_instance: Node3D
var weapon_mount: Node3D
var left_grip: Node3D
var weapon_visual: Node3D
var held_definition: ValWeaponDefinition3D
var held_fallback := false
var visual_layers: Array[ValEquipmentVisual3D] = []
@onready var fallback_weapon := $MainHand/Sword as Node3D
var preview_only := false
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
		if preview_only and animator != null:
			_strip_preview_methods()
		if not equipment_socket_path.is_empty():
			var authored_socket := body.get_node_or_null(equipment_socket_path) as Node3D
			if authored_socket != null:
				socket = authored_socket
		if not left_grip_path.is_empty():
			var authored_left := body.get_node_or_null(left_grip_path) as Node3D
			if authored_left != null:
				left_grip = authored_left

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
	if animator == null and animation_state == null:
		weapon_mount.rotation.y = angle

func _strip_preview_methods() -> void:
	for library_name in animator.get_animation_library_list():
		var library := animator.get_animation_library(library_name)
		var replacement: AnimationLibrary
		for clip_name in library.get_animation_list():
			var clip := library.get_animation(clip_name)
			for index in clip.get_track_count():
				if clip.track_get_type(index) == Animation.TYPE_METHOD:
					if replacement == null:
						replacement = library.duplicate() as AnimationLibrary
					var safe := clip.duplicate() as Animation
					for track in safe.get_track_count():
						if safe.track_get_type(track) == Animation.TYPE_METHOD:
							safe.track_set_enabled(track, false)
					replacement.remove_animation(clip_name)
					replacement.add_animation(clip_name, safe)
					break
		if replacement != null:
			animator.remove_animation_library(library_name)
			animator.add_animation_library(library_name, replacement)

func show_state(state: StringName) -> void:
	if animation_state != null:
		if animation_state.get_current_node() != state:
			animation_state.travel(state)
	elif animator != null and animator.has_animation(state) and animator.current_animation != state:
		animator.play(state, 0.12)
