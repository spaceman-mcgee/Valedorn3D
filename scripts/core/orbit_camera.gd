class_name ValFixedCamera
extends Camera3D

@export_range(15, 85) var pitch_degrees := 55.0
@export_range(-180, 180) var heading_degrees := 45.0
@export var distance := 20.0
@export var follow_speed := 9.0
@export var look_height := 0.9
@export var target: Node3D
@export var resolve_obstructions := true
var focus := Vector3.ZERO

func _ready() -> void:
	if target != null:
		snap()

func snap() -> void:
	focus = target.global_position + Vector3.UP * look_height
	_update_pose()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	focus = focus.lerp(target.global_position + Vector3.UP * look_height, 1.0 - exp(-follow_speed * delta))
	_update_pose()

func _update_pose() -> void:
	var basis_offset := Vector3(0, sin(deg_to_rad(pitch_degrees)), cos(deg_to_rad(pitch_degrees)))
	var offset := basis_offset.rotated(Vector3.UP, deg_to_rad(heading_degrees))
	var desired := focus + offset * distance
	if resolve_obstructions:
		var query := PhysicsRayQueryParameters3D.create(focus, desired, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var point: Vector3 = hit.position
			desired = focus + offset * maxf(0.5, focus.distance_to(point) - 0.25)
	global_position = desired
	look_at(focus, Vector3.UP)

func ground_direction(input: Vector2) -> Vector3:
	var right := global_basis.x
	right.y = 0.0
	var back := global_basis.z
	back.y = 0.0
	return right.normalized() * input.x + back.normalized() * input.y

func aim_point(screen: Vector2, fallback_height: float) -> Vector3:
	var origin := project_ray_origin(screen)
	var ray := project_ray_normal(screen)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + ray * 100.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		return hit.position
	var point: Variant = Plane(Vector3.UP, fallback_height).intersects_ray(origin, ray)
	return point if point is Vector3 else target.global_position
