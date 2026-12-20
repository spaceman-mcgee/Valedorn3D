extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://scenes/core/game.tscn")
	await scene_changed
	var game := current_scene
	var player := game.get_node("Player") as ValPlayer3D
	var combat := player.get_node("Combat") as ValPlayerCombat3D
	var equipment := combat.equipment
	var visual := player.get_node("Visual") as ValCharacterModel3D
	var weapon := visual.weapon_visual
	if equipment.equipped_id() != &"starter_sword" or weapon == null or not weapon.visible:
		fail("Warrior should start with the authored sword visible")
		return
	var grip := weapon.get_node("GripPoint") as Node3D
	var tip := weapon.get_node("BladeTip") as Node3D
	player.position = Vector3(0, 0.1, 6)
	visual.rotation.y = PI / 2.0
	visual.set_weapon_swing(0.5)
	if not grip.global_position.is_equal_approx(visual.weapon_mount.global_position) or \
			not is_equal_approx(grip.global_position.distance_to(tip.global_position), 1.032):
		fail("Grip and blade should follow hand movement and rotations")
		return
	if weapon.find_children("*", "CollisionObject3D", true, false).size() > 0:
		fail("Held sword must never participate in physics")
		return
	var model := weapon.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	if model.mesh.get_surface_count() != 4 or equipment.active_weapon.icon.get_size() != Vector2(128, 128):
		fail("Expected authored material surfaces and a 128 px icon")
		return
	combat.class_id = &"ranger"
	if equipment.equip(&"starter_sword") or visual.weapon_visual != null:
		fail("Rangers should not equip the Warrior starter weapon")
		return
	combat.class_id = &"warrior"
	player.set_physics_process(false)
	equipment.equip(&"")
	var path := "user://equipment_smoke.cfg"
	if game.save_game(path) != OK:
		fail("Could not save the empty loadout")
		return
	var old_save := ValSave3D.read(path)
	old_save.erase("equipped_weapon")
	game.training._enter_training()
	equipment.equip(&"starter_sword")
	game.training._leave_training()
	if equipment.equipped_id() != &"" or visual.weapon_visual != null:
		fail("Temporary training equipment leaked into the outdoor loadout")
		return
	equipment.equip(&"starter_sword")
	if not game.load_game(path) or equipment.equipped_id() != &"":
		fail("An explicitly empty slot did not round-trip")
		return
	if ValSave3D.write(old_save, path) != OK or not game.load_game(path):
		fail("A pre-equipment save should still load")
		return
	if equipment.equipped_id() != &"starter_sword" or visual.weapon_mount.get_child_count() != 2:
		fail("A legacy Warrior save should equip exactly one sword")
		return
	print("PASS starter sword. Imported surfaces, grip, rotation, class rules, training isolation and save compatibility.")
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
