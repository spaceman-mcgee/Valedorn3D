extends Node3D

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
var progression := ValAdventureProgress3D.new()
var status_message := ""
var message_left := 0.0
var starting_position := Vector3.ZERO

func _enter_tree() -> void:
	for binding in [["move_left", KEY_A], ["move_right", KEY_D], ["move_forward", KEY_W],
			["move_back", KEY_S], ["dodge", KEY_SPACE], ["ability", KEY_1], ["interact", KEY_E],
			["journal", KEY_J], ["chronicle_demo", KEY_F7], ["inventory", KEY_I], ["save", KEY_F6], ["restore", KEY_F9], ["refill", KEY_R]]:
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
	if event.is_action_pressed("interact") and not training.active:
		var marker := _nearby_landmark()
		if marker != null:
			_visit_landmark(marker)
	elif event.is_action_pressed("save"):
		_notify("Adventure saved." if save_game() == OK else "Saving is unavailable here.")
	elif event.is_action_pressed("restore"):
		_notify("Adventure restored." if load_game() else "No compatible adventure to restore.")
	elif event.is_action_pressed("refill") and training.active:
		combat.refill()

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
	if training.active or (OS.is_debug_build() and ValTraining3D.FIELD.has_point(Vector2(player.position.x, player.position.z))):
		return ERR_UNAVAILABLE
	return ValSave3D.write({"class_id": combat.class_id, "health": combat.health, "energy": combat.energy.current,
		"clock": clock.elapsed_days, "discoveries": discoveries, "world_seed": world.seed_value,
		"knowledge": knowledge.snapshot(), "knowledge_preferences": ui.knowledge_preferences.duplicate(true), "quests": quests.snapshot(), "journal_preferences": journal_preferences.duplicate(true),
		"equipped_weapon": combat.equipment.equipped_id(),
		"level": progression.level, "experience": progression.experience,
		"generator_version": ValGeography3D.VERSION, "position": player.global_position}, path)

func load_game(path := ValSave3D.FILE) -> bool:
	if training.active:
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
