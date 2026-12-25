class_name ValTraining3D
extends Node3D

const FIELD := Rect2(-15, 24, 30, 21)
const TARGET := preload("res://scenes/combat/target.tscn")
const MODES := [&"", &"blade_dancer", &"bastion"]
const PAD_COLORS := ["#9e624b", "#718753", "#577d9c", "#916c9d"]
var player: ValPlayer3D
var combat: ValPlayerCombat3D
var snapshot := {}
var last_pad := -1
var specialization_pad := -1
var treasure_lane := false
var targets: Array[ValTarget3D] = []
var active: bool:
	get: return not snapshot.is_empty()

func _ready() -> void:
	if not OS.is_debug_build():
		set_physics_process(false)
		return
	_sign("Training grounds", Vector3(0, 0.95, 24.5))
	_sign("F7  ·  Chronicle demonstration", Vector3(5, 1.1, 26.0))
	_sign("Warrior equipment  ·  T to equip or stow", Vector3(-7, 1.15, 35.0))
	for index in ValPlayerCombat3D.CLASSES.size():
		var point := Vector3(-6.0 + index * 4.0, 0.03, 28)
		ValPropFactory3D.box(self, Vector3(2.6, 0.08, 2.1), point, Color(PAD_COLORS[index]), false)
		_sign(String(ValPlayerCombat3D.CLASSES[index]).capitalize(), point + Vector3.UP * 0.62)
	for index in MODES.size():
		var point := Vector3(-4.0 + index * 4.0, 0.03, 33)
		ValPropFactory3D.box(self, Vector3(2.55, 0.08, 2.1), point, Color("#815f44"), false)
		var label := "Warrior" if index == 0 else String(MODES[index]).replace("_", " ").capitalize()
		_sign(label, point + Vector3.UP * 0.62)
	for point in [Vector3(-4.4, 0.15, 39.0), Vector3(0, 0.15, 40), Vector3(7, 0.15, 38.0)]:
		var target := TARGET.instantiate() as ValTarget3D
		target.position = point
		target.attacks = point.x > 0.0
		add_child(target)
		targets.append(target)

func bind(actor: ValPlayer3D) -> void:
	player = actor
	combat = actor.get_node("Combat") as ValPlayerCombat3D
	for target in targets:
		target.player = actor

func _physics_process(_delta: float) -> void:
	if player == null:
		return
	var point := Vector2(player.global_position.x, player.global_position.z)
	if not FIELD.has_point(point):
		if active:
			_leave_training()
		return
	if not active:
		_enter_training()
		if not active:
			return
	var inspecting_treasure := point.x >= 8.0
	if treasure_lane != inspecting_treasure:
		_set_treasure_lane(inspecting_treasure)
	var pad := _pad_at(point, 28.0, -6.0, 4)
	if pad >= 0 and pad != last_pad:
		combat.discard_projectiles()
		combat.class_id = ValPlayerCombat3D.CLASSES[pad]
		combat.specialization = &""
		_equip_training_default()
		combat.refill()
		combat.set_training_bow(combat.class_id == &"ranger")
	last_pad = pad
	var spec := _pad_at(point, 33.0, -4.0, 3)
	if spec >= 0 and spec != specialization_pad:
		combat.discard_projectiles()
		combat.class_id = &"warrior"
		combat.specialization = MODES[spec]
		_equip_training_default()
		combat.refill()
	specialization_pad = spec

func _pad_at(point: Vector2, z: float, start_x: float, count: int) -> int:
	if absf(point.y - z) > 1.05:
		return -1
	for index in count:
		if absf(point.x - (start_x + index * 4.0)) <= 1.3:
			return index
	return -1

func _enter_training() -> void:
	if not snapshot.is_empty() or not OS.is_debug_build():
		return
	snapshot = {"class_id": combat.class_id, "specialization": combat.specialization,
		"weapon": combat.equipment.equipped_id(), "health": combat.health, "energy": combat.energy.current, "combat": combat.energy.combat_remaining,
		"delay": combat.energy.regen_delay_remaining, "recovery": combat.recovery}
	combat.training = true
	combat.discard_projectiles()
	combat.refill()

func _leave_training() -> void:
	if treasure_lane:
		_set_treasure_lane(false)
	combat.set_training_bow(false)
	combat.equipment.set_training_layer(null)
	combat.refill()
	combat.discard_projectiles()
	combat.class_id = snapshot.class_id
	combat.specialization = snapshot.specialization
	combat.equipment.equip(snapshot.weapon)
	combat.health = snapshot.health
	combat.energy.current = snapshot.energy
	combat.energy.combat_remaining = snapshot.combat
	combat.energy.regen_delay_remaining = snapshot.delay
	combat.recovery = snapshot.recovery
	snapshot.clear()
	combat.training = false
	last_pad = -1
	specialization_pad = -1

func _sign(title: String, point: Vector3) -> void:
	var label := Label3D.new()
	label.position = point
	label.text = title
	label.pixel_size = 0.010
	label.billboard = 1
	add_child(label)

func _equip_training_default() -> void:
	if combat.profile.starting_weapon != null:
		combat.equipment.equip(combat.profile.starting_weapon.id)

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not active or key == null or not key.pressed or key.echo or key.physical_keycode != KEY_T:
		return
	if combat.class_id == &"ranger":
		combat._cancel_actions()
		combat.set_training_bow(not is_instance_valid(combat.training_bow))
		get_viewport().set_input_as_handled()
		return
	var starter := combat.profile.starting_weapon
	if starter != null:
		combat.equipment.equip(&"" if combat.equipment.equipped_id() != &"" else starter.id)
		get_viewport().set_input_as_handled()

func _set_treasure_lane(enabled: bool) -> void:
	treasure_lane = enabled
	for target in targets:
		if target.home.x > 0.0:
			target.attacks = not enabled
			target.windup = 0.0
