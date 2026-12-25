class_name ValPlayerCombat3D
extends Node

signal perfect_dodge
signal parried(attacker: Node3D)
signal changed

const CLASSES := [&"warrior", &"ranger", &"magister", &"hierophant"]
const COOLDOWN := 0.38
const CHARGE_LIMIT := 0.85
const BOW_SCENE := preload("res://scenes/ranged/bow.tscn")
const TRAINING_BOW := preload("res://resources/ranged/training_bow.tres")
const PROFILES := {
	&"warrior": preload("res://resources/classes/warrior.tres"),
	&"ranger": preload("res://resources/classes/ranger.tres"),
	&"magister": preload("res://resources/classes/magister.tres"),
	&"hierophant": preload("res://resources/classes/hierophant.tres")
}
@export var shield := ValShieldRules.new()
@export var warrior_combo_costs := Vector3(4, 4, 6)
@export var max_health := 100.0
var health := 100.0
var class_id := &"warrior":
	set(value):
		class_id = value
		if value != &"ranger":
			set_training_bow(false)
		if equipment != null:
			equipment.use_class(profile)
var profile: ValClassProfile3D:
	get: return PROFILES[class_id]
var specialization := &""
var training := false
var training_bow: ValModularBow3D
var drawing_primary := false
var charging := false
var guarding := false
var charge := 0.0
var guard_age := 0.0
var recovery := 0.0
var combo := 0
var combo_left := 0.0
var beam_left := 0.0
var beam_tick := 0.0
var active_attack := 0.0
var attack_elapsed := 0.0
var attack_duration := 0.28
var attack_direction := Vector3.FORWARD
var attack_power := 0.0
var attack_reach := 0.0
var avatar: ValPlayer3D
var energy: ValEnergy
var equipment: ValPlayerEquipment3D
var spawn := Vector3.ZERO

func _ready() -> void:
	avatar = get_parent() as ValPlayer3D
	energy = avatar.get_node("Energy")
	equipment = avatar.get_node("Equipment")
	equipment.use_class(profile)
	health = max_health
	spawn = avatar.global_position

func _physics_process(delta: float) -> void:
	recovery = maxf(0.0, recovery - delta)
	combo_left = maxf(0.0, combo_left - delta)
	energy.advance(delta, charging or drawing_primary or guarding or beam_left > 0.0)
	if avatar.dodge_left > 0.0:
		_cancel_actions()
		return
	_update_attack(delta)
	if is_instance_valid(training_bow):
		_aim_training_bow()
		if drawing_primary:
			if Input.is_action_pressed("attack"):
				training_bow.update_draw(delta)
			else:
				release_primary_bow()
			return
		if not charging:
			training_bow.update_draw(delta)
	if guarding:
		guard_age += delta
		if not Input.is_action_pressed("attack_alt"):
			_lower_guard(shield.raise_again_delay)
		elif energy.sustain(shield.upkeep_per_second, delta) < delta or energy.current <= 0.001:
			_lower_guard(shield.break_recovery)
		return
	if charging:
		if not Input.is_action_pressed("attack_alt"):
			release_charge()
		else:
			charge = energy.charge_step(charge, CHARGE_LIMIT, profile.charge_cost, delta)
			if is_instance_valid(training_bow):
				training_bow.set_draw_amount(charge / CHARGE_LIMIT)
		return
	if beam_left > 0.0:
		_update_beam(delta)
		return
	if recovery > 0.0 or active_attack > 0.0:
		return
	if Input.is_action_just_pressed("attack_alt"):
		start_charge()
	elif Input.is_action_just_pressed("ability"):
		ability()
	elif Input.is_action_just_pressed("attack"):
		primary()

func _lower_guard(delay: float) -> void:
	guarding = false
	avatar.movement_multiplier = 1.0
	recovery = delay

func _cancel_actions() -> void:
	drawing_primary = false
	if is_instance_valid(training_bow):
		training_bow.cancel_draw()
	charging = false
	guarding = false
	beam_left = 0.0
	active_attack = 0.0
	avatar.movement_multiplier = 1.0
	avatar.get_node("Visual").set_weapon_swing(0.0)

func _commit(cost: float) -> bool:
	return recovery <= 0.0 and active_attack <= 0.0 and beam_left <= 0.0 and not charging \
		and not drawing_primary and not guarding and avatar.dodge_left <= 0.0 and energy.try_spend(cost)

