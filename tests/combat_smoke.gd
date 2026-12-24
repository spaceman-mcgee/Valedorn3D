extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://scenes/core/game.tscn")
	await scene_changed
	var game := current_scene
	var player := game.get_node("Player") as ValPlayer3D
	var combat := player.get_node("Combat") as ValPlayerCombat3D
	var training := game.get_node("Training") as ValTraining3D
	player.set_physics_process(false)
	player.global_position = Vector3(0, 0, 8)
	player.facing = Vector3.FORWARD
	var target := preload("res://scenes/combat/target.tscn").instantiate() as ValTarget3D
	target.position = Vector3(0, 0, 6.3)
	game.add_child(target)
	for frame in 5:
		await physics_frame
	var starting_energy := combat.energy.current
	Input.action_press("attack")
	await physics_frame
	await physics_frame
	Input.action_release("attack")
	for frame in 23:
		await physics_frame
	if not is_equal_approx(target.health, 78) or not is_equal_approx(combat.energy.current, starting_energy - 4):
		fail("Left click should resolve one sword hit and spend four Energy")
		return
	combat.refill()
	combat.class_id = &"ranger"
	var before_arrow := target.health
	if not combat.primary():
		fail("Ranger arrow did not commit")
		return
	for frame in 18:
		await physics_frame
	if target.health != before_arrow - 16.0:
		fail("Raycast arrow missed or resolved more than once")
		return
	combat.refill()
	if not combat.ability() or get_nodes_in_group("player_projectile").size() != 3:
		fail("Multishot did not emit three projectiles")
		return
	var bolts := get_nodes_in_group("player_projectile")
	if not is_equal_approx(bolts[0].direction.angle_to(bolts[2].direction), deg_to_rad(50.0)):
		fail("Multishot angles differ from the design")
		return
	combat.discard_projectiles()
	combat.refill()
	combat.class_id = &"magister"
	var before_beam := target.health
	combat.start_charge()
	combat.charge = 0.65
	combat.release_charge()
	for frame in 15:
		await physics_frame
	if target.health >= before_beam or combat.energy.current >= 90.0:
		fail("Beam failed to hit or drain sustained Energy")
		return
	combat.refill()
	combat.class_id = &"hierophant"
	combat.health = 33.0
	combat.start_charge()
	if combat.health != 33.0 or player.movement_multiplier >= 0.3:
		fail("Radiance charge did not restrict movement")
		return
	combat.release_charge()
	if combat.health <= 33.0:
		fail("Radiance failed to heal")
		return
	combat.refill()
	combat.class_id = &"warrior"
	combat.specialization = &"bastion"
	combat.energy.current = 60.0
	combat.start_charge()
	var shield_energy := combat.energy.current
	if combat.incoming(target, 20.0) != 0.0 or combat.energy.current <= shield_energy:
		fail("Parry failed to prevent damage and restore Energy")
		return
	if not is_equal_approx(combat.incoming(target, 20.0), 6.0):
		fail("An expired parry window should fall back to frontal mitigation")
		return
	combat.specialization = &""
	combat.refill()
	combat.health = 61.0
	combat.energy.current = 44.0
	player.global_position = Vector3(-6, 0.15, 28.0)
	await physics_frame
	await physics_frame
	if not training.active or game.save_game("user://training_must_not_save.cfg") != ERR_UNAVAILABLE:
		fail("Entering the training pads must isolate the active character")
		return
	player.global_position = Vector3(-2, 0.15, 28.0)
	await physics_frame
	await physics_frame
	if combat.class_id != &"ranger":
		fail("Physical class pad did not activate Ranger")
		return
	var bow := combat.training_bow
	if not is_instance_valid(bow) or not bow.valid:
		fail("The Ranger pad did not equip the imported Training Bow")
		return
	var character := player.get_node("Visual") as ValCharacterModel3D
	if character.body_instance == character or character.left_grip.get_parent() is not BoneAttachment3D \
			or bow.get_parent() != character.left_grip or character.fallback_weapon.visible:
		fail("The Ranger must use the imported model, a rig-mounted left-hand bow and no placeholder bar")
		return
	if not combat.primary() or not is_instance_valid(bow.arrow) or get_nodes_in_group("player_projectile").size() != 0:
		fail("Ranger primary did not nock one arrow")
		return
	bow.update_draw(0.5)
	combat.release_primary_bow()
	var training_shots := get_nodes_in_group("player_projectile")
	if training_shots.size() != 1 or not training_shots[0] is ValSweptArrow3D or not is_equal_approx(training_shots[0].damage, 8.0):
		fail("The Ranger pad did not fire the drawn Wooden Arrow")
		return
	combat.refill()
	combat.discard_projectiles()
	await process_frame
	if not combat.start_charge() or not is_instance_valid(bow.arrow):
		fail("The charged shot did not use the modular bow")
		return
	combat.charge = ValPlayerCombat3D.CHARGE_LIMIT
	combat.release_charge()
	var charged := get_nodes_in_group("player_projectile")
	if charged.size() != 1 or not charged[0] is ValSweptArrow3D or not is_equal_approx(charged[0].damage, 46.0):
		fail("The modular charged shot lost its combat tuning")
		return
	combat.refill()
	combat.discard_projectiles()
	await process_frame
	if not combat.ability() or get_nodes_in_group("player_projectile").size() != 3:
		fail("The modular bow multishot did not fire three arrows")
		return
	for shot in get_nodes_in_group("player_projectile"):
		if not shot is ValSweptArrow3D:
			fail("Multishot spawned a legacy bolt")
			return
	player.global_position = Vector3(0, 0.15, 22.0)
	await physics_frame
	await physics_frame
	if training.active or combat.class_id != &"warrior" or combat.health != 61.0 or combat.energy.current < 44.0 or combat.energy.current > 45.0:
		fail("Leaving training failed to restore character state")
		return
	await process_frame
	if is_instance_valid(combat.training_bow) or not get_nodes_in_group("player_projectile").is_empty():
		fail("Leaving the training field left the bow or arrows behind")
		return
	var path := "user://smoke_adventure.cfg"
	game.discoveries = {"greenmere_wayshrine": "Greenmere Wayshrine"}
	var saved_position := player.global_position
	if game.save_game(path) != OK:
		fail("Save failed")
		return
	game.discoveries.clear()
	player.global_position = Vector3.ZERO
	if not game.load_game(path) or game.discoveries.size() != 1 or not player.global_position.is_equal_approx(saved_position):
		fail("Save round trip did not restore discoveries and position")
		return
	await process_frame
	await process_frame
	if not is_equal_approx(game.ui.health_bar.fraction, combat.health / combat.max_health):
		fail("HUD meter did not reflect the current resource")
		return
	print("PASS combat smoke. Sword, bow, multishot, beam, Radiance, parry, training isolation, save and HUD")
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
