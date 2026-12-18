extends Node3D

@onready var player: ValPlayer3D = $Player
@onready var camera: ValFixedCamera = $Camera
@onready var world = $World

func _enter_tree() -> void:
	for binding in [["move_left", KEY_A], ["move_right", KEY_D], ["move_forward", KEY_W],
			["move_back", KEY_S], ["dodge", KEY_SPACE]]:
		if not InputMap.has_action(binding[0]):
			InputMap.add_action(binding[0])
			var event := InputEventKey.new()
			event.physical_keycode = binding[1]
			InputMap.action_add_event(binding[0], event)

func _ready() -> void:
	player.view = camera
	camera.target = player
	camera.snap()
