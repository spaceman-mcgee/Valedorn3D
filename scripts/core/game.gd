extends Node3D

@export var persistence_enabled := true

@onready var player: ValPlayer3D = $Player
@onready var camera: ValFixedCamera = $Camera
@onready var world: ValWorld3D = $World
@onready var combat: ValPlayerCombat3D = $Player/Combat
@onready var training: ValTraining3D = $Training
@onready var ui: ValHud3D = $HUD
@onready var clock: ValClock3D = $Clock
@export var chronicle_catalog: ValChronicleCatalog = preload("res://resources/chronicle/catalog.tres")
const QUEST_CATALOG := preload("res://resources/quests/chronicle.tres")
var quests := ValQuestState.new(QUEST_CATALOG)
var knowledge: ValChronicleRecorder
var journal_preferences := {}
var discoveries := {}
var loot := ValLootLedger3D.new()
var treasure_station: ValTreasureStation3D
var chest_prompt: ValTreasureChest3D
var progression := ValAdventureProgress3D.new()
var status_message := ""
var message_left := 0.0
var starting_position := Vector3.ZERO
var animation_debug: Label
var grip_debug: MeshInstance3D
var grip_lines: ImmediateMesh
var last_arrow_spawn := Transform3D.IDENTITY
var has_arrow_spawn := false

func _enter_tree() -> void:
	for binding in [["move_left", KEY_A], ["move_right", KEY_D], ["move_forward", KEY_W],
			["move_back", KEY_S], ["dodge", KEY_SPACE], ["ability", KEY_1], ["interact", KEY_E],
			["journal", KEY_J], ["chronicle_demo", KEY_F7], ["inventory", KEY_I], ["save", KEY_F6], ["restore", KEY_F9], ["refill", KEY_R], ["reset_treasure", KEY_Y]]:
		var event := InputEventKey.new()
		event.physical_keycode = binding[1]
		_register(binding[0], event)
	for binding in [["attack", MOUSE_BUTTON_LEFT], ["attack_alt", MOUSE_BUTTON_RIGHT]]:
		var event := InputEventMouseButton.new()
		event.button_index = binding[1]
		_register(binding[0], event)

func _register(action: String, event: InputEvent) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
		InputMap.action_add_event(action, event)

func _ready() -> void:
	starting_position = player.global_position
	player.view = camera
	camera.target = player
	world.target = player
	world.update_at(player.global_position)
	camera.snap()
	loot.received.connect(ui.show_loot_receipt)
	ui.loot = loot
	ui.adventure_loot = loot
	training.bind(player)
	knowledge = ValChronicleRecorder.new("%d:%d" % [ValGeography3D.VERSION, world.seed_value], func(): return clock.elapsed_days)
	if chronicle_catalog != null:
		for entry in chronicle_catalog.entries:
			if entry != null and not knowledge.register(entry):
				push_warning("Duplicate or invalid Chronicle entry: " + entry.id)
	ui.knowledge = knowledge
	quests.accomplished.connect(_record_quest_accomplishment)
	quests.context = {"class_id": String(combat.class_id), "specialization_id": String(combat.specialization)}
	ui.bind_actor(combat, discoveries, quests, journal_preferences)

func _exit_tree() -> void:
	get_tree().paused = false

