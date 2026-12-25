class_name ValPlayer3D
extends CharacterBody3D

@export var speed := 4.6
@export var acceleration := 30.0
@export var gravity := 22.0
@export var dodge_speed := 9.0
@export var dodge_duration := 0.30
@export var dodge_recovery := 0.48
var view: ValFixedCamera
var facing := Vector3.FORWARD
var dodge_left := 0.0
var recovery_left := 0.0
var dodge_vector := Vector3.ZERO
var impulse := Vector3.ZERO
var movement_multiplier := 1.0

func _physics_process(delta: float) -> void:
	if view == null:
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := view.ground_direction(input)
	recovery_left = maxf(0.0, recovery_left - delta)
	dodge_left = maxf(0.0, dodge_left - delta)
	if Input.is_action_just_pressed("dodge") and recovery_left <= 0.0 and is_on_floor():
		dodge_vector = direction.normalized() if direction.length_squared() > 0.01 else facing
		dodge_left = dodge_duration
		recovery_left = dodge_duration + dodge_recovery
	var aim := view.aim_point(get_viewport().get_mouse_position(), global_position.y) - global_position
	aim.y = 0.0
	if aim.length_squared() > 0.04:
		facing = aim.normalized()
	var walk := direction * speed * movement_multiplier
	var plan := (dodge_vector * dodge_speed if dodge_left > 0.0 else walk) + impulse
	velocity.x = move_toward(velocity.x, plan.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, plan.z, acceleration * delta)
	velocity.y = -0.5 if is_on_floor() else velocity.y - gravity * delta
	impulse = impulse.move_toward(Vector3.ZERO, 16.0 * delta)
	move_and_slide()
	$Visual.rotation.y = atan2(-facing.x, -facing.z)

	var combat := $Combat as ValPlayerCombat3D
	var mode := &""
	if dodge_left > 0.0:
		mode = &"dodge"
	elif combat.guarding:
		mode = &"shield_hold"
	elif combat.charging or combat.drawing_primary:
		mode = &"charge"
	elif combat.beam_left > 0.0:
		mode = &"channel"
	elif combat.active_attack > 0.0:
		mode = &"attack"
	var actual := get_real_velocity()
	$Visual.show_motion(Vector2(actual.x, actual.z).length(), mode, is_instance_valid(combat.training_bow))
