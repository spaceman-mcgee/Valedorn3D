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
	var body := visual.body_instance
	var skeleton := body.get_node("ModelBasis/Imported/Armature/Skeleton3D") as Skeleton3D
	check(body.find_children("*", "Skeleton3D", true, false).size() == 1, "Body has duplicate skeletons")
	check(body.find_children("*", "AnimationPlayer", true, false).size() == 1, "Body has duplicate animation players")
	for side: String in ["L", "R"]:
		var grip := visual.grip_socket(StringName("Grip." + side))
		var imported := body.get_node("ModelBasis/Imported/Grip_" + side) as Node3D
		var attachment := grip.get_parent() as BoneAttachment3D
		var rest_pose := skeleton.global_transform * skeleton.get_bone_global_rest(attachment.bone_idx) * grip.transform
		check(rest_pose.origin.is_equal_approx(imported.global_position), "Authored grip position was lost: " + side)
		check(rest_pose.basis.orthonormalized().is_equal_approx(imported.global_basis.orthonormalized()), "Authored grip axes were lost: " + side)
		check(rest_pose.basis.get_scale().is_equal_approx(Vector3.ONE), "Equipment inherited body scale: " + side)
	for clip in [&"idle_empty", &"idle_warrior", &"idle_ranger", &"walking_empty"]:
		check(visual.animator.has_animation(clip) and visual.animator.get_animation(clip).loop_mode == Animation.LOOP_LINEAR, "Invalid loop " + String(clip))
	await physics_frame
	await physics_frame
	check(visual.animator.current_animation == &"idle_warrior", "Sword idle not selected")
	check(visual.weapon_mount.get_parent() == visual.right_grip, "Sword missed Grip.R")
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
	var bow := game.combat.training_bow as ValModularBow3D
	check(bow.grip_point.global_position.is_equal_approx(visual.left_grip.global_position), "Bow handle missed authored Grip.L")
	Input.action_press("move_right")
	await create_timer(0.28).timeout
	check(visual.animator.current_animation == &"walking_empty", "Ranger did not use the shared walk")
	check(bow.grip_point.global_position.is_equal_approx(visual.left_grip.global_position), "Bow lost Grip.L during walking")
	Input.action_release("move_right")
	await create_timer(0.4).timeout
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