func _process(delta: float) -> void:
	if is_instance_valid(animation_debug) and animation_debug.visible:
		var visual := player.get_node("Visual") as ValCharacterModel3D
		var motion := player.get_real_velocity()
		var mounted := is_instance_valid(combat.training_bow)
		var weapon := "Training Bow" if mounted else String(combat.equipment.equipped_id())
		var clip := String(visual.animator.current_animation) if visual.animator != null else ""
		var playback := visual.animator.get_playing_speed() if visual.animator != null else 0.0
		var socket := "Left grip" if mounted else ("Right grip" if not weapon.is_empty() else "—")
		animation_debug.text = "%s  ·  %s\n%.2f m/s  ·  %.2f×  ·  %s\n%s  ·  %s" % [
			clip, visual.requested_state, Vector2(motion.x, motion.z).length(), playback,
			"blending" if visual.blend_left > 0.0 else "steady", weapon if not weapon.is_empty() else "Empty hands", socket]
		_draw_grip_debug(visual)
	_update_treasure_station()
	chest_prompt = _nearby_chest()
	if combat.health <= 0.0:
		var point := Vector3(0, 0.15, 26.0) if training.active else starting_position
		_place_player(point)
		combat.refill()
		_notify("You were returned to safety.")
	message_left = maxf(0.0, message_left - delta)
	ui.display_resources(combat.health, combat.max_health, combat.energy.current, combat.energy.maximum)
	ui.xp_bar.set_resource(progression.experience, progression.required())
	ui.level_label.text = "Level %d   ·   %d / %d XP" % [progression.level, progression.experience, progression.required()]
	var hour := int(clock.minutes / 60)
	ui.status.text = "%s  ·  Day %d  %02d:%02d%s" % [
		String(combat.specialization if not combat.specialization.is_empty() else combat.class_id).replace("_", " ").capitalize(),
		clock.day, hour, clock.minutes % 60, "  ·  Training" if training.active else ""]
	if message_left > 0.0:
		ui.hint.text = status_message
	elif chest_prompt != null:
		ui.hint.text = "E  Open chest"
	elif training.active and player.global_position.x > 8.0:
		ui.hint.text = "Treasure testing  ·  Walk near loot to collect  ·  I Inventory  ·  Y Reset"
	elif training.active and is_instance_valid(combat.training_bow):
		ui.hint.text = "Training Bow  ·  Hold LMB to draw, release to fire  ·  RMB charged shot  ·  1 multishot"
	elif training.active:
		ui.hint.text = "Walk onto a class or specialization pad  ·  LMB attack  ·  RMB charge  ·  1 ability  ·  R refill"
	elif _nearby_landmark() != null:
		var marker := _nearby_landmark()
		ui.hint.text = "E  %s %s" % ["Revisit" if discoveries.has(String(marker.stable_id)) else "Discover", marker.title]
	else:
		ui.hint.text = "WASD Move  ·  Space Dodge  ·  I Inventory  ·  J Journal  ·  F6 Save  ·  F9 Load"

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if OS.is_debug_build() and event is InputEventKey and event.pressed and event.physical_keycode == KEY_F8:
		if not is_instance_valid(animation_debug):
			var panel := PanelContainer.new()
			panel.theme = ValUIStyle.THEME
			panel.position = Vector2(36, 222)
			panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ui.add_child(panel)
			animation_debug = ValUIStyle.label("", &"Muted")
			panel.add_child(animation_debug)
			grip_lines = ImmediateMesh.new()
			var axes_material := StandardMaterial3D.new()
			axes_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			axes_material.vertex_color_use_as_albedo = true
			axes_material.no_depth_test = true
			grip_debug = MeshInstance3D.new()
			grip_debug.mesh = grip_lines
			grip_debug.material_override = axes_material
			add_child(grip_debug)
		else:
			animation_debug.visible = not animation_debug.visible
			animation_debug.get_parent().visible = animation_debug.visible
			grip_debug.visible = animation_debug.visible
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact"):
		var chest := _nearby_chest()
		if chest != null and chest.interact(player):
			return
		var marker := _nearby_landmark() if not training.active else null
		if marker != null:
			_visit_landmark(marker)
	elif event.is_action_pressed("save"):
		_notify("Adventure saved." if save_game() == OK else "Saving is unavailable here.")
	elif event.is_action_pressed("restore"):
		_notify("Adventure restored." if load_game() else "No compatible adventure to restore.")
	elif event.is_action_pressed("reset_treasure") and is_instance_valid(treasure_station):
		treasure_station.reset()
	elif event.is_action_pressed("refill") and training.active:
		combat.refill()

func record_arrow_spawn(pose: Transform3D) -> void:
	if is_instance_valid(grip_debug) and grip_debug.visible:
		last_arrow_spawn = pose
		has_arrow_spawn = true

