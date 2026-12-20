class_name ValCharacterModel3D
extends Node3D

## Import a GLB wrapper with a skeleton, animation player and named clips.
@export var body_model: PackedScene
@export var animation_player_path: NodePath
@export var animation_tree_path: NodePath
@export var equipment_socket_path: NodePath
@export var equipment_model: PackedScene
var weapon_mount: Node3D
var weapon_visual: Node3D
@onready var fallback_weapon := $MainHand/Sword as Node3D
var animator: AnimationPlayer
var animation_state: AnimationNodeStateMachinePlayback

func _ready() -> void:
	var socket: Node3D = $MainHand
	if body_model != null:
		var body := body_model.instantiate()
		add_child(body)
		$Coat.hide()
		$Head.hide()
		if not animation_player_path.is_empty():
			animator = body.get_node_or_null(animation_player_path) as AnimationPlayer
		if not animation_tree_path.is_empty():
			var tree := body.get_node_or_null(animation_tree_path) as AnimationTree
			if tree != null:
				tree.active = true
				animation_state = tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
		if not equipment_socket_path.is_empty():
			var authored_socket := body.get_node_or_null(equipment_socket_path) as Node3D
			if authored_socket != null:
				socket = authored_socket

	weapon_mount = Node3D.new()
	weapon_mount.name = "WeaponMount"
	socket.add_child(weapon_mount)
	fallback_weapon.reparent(weapon_mount, false)

func show_weapon(definition: ValWeaponDefinition3D, show_fallback: bool) -> void:
	if is_instance_valid(weapon_visual):
		weapon_mount.remove_child(weapon_visual)
		weapon_visual.queue_free()
		weapon_visual = null
	var model := definition.equipped_model if definition != null else (equipment_model if show_fallback else null)
	fallback_weapon.visible = show_fallback and model == null
	if model != null:
		weapon_visual = model.instantiate() as Node3D
		weapon_mount.add_child(weapon_visual)
		if definition != null:
			weapon_visual.transform = definition.grip_transform

func set_weapon_swing(angle: float) -> void:
	if animator == null and animation_state == null:
		weapon_mount.rotation.y = angle

func show_state(state: StringName) -> void:
	if animation_state != null:
		if animation_state.get_current_node() != state:
			animation_state.travel(state)
	elif animator != null and animator.has_animation(state) and animator.current_animation != state:
		animator.play(state, 0.12)
