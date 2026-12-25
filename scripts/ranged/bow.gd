class_name ValModularBow3D
extends Node3D

enum State { REST, DRAWING, FULL, RELEASING, RECOVERY }
signal arrow_fired(arrow: ValSweptArrow3D)
const ARROW := preload("res://scenes/ranged/arrow.tscn")

@export var data: ValBowData3D
@export var limb_overlay: Material
@export var string_overlay: Material
@export var projectile_container: Node3D
@export var firing_entity: Node
var draw_amount := 0.0
var state := State.REST
var nock: Node3D
var rest: Node3D
var drawn: Node3D
var arrow_rest: Node3D
var arrow: ValSweptArrow3D
var string_mesh: MeshInstance3D
var body_mesh: MeshInstance3D
var string_shape := -1
var limb_shape := -1
var valid := false
var recovery_left := 0.0
var aim_target := Vector3.INF
var hand_mounted := false
var grip_point: Node3D
@onready var visual: Node3D = $Visual

func _ready() -> void:
	if data == null or data.model == null or data.ammunition == null:
		push_error("Bow requires a model and ammunition resource.")
		return
	var model := data.model.instantiate() as Node3D
	if model == null:
		push_error("Bow model must have a Node3D root.")
		return
	if data.embedded_arrow:
		for name_to_remove in ["Arrow_Root", "ArrowTip"]:
			var embedded := model.get_node_or_null(name_to_remove)
			if embedded != null:
				embedded.free()
	visual.add_child(model)
	grip_point = model.find_child("GripPoint", true, false) as Node3D
	nock = model.find_child("NockPoint", true, false) as Node3D
	rest = model.find_child("NockPoint_Rest", true, false) as Node3D
	drawn = model.find_child("NockPoint_Drawn", true, false) as Node3D
	arrow_rest = model.find_child("ArrowRest", true, false) as Node3D
	string_mesh = model.find_child("BowString", true, false) as MeshInstance3D
	body_mesh = model.find_child("BowBody", true, false) as MeshInstance3D
	string_shape = string_mesh.find_blend_shape_by_name(&"Bow_Draw") if string_mesh != null else -1
	limb_shape = body_mesh.find_blend_shape_by_name(&"Limb_Flex") if body_mesh != null else -1
	if grip_point == null or nock == null or rest == null or drawn == null or arrow_rest == null or string_shape < 0:
		push_error("Bow GLB requires GripPoint, ArrowRest, NockPoint and its two references, and BowString.Bow_Draw.")
		return
	model.position -= visual.to_local(grip_point.global_position)
	if data.presentation_overlay:
		if body_mesh != null:
			body_mesh.material_overlay = limb_overlay
		string_mesh.material_overlay = string_overlay
	valid = true
	set_draw_amount(0.0)

func begin_draw() -> bool:
	if not valid or state != State.REST:
		return false
	var candidate := ARROW.instantiate() as ValSweptArrow3D
	# Top-level during nocking so imported parent transforms cannot rotate or scale the projectile twice.
	candidate.top_level = true
	nock.add_child(candidate)
	if not candidate.configure(data.ammunition):
		candidate.queue_free()
		return false
	arrow = candidate
	state = State.DRAWING
	set_draw_amount(0.0)
	return true

func update_draw(delta: float) -> void:
	if state == State.DRAWING:
		set_draw_amount(draw_amount + maxf(0.0, delta) / data.full_draw_seconds)
	elif state == State.RELEASING:
		set_draw_amount(move_toward(draw_amount, 0.0, maxf(0.0, delta) / maxf(0.001, data.release_seconds)))
		if is_zero_approx(draw_amount):
			state = State.RECOVERY
			recovery_left = data.recovery_seconds
	elif state == State.RECOVERY:
		recovery_left -= delta
		if recovery_left <= 0.0:
			state = State.REST
			_align_nocked_arrow()

func set_draw_amount(amount: float) -> void:
	if not valid:
		return
	draw_amount = clampf(amount, 0.0, 1.0)
	string_mesh.set_blend_shape_value(string_shape, draw_amount)
	if limb_shape >= 0:
		body_mesh.set_blend_shape_value(limb_shape, draw_amount)
	nock.global_position = rest.global_position.lerp(drawn.global_position, draw_amount)
	if state == State.DRAWING or state == State.FULL:
		state = State.FULL if draw_amount >= 1.0 else State.DRAWING
	_align_nocked_arrow()

func set_aim_target(point: Vector3) -> void:
	aim_target = point
	_align_nocked_arrow()

func _align_nocked_arrow() -> void:
	if hand_mounted and state == State.REST:
		transform = data.rest_grip_transform()
		return
	if aim_target.is_finite():
		var direction := aim_target - global_position
		if direction.length_squared() > 0.000001:
			look_at(aim_target, Vector3.RIGHT if absf(direction.normalized().dot(Vector3.UP)) > 0.999 else Vector3.UP)
	if not is_instance_valid(arrow):
		return
	# Bring the shaft to the aim point while keeping its tail on the string and its shaft on the offset rest.
	if aim_target.is_finite():
		for iteration in 3:
			var desired := aim_target - nock.global_position
			var shaft := arrow_rest.global_position - nock.global_position
			if desired.length_squared() <= 0.000001 or shaft.length_squared() <= 0.000001:
				break
			global_basis = Basis(Quaternion(shaft.normalized(), desired.normalized())) * global_basis
	arrow.global_position = nock.global_position
	arrow.look_at(arrow_rest.global_position, global_basis.y.normalized())

func release(speed_override := -1.0, damage_override := -1.0) -> ValSweptArrow3D:
	if (state != State.DRAWING and state != State.FULL) or not is_instance_valid(arrow) or not is_instance_valid(projectile_container):
		return null
	_align_nocked_arrow()
	var shot := arrow
	arrow = null
	var charge := draw_amount
	state = State.RELEASING
	var pose := shot.global_transform
	shot.reparent(projectile_container)
	shot.top_level = false
	shot.global_transform = pose
	var exclusions: Array[RID] = []
	_exclude_colliders(self, exclusions)
	if is_instance_valid(firing_entity):
		_exclude_colliders(firing_entity, exclusions)
	var speed_value := speed_override if speed_override >= 0.0 else data.speed_at(charge)
	var damage_value := damage_override if damage_override >= 0.0 else data.damage_at(charge)
	shot.launch(speed_value, damage_value, exclusions, lerpf(1.0, 1.25, charge))
	arrow_fired.emit(shot)
	return shot

func cancel_draw() -> void:
	if is_instance_valid(arrow):
		arrow.queue_free()
		arrow = null
	state = State.REST
	set_draw_amount(0.0)

func _exclude_colliders(node: Node, result: Array[RID]) -> void:
	if node is CollisionObject3D:
		result.append(node.get_rid())
	for child in node.find_children("*", "CollisionObject3D", true, false):
		result.append((child as CollisionObject3D).get_rid())