func primary() -> bool:
	if is_instance_valid(training_bow):
		if not _start_bow_draw(profile.primary_cost):
			return false
		drawing_primary = true
		return true
	var next_combo := (combo + 1) % 3 if combo_left > 0.0 else 0
	var cost := warrior_combo_costs[next_combo] if class_id == &"warrior" else profile.primary_cost
	if not _commit(cost):
		return false
	recovery = COOLDOWN
	match class_id:
		&"warrior":
			combo = next_combo
			combo_left = 0.93
			var weapon := equipment.active_weapon
			var base_damage := weapon.base_damage if weapon != null else 12.0
			var reach := weapon.attack_reach if weapon != null else 2.0
			var rate := weapon.attack_speed_multiplier if weapon != null else 1.0
			recovery /= rate
			_swing(base_damage + [0.0, 3.0, 10.0][combo], reach + combo * 0.18, rate)
		&"ranger": _fire(avatar.facing, 16.0, 25.0)
		&"magister": _fire(avatar.facing, 16.0, 18.0)
		&"hierophant":
			var destination := avatar.view.aim_point(get_viewport().get_mouse_position(), avatar.global_position.y)
			if avatar.global_position.distance_to(destination) > 8.0:
				destination = avatar.global_position + avatar.facing * 8.0
			ValTargeting3D.strike(avatar, destination, 1.7, 18.0)
			_effect(destination, 1.7)
	return true

func start_charge() -> bool:
	var bastion := class_id == &"warrior" and specialization == &"bastion"
	var committed := _start_bow_draw(profile.windup_cost) if is_instance_valid(training_bow) \
		else _commit(shield.activation_cost if bastion else profile.windup_cost)
	if not committed:
		return false
	if bastion:
		guarding = true
		guard_age = 0.0
		avatar.movement_multiplier = shield.move_multiplier
	else:
		charging = true
		charge = 0.0
		avatar.movement_multiplier = 0.22 if class_id == &"hierophant" else 0.62
	return true

func release_charge() -> void:
	if not charging:
		return
	charging = false
	avatar.movement_multiplier = 1.0
	var ratio := charge / CHARGE_LIMIT
	recovery = 0.53
	match class_id:
		&"warrior":
			var modifier := 1.45 if specialization == &"blade_dancer" else 1.0
			avatar.impulse = avatar.facing * lerpf(3.0, 8.0, ratio) * modifier
			_swing(21.0 + ratio * 21.0, 2.45)
		&"ranger":
			if is_instance_valid(training_bow):
				training_bow.set_draw_amount(ratio)
				training_bow.release(30.0, 19.0 + ratio * 27.0)
			else:
				_fire(avatar.facing, 19.0 + ratio * 27.0, 30.0)
		&"magister":
			beam_left = 0.55 + 0.75 * ratio
			beam_tick = 0.0
		&"hierophant":
			health = minf(max_health, health + 9.0 + ratio * 20.0)
			_effect(avatar.global_position, 1.2)
			changed.emit()

func ability() -> bool:
	if not _commit(profile.ability_cost):
		return false
	recovery = 0.78
	match class_id:
		&"warrior", &"hierophant":
			var reach := 2.7 if class_id == &"warrior" else 3.35
			ValTargeting3D.strike(avatar, avatar.global_position, reach, 28.0, Vector3.ZERO, -1.0, 4.0)
			_effect(avatar.global_position, reach)
		&"ranger":
			var aim_direction := training_bow.global_position.direction_to(_bow_aim_point()) if is_instance_valid(training_bow) else avatar.facing
			for angle in [-25.0, 0.0, 25.0]:
				if is_instance_valid(training_bow):
					training_bow.cancel_draw()
					training_bow.set_aim_target(training_bow.global_position + aim_direction.rotated(Vector3.UP, deg_to_rad(angle)) * 15.0)
					if training_bow.begin_draw():
						training_bow.release(23.0, 16.0)
				else:
					_fire(avatar.facing.rotated(Vector3.UP, deg_to_rad(angle)), 16.0, 23.0)
			if is_instance_valid(training_bow):
				_aim_training_bow()
		&"magister": _fire(avatar.facing, 31.0, 14.0, 2.4)
	return true

func _swing(damage: float, reach: float, rate := 1.0) -> void:
	attack_direction = avatar.facing
	attack_elapsed = 0.0
	attack_duration = 0.28 / rate
	active_attack = attack_duration
	attack_power = damage
	attack_reach = reach
	avatar.movement_multiplier = 0.6

func _update_attack(delta: float) -> void:
	if active_attack <= 0.0:
		return
	var previous := attack_elapsed
	attack_elapsed += delta
	active_attack = maxf(0.0, active_attack - delta)
	avatar.get_node("Visual").set_weapon_swing(lerpf(-1.15, 1.15, clampf(attack_elapsed / attack_duration, 0.0, 1.0)))
	var hit_time := 0.12 * (attack_duration / 0.28)
	if previous < hit_time and attack_elapsed >= hit_time:
		ValTargeting3D.strike(avatar, avatar.global_position, attack_reach, attack_power,
			attack_direction, 0.28, 3.0)
		_effect(avatar.global_position + attack_direction * 0.75, attack_reach * 0.52)
	if active_attack <= 0.0:
		_cancel_actions()