func _draw_grip_debug(visual: ValCharacterModel3D) -> void:
	grip_lines.clear_surfaces()
	grip_lines.surface_begin(Mesh.PRIMITIVE_LINES)
	_debug_axes(visual.left_grip.global_transform, 0.21)
	_debug_axes(visual.right_grip.global_transform, 0.21)
	if is_instance_valid(visual.weapon_visual):
		_debug_axes(visual.weapon_visual.global_transform, 0.13)
	var bow := combat.training_bow
	if is_instance_valid(bow) and bow.valid:
		_debug_axes(bow.grip_point.global_transform, 0.16)
		_debug_axes(bow.nock.global_transform, 0.10)
		if is_instance_valid(bow.arrow):
			_debug_axes(bow.arrow.tip.global_transform, 0.09)
	for shot in get_tree().get_nodes_in_group("player_projectile"):
		if shot is ValSweptArrow3D and is_instance_valid(shot.tip):
			_debug_axes(shot.tip.global_transform, 0.09)
	if has_arrow_spawn:
		_debug_axes(last_arrow_spawn, 0.13)
	grip_lines.surface_end()

func _debug_axes(pose: Transform3D, length: float) -> void:
	var origin := grip_debug.to_local(pose.origin)
	var colors := [Color.RED, Color.GREEN, Color.DODGER_BLUE]
	for axis in 3:
		grip_lines.surface_set_color(colors[axis])
		grip_lines.surface_add_vertex(origin)
		grip_lines.surface_add_vertex(grip_debug.to_local(pose.origin + pose.basis[axis].normalized() * length))

func _nearby_landmark() -> ValStructure3D:
	for marker: ValStructure3D in world.landmarks.values():
		if marker.chronicle_eligible and player.global_position.distance_to(marker.global_position) < 3.0:
			if ValTargeting3D.visible(player.global_position, marker.global_position, get_world_3d().direct_space_state):
				return marker
	return null

func _notify(message: String) -> void:
	status_message = message
	message_left = 3.0

func _place_player(point: Vector3) -> void:
	world.update_at(point)
	player.global_position = point
	player.velocity = Vector3.ZERO
	camera.snap()

func save_game(path := ValSave3D.FILE) -> Error:
	if not persistence_enabled or training.active or (OS.is_debug_build() and ValTraining3D.FIELD.has_point(Vector2(player.position.x, player.position.z))):
		return ERR_UNAVAILABLE
	return ValSave3D.write({"class_id": combat.class_id, "health": combat.health, "energy": combat.energy.current,
		"clock": clock.elapsed_days, "discoveries": discoveries, "world_seed": world.seed_value,
		"knowledge": knowledge.snapshot(), "knowledge_preferences": ui.knowledge_preferences.duplicate(true), "quests": quests.snapshot(), "journal_preferences": journal_preferences.duplicate(true),
		"equipped_weapon": combat.equipment.equipped_id(), "loot": loot.snapshot(),
		"level": progression.level, "experience": progression.experience,
		"generator_version": ValGeography3D.VERSION, "position": player.global_position}, path)

