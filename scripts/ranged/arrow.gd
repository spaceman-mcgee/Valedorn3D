class_name ValSweptArrow3D
extends Node3D

signal swept(from: Vector3, to: Vector3)
signal impacted(point: Vector3, target: Node, damaged: bool)

@export var readability_model: PackedScene
@export var trail_style: ValTrailStyle3D
@export var impact_style: ValImpactStyle3D
@export var authored_material_override: Material
var trail: ValMotionTrail3D
var data: ValArrowData3D
var tip: Node3D
var velocity := Vector3.ZERO
var damage := 0.0
var remaining := 0.0
var exclusions: Array[RID] = []
var flying := false
var spent := false
@onready var visual: Node3D = $Visual

func _ready() -> void:
	set_physics_process(false)

func configure(ammunition: ValArrowData3D) -> bool:
	if data != null or ammunition == null or ammunition.model == null:
		push_error("Arrow requires a fresh instance and an imported ammunition model.")
		return false
	var imported := ammunition.model.instantiate() as Node3D
	if imported == null:
		push_error("Arrow model must have a Node3D root.")
		return false
	if ammunition.embedded_bow:
		for bow_node in ["BowBody", "BowGrip", "BowString"]:
			var embedded := imported.get_node_or_null(bow_node)
			if embedded != null:
				embedded.free()
	visual.add_child(imported)
	var origin := imported.find_child(String(ammunition.nock_origin_name), true, false) as Node3D
	tip = imported.find_child(String(ammunition.tip_name), true, false) as Node3D
	if origin == null or tip == null:
		push_error("Arrow GLB is missing its configured nock origin or ArrowTip.")
		return false
	imported.position -= visual.to_local(origin.global_position)
	if to_local(tip.global_position).z >= -0.001:
		push_error("ArrowTip must lie ahead of the nock after the +90 degree visual correction.")
		return false
	data = ammunition
	if authored_material_override != null:
		for mesh: MeshInstance3D in imported.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = authored_material_override
	if readability_model != null and ammunition.presentation_overlay:
		var readability := readability_model.instantiate() as Node3D
		add_child(readability)
		# The overlay's tip is modeled at 0.36885 m. The imported tip remains authoritative.
		readability.scale.z = -to_local(tip.global_position).z / 0.36885
	return true

func launch(speed: float, amount: float, ignored: Array[RID], trail_strength := 1.0) -> void:
	if data == null or flying or spent:
		return
	exclusions = ignored.duplicate()
	velocity = -global_basis.z.normalized() * speed
	damage = amount
	remaining = data.lifetime
	flying = true
	set_physics_process(true)
	if trail_style != null:
		trail = ValMotionTrail3D.new()
		add_child(trail)
		trail.activate(trail_style, trail_strength)
		trail.sample(global_position, 0.0)

func _physics_process(delta: float) -> void:
	remaining -= delta
	if remaining <= 0.0:
		queue_free()
		return
	if not flying:
		return
	var old_tip := tip.global_position
	var offset := to_local(old_tip)
	var gravity := Vector3.DOWN * data.gravity
	var next_velocity := velocity + gravity * delta
	var next_transform := global_transform
	next_transform.origin += (velocity + next_velocity) * (0.5 * delta)
	if not next_velocity.is_zero_approx():
		var forward := next_velocity.normalized()
		var up := Vector3.RIGHT if absf(forward.dot(Vector3.UP)) > 0.999 else Vector3.UP
		next_transform.basis = Basis.looking_at(forward, up).scaled_local(global_basis.get_scale())
	var next_tip := next_transform * offset
	var query := PhysicsRayQueryParameters3D.create(old_tip, next_tip, data.collision_mask, exclusions)
	query.collide_with_areas = true
	query.hit_from_inside = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not swept.get_connections().is_empty():
		swept.emit(old_tip, hit.get("position", next_tip))
	velocity = next_velocity
	if hit.is_empty():
		global_transform = next_transform
		if is_instance_valid(trail):
			trail.sample(global_position, delta)
		return
	flying = false
	spent = true
	if is_instance_valid(trail):
		trail.queue_free()
	next_transform.origin += (hit.position as Vector3) - next_tip
	global_transform = next_transform
	remaining = data.impact_lifetime
	var receiver := hit.collider as Node
	while receiver != null and not receiver.has_method("receive_hit"):
		receiver = receiver.get_parent()
	var damaged := false
	if receiver != null:
		damaged = receiver.receive_hit(damage, velocity.normalized() * 1.8) == true
	if impact_style != null and get_parent() is Node3D:
		impact_style.spawn(get_parent(), hit.position, hit.normal, damaged)
	impacted.emit(hit.position, hit.collider, damaged)
	if remaining <= 0.0:
		queue_free()
