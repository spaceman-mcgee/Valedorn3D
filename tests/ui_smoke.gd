extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://scenes/core/game.tscn")
	await scene_changed
	var game := current_scene
	var hud: ValHud3D = game.ui
	var combat: ValPlayerCombat3D = game.combat
	var energy := combat.energy.current
	var before: Transform3D = game.player.transform
	hud.open_menu(0)
	await process_frame
	var menu := hud.menu
	if not paused or not menu.visible or menu.preview.model.weapon_visual == null:
		fail("Inventory did not pause or show the equipped sword")
		return
	if menu.preview.stage.world_3d == game.player.get_world_3d():
		fail("Preview is sharing the player's physics world")
		return
	var mounted := menu.preview.model.weapon_visual
	menu.preview.yaw = 1.8
	menu.preview.zoom = 1.4
	Input.action_press("attack")
	Input.action_press("dodge")
	await physics_frame
	await physics_frame
	Input.action_release("attack")
	Input.action_release("dodge")
	if before != game.player.transform or not is_equal_approx(energy, combat.energy.current):
		fail("Gameplay moved or spent Energy while the menu was active")
		return
	menu.item_action.pressed.emit()
	if combat.equipment.active_weapon != null or menu.preview.model.weapon_visual != null:
		fail("Unequip did not update both presentations")
		return
	menu.item_action.pressed.emit()
	if menu.preview.model.weapon_visual == mounted or menu.preview.model.weapon_visual == null or menu.preview.zoom != 1.4 or menu.preview.yaw != 1.8:
		fail("Equipping did not update the model while preserving the view")
		return
	for resolution in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160), Vector2i(2560, 1080)]:
		root.size = resolution
		await process_frame
		if menu.character.size.x < menu.character.get_minimum_size().x or menu.preview.size.y < 400:
			fail("Character or preview does not fit the reference canvas")
			return
	game.discoveries["greenmere_wayshrine"] = "Greenmere Wayshrine"
	hud.open_menu(1)
	if menu.entry_title.text != "Greenmere Wayshrine" or menu.preview.stage.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		fail("Journal selection incorrect or hidden preview was rendering")
		return
	for index in 5:
		hud.close_menu()
		hud.open_menu(0)
		await process_frame
		if hud.menu != menu or menu.preview.pivot.get_child_count() != 1:
			fail("Menu reopening duplicated the visual")
			return
	hud.close_menu()
	if paused or menu.visible or menu.preview.stage.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		fail("Closing the inventory did not restore gameplay")
		return
	game.training._enter_training()
	hud.open_menu(0)
	menu._toggle_fixture()
	if not combat.equipment.visual.layers.worn.has(&"training_cuirass_visual") or not menu.preview.model.layers.worn.has(&"training_cuirass_visual"):
		fail("Training armor did not appear in gameplay and preview")
		return
	hud.close_menu()
	game.training._leave_training()
	if not combat.equipment.visual.layers.worn.is_empty():
		fail("Training armor leaked into the normal loadout")
		return
	print("PASS UI smoke. Paused input, isolated preview, live equip, five layouts, journal and training cleanup.")
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
