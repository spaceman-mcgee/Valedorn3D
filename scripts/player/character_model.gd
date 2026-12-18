class_name ValCharacterModel3D
extends Node3D

## Import a GLB wrapper with a skeleton, animation player and named clips.
@export var body_model: PackedScene
@export var animation_player_path: NodePath
@export var animation_tree_path: NodePath
@export var equipment_socket_path: NodePath
@export var equipment_model: PackedScene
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
				$MainHand/Sword.reparent(socket, false)
	if equipment_model != null:
		socket.get_node("Sword").hide()
		socket.add_child(equipment_model.instantiate())

func show_state(state: StringName) -> void:
	if animation_state != null:
		if animation_state.get_current_node() != state:
			animation_state.travel(state)
	elif animator != null and animator.has_animation(state) and animator.current_animation != state:
		animator.play(state, 0.12)