func load_game(path := ValSave3D.FILE) -> bool:
	if not persistence_enabled or training.active:
		return false
	var saved := ValSave3D.read(path)
	if saved.get("world_seed") != world.seed_value or saved.get("generator_version") != ValGeography3D.VERSION:
		return false
	var point: Variant = saved.get("position")
	if not point is Vector3 or not point.is_finite() or maxf(absf(point.x), absf(point.z)) >= 95.0 \
			or (OS.is_debug_build() and ValTraining3D.FIELD.has_point(Vector2(point.x, point.z))):
		return false
	var records: Variant = saved.get("discoveries")
	if not records is Dictionary or not records.values().all(func(title): return title is String):
		return false
	discoveries = records
	knowledge.records.clear()
	knowledge.notes.clear()
	knowledge.next_note = 1
	knowledge.restore(saved.get("knowledge", {}))
	ui.knowledge_preferences = saved.knowledge_preferences if saved.get("knowledge_preferences") is Dictionary else {}
	for id in discoveries:
		knowledge.record("discover", "Discoveries:" + str(id), "", {"title": discoveries[id], "category": "Landmarks"}, -1.0)
	var saved_quests: Variant = saved.get("quests", {})
	quests.restore(saved_quests if saved_quests is Dictionary else {})
	journal_preferences = ValJournalPreferences.sanitize(saved.get("journal_preferences", {}), quests, discoveries)
	ui.bind_actor(combat, discoveries, quests, journal_preferences)
	progression.load_values(saved)
	clock.elapsed_days = maxf(0.0, saved.get("clock", 0.25))
	var class_id: StringName = saved.get("class_id", &"warrior")
	combat.class_id = class_id if class_id in ValPlayerCombat3D.CLASSES else &"warrior"
	quests.context = {"class_id": String(combat.class_id), "specialization_id": String(combat.specialization)}
	var starter := combat.profile.starting_weapon
	var default_weapon := starter.id if starter != null else &""
	var saved_weapon: Variant = saved.get("equipped_weapon", default_weapon)
	if not (saved_weapon is StringName or saved_weapon is String) or not combat.equipment.equip(StringName(saved_weapon)):
		combat.equipment.equip(default_weapon)
	combat.refill()
	combat.health = clampf(saved.get("health", combat.max_health), 1.0, combat.max_health)
	combat.energy.current = saved.get("energy", combat.energy.maximum)
	combat.discard_projectiles()
	_place_player(point)
	loot.restore(saved.get("loot", {}))
	for chest in get_tree().get_nodes_in_group("treasure_chest"):
		if chest.ledger == loot:
			chest.refresh()
	return true

func _visit_landmark(marker: ValStructure3D) -> void:
	var id := String(marker.stable_id)
	var ref := "Discoveries:" + id
	if discoveries.has(id):
		knowledge.record("visit", ref)
		_notify("Revisited " + marker.title)
		return
	discoveries[id] = marker.title
	knowledge.record("discover", ref, "", {"title": marker.title, "category": marker.chronicle_category,
		"region": marker.chronicle_region, "text": marker.chronicle_description})
	quests.record_event("discover:" + id)
	progression.gain(ValAdventureProgress3D.DISCOVERY_XP)
	_notify("Discovered %s  ·  +%d XP" % [marker.title, ValAdventureProgress3D.DISCOVERY_XP])

func _record_quest_accomplishment(kind: String, id: String, title: String, text: String) -> void:
	var link := "Quests:" + ("l:" if kind == "story" else "q:") + id
	var category := "Decisions" if kind == "decision" else "Stories"
	knowledge.record("milestone", "Legacy:" + kind + ":" + id, "",
		{"title": title, "text": text, "category": category, "event_type": category, "links": [link]})

func _update_treasure_station() -> void:
	if training.active and not is_instance_valid(treasure_station):
		treasure_station = ValTreasureStation3D.new()
		training.add_child(treasure_station)
		treasure_station.build(player, world)
		treasure_station.ledger.received.connect(ui.show_loot_receipt)
		ui.loot = treasure_station.ledger
	elif not training.active and is_instance_valid(treasure_station):
		training.remove_child(treasure_station)
		treasure_station.queue_free()
		treasure_station = null
		ui.loot = loot

func _nearby_chest() -> ValTreasureChest3D:
	var closest: ValTreasureChest3D
	var best := INF
	for chest: ValTreasureChest3D in get_tree().get_nodes_in_group("treasure_chest"):
		var distance := player.global_position.distance_squared_to(chest.global_position)
		if distance > 144:
			continue
		if chest.ledger == null:
			chest.bind(loot, player, world.seed_value)
		if distance >= best or not chest.can_open(player):
			continue
		var eye := player.global_position + Vector3.UP * 0.8
		var target := chest.global_position + Vector3.UP * 0.78
		var ray := PhysicsRayQueryParameters3D.create(eye, target, 1, [chest.get_rid()])
		if player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			closest = chest
			best = distance
	return closest
