extends SceneTree

func _initialize() -> void:
	call_deferred("run")

var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func run() -> void:
	change_scene_to_file("res://scenes/core/game.tscn")
	await scene_changed
	var game := current_scene
	var player: ValPlayer3D = game.player
	var visual := player.get_node("Visual") as ValCharacterModel3D
	if visual.animator == null:
		check(false, "Missing imported AnimationPlayer")
		quit(1)
		return
	for clip in [&"idle_empty", &"idle_warrior", &"idle_ranger", &"walking_empty"]:
		check(visual.animator.has_animation(clip) and visual.animator.get_animation(clip).loop_mode == Animation.LOOP_LINEAR, "Invalid loop " + String(clip))
	await physics_frame
	await physics_frame
	check(visual.animator.current_animation == &"idle_warrior", "Sword idle not selected")
	game.combat.equipment.equip(&"")
	await physics_frame
	await physics_frame
	check(visual.animator.current_animation == &"idle_empty", "Unequip did not select empty idle")
	Input.action_press("move_forward")
	await create_timer(0.25).timeout
	check(visual.animator.current_animation == &"walking_empty", "Real movement did not select walking")
	Input.action_release("move_forward")
	await create_timer(0.4).timeout
	check(visual.animator.current_animation == &"idle_empty", "Stopping did not select empty idle")
	game._place_player(Vector3(-2, 0.15, 28))
	await create_timer(0.4).timeout
	check(is_instance_valid(game.combat.training_bow) and visual.animator.current_animation == &"idle_ranger", "Ranger pad did not select bow idle")
	check(game.combat.training_bow.get_parent() == visual.left_grip, "Bow detached from grip")
	game.ui.open_menu(0)
	await process_frame
	await process_frame
	var preview: ValCharacterModel3D = game.ui.menu.preview.model
	check(preview.animator.current_animation == &"idle_ranger" and is_instance_valid(preview.preview_bow), "Inventory failed to show Ranger idle and bow")
	game.ui.close_menu()
	game.combat.set_training_bow(false)
	await physics_frame
	await physics_frame
	check(visual.animator.current_animation == &"idle_empty", "Stowing Ranger bow failed")
	game.combat.class_id = &"magister"
	await physics_frame
	await physics_frame
	check(visual.animator.current_animation == &"idle_empty", "Magister fallback failed")
	game.combat.class_id = &"hierophant"
	await physics_frame
	await physics_frame
	check(visual.animator.current_animation == &"idle_empty", "Hierophant fallback failed")
	if failures == 0:
		print("PASS authored animation. Four loops, real locomotion, equipment idles, Ranger grip and inventory preview.")
	quit(int(failures > 0))
