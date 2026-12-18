class_name ValTarget3D
extends CharacterBody3D

@export var attacks := false
@export var max_health := 90.0
var health := 90.0
var home := Vector3.ZERO
var cooldown := 0.5
var windup := 0.0
var hit_stun := 0.0
var impulse := Vector3.ZERO
var restore_in := 0.0
var player: ValPlayer3D

func _ready() -> void:
	add_to_group("damage_target")
	home = global_position
	health = max_health
	player = get_tree().get_first_node_in_group("player") as ValPlayer3D

func _physics_process(delta: float) -> void:
	if health <= 0.0:
		restore_in -= delta
		if restore_in <= 0.0:
			health = max_health
			global_position = home
			show()
			collision_layer = 4
		return
	cooldown = maxf(0.0, cooldown - delta)
	hit_stun = maxf(0.0, hit_stun - delta)
	impulse = impulse.move_toward(Vector3.ZERO, 11.0 * delta)
	var motion := impulse
	if attacks and is_instance_valid(player) and hit_stun <= 0.0:
		motion += _pursue(delta)
	velocity = Vector3(motion.x, -0.30 if is_on_floor() else velocity.y - 20.0 * delta, motion.z)
	move_and_slide()

func _pursue(delta: float) -> Vector3:
	var distance := player.global_position.distance_to(global_position)
	if windup > 0.0:
		windup -= delta
		if windup <= 0.0 and distance < 2.1 and absf(player.global_position.y - global_position.y) < 1.1:
			if ValTargeting3D.visible(global_position, player.global_position, get_world_3d().direct_space_state):
				player.get_node("Combat").incoming(self, 19.0)
		return Vector3.ZERO
	if distance < 1.7 and cooldown <= 0.0:
		windup = 0.48
		cooldown = 1.65
		ValCombatVisuals3D.pulse(get_tree().current_scene, global_position, 1.65, Color("#e78568"), 0.45)
		return Vector3.ZERO
	if distance > 2.0 and distance < 11.0 and home.distance_to(player.global_position) < 11.0:
		return global_position.direction_to(player.global_position) * 2.8
	if home.distance_to(global_position) > 1.4:
		return global_position.direction_to(home) * 2.2
	return Vector3.ZERO

func receive_hit(amount: float, knockback: Vector3) -> bool:
	if health <= 0.0:
		return false
	health = maxf(0.0, health - amount)
	impulse = knockback
	hit_stun = 0.15
	windup = 0.0
	$HealthLabel.text = "%d / %d" % [int(health), int(max_health)]
	if health <= 0.0:
		restore_in = 4.0
		hide()
		collision_layer = 0
		$HealthLabel.text = "%d / %d" % [int(max_health), int(max_health)]
	return true