func _update_beam(delta: float) -> void:
	if energy.sustain(16.0, delta) < delta:
		beam_left = 0.0
		return
	beam_left -= delta
	beam_tick -= delta
	if beam_tick > 0.0:
		return
	beam_tick = 0.17
	var origin := avatar.global_position + Vector3.UP * 0.83
	var query := PhysicsRayQueryParameters3D.create(origin, origin + avatar.facing * 10.0, 5)
	var hit := avatar.get_world_3d().direct_space_state.intersect_ray(query)
	var destination: Vector3 = hit.get("position", query.to)
	if not hit.is_empty() and hit.collider.has_method("receive_hit"):
		hit.collider.receive_hit(8.0, Vector3.ZERO)
	var segment := ValPropFactory3D.box(get_tree().current_scene,
		Vector3(0.10, 0.10, origin.distance_to(destination)), (origin + destination) * 0.5,
		profile.accent, false)
	segment.look_at(destination)
	get_tree().create_timer(0.15, false).timeout.connect(segment.queue_free)

func _fire(direction: Vector3, damage: float, speed_value: float, radius := 0.0) -> void:
	var shot := ValProjectile3D.new()
	shot.direction = direction
	shot.damage = damage
	shot.speed = speed_value
	shot.radius = radius
	shot.add_to_group("player_projectile")
	get_tree().current_scene.add_child(shot)
	shot.global_position = avatar.global_position + Vector3.UP * 0.89 + direction * 0.37

func _effect(at: Vector3, radius: float) -> void:
	ValCombatVisuals3D.pulse(get_tree().current_scene, at, radius, profile.accent)

func incoming(attacker: Node3D, damage: float) -> float:
	if avatar.dodge_left > 0.0:
		if avatar.dodge_left >= avatar.dodge_duration * 0.38:
			perfect_dodge.emit()
		return 0.0
	energy.note_combat()
	if guarding and avatar.facing.dot((attacker.global_position - avatar.global_position).normalized()) >= cos(deg_to_rad(shield.coverage_degrees * 0.5)):
		if guard_age < shield.parry_window:
			guard_age = shield.parry_window
			energy.restore(shield.parry_reward)
			parried.emit(attacker)
			_effect(avatar.global_position, 1.2)
			return 0.0
		damage *= 1.0 - shield.block_reduction
	health = maxf(0.0, health - damage)
	changed.emit()
	return damage

func refill() -> void:
	_cancel_actions()
	recovery = 0.0
	avatar.impulse = Vector3.ZERO
	health = max_health
	energy.current = energy.maximum
	changed.emit()

func discard_projectiles() -> void:
	for projectile in get_tree().get_nodes_in_group("player_projectile"):
		projectile.set_physics_process(false)
		projectile.queue_free()

func set_training_bow(enabled: bool) -> void:
	if enabled == is_instance_valid(training_bow):
		return
	if not enabled:
		training_bow.cancel_draw()
		training_bow.hide()
		training_bow.queue_free()
		training_bow = null
		equipment.training_bow_held = false
		equipment.changed.emit()
		drawing_primary = false
		discard_projectiles()
		return
	var bow := BOW_SCENE.instantiate() as ValModularBow3D
	bow.data = TRAINING_BOW
	bow.projectile_container = get_tree().current_scene
	bow.firing_entity = avatar
	var character := avatar.get_node("Visual") as ValCharacterModel3D
	character.left_grip.add_child(bow)
	bow.arrow_fired.connect(_register_bow_projectile)
	training_bow = bow
	equipment.training_bow_held = true
	equipment.changed.emit()

func _register_bow_projectile(arrow: ValSweptArrow3D) -> void:
	arrow.add_to_group("player_projectile")

func _start_bow_draw(cost: float) -> bool:
	if not training_bow.valid or training_bow.state != ValModularBow3D.State.REST or not _commit(cost):
		return false
	_aim_training_bow()
	return training_bow.begin_draw()

func _aim_training_bow() -> void:
	training_bow.set_aim_target(_bow_aim_point())

func _bow_aim_point() -> Vector3:
	var pointer := get_viewport().get_mouse_position()
	var camera := avatar.view
	var start := camera.project_ray_origin(pointer)
	var ray := camera.project_ray_normal(pointer)
	var query := PhysicsRayQueryParameters3D.create(start, start + ray * 100.0, 5, [avatar.get_rid()])
	query.collide_with_areas = true
	var hit := avatar.get_world_3d().direct_space_state.intersect_ray(query)
	var destination := training_bow.global_position + avatar.facing * 5.0
	if not hit.is_empty():
		destination = hit.position
		var dummy := hit.collider as ValTarget3D
		if dummy != null:
			destination.x = dummy.global_position.x
			destination.z = dummy.global_position.z
		elif (hit.collider as CollisionObject3D).collision_layer & 1 and (hit.normal as Vector3).y > 0.5:
			destination.y += 0.90
	else:
		var point: Variant = Plane(Vector3.UP, training_bow.global_position.y).intersects_ray(start, ray)
		if point is Vector3:
			destination = Vector3(point)
	if destination.distance_squared_to(training_bow.global_position) < 1.0:
		destination = training_bow.global_position + avatar.facing * 5.0
	return destination

func release_primary_bow() -> void:
	if drawing_primary and is_instance_valid(training_bow):
		drawing_primary = false
		recovery = COOLDOWN
		training_bow.release()
