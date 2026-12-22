class_name ValLootPickup3D
extends Node3D

enum Phase { EJECTING, AVAILABLE, COLLECTING, COLLECTED }
@export var spin_speed := 120.0
@export var collection_spin_speed := 540.0
@export var hover_height := 0.15
@export var bob_amplitude := 0.04
@export var bob_period := 1.5
@export var attraction_radius := 1.25
@export var ejection_duration := 0.55
@export var collection_duration := 0.26
@export var collection_target := Vector3(0, 0.9, 0)
@export var final_scale := 0.15
var state := Phase.AVAILABLE
var item: ValLootItem3D
var ledger: ValLootLedger3D
var player: Node3D
var source: String
var index: int
var landing: Vector3
var origin: Vector3
var flight_start: Vector3
var age := 0.0
var clearance := 0.0
var retry := 0.0
@onready var spin: Node3D = $Spin

func setup(entry: ValLootItem3D, owner_ledger: ValLootLedger3D, actor: Node3D, source_id: String,
		slot: int, start: Vector3, ground: Vector3, eject: bool) -> void:
	item = entry
	ledger = owner_ledger
	player = actor
	source = source_id
	index = slot
	landing = ground
	origin = start
	global_position = start if eject else ground
	clearance = item.visual.mount(spin) if item.visual != null else 0.0
	state = Phase.EJECTING if eject else Phase.AVAILABLE
	spin.rotation.y = fposmod(float(hash([source, index])) * 0.031, TAU)

func _physics_process(delta: float) -> void:
	if item == null or not is_instance_valid(player):
		return
	if state == Phase.AVAILABLE and player.global_position.distance_squared_to(landing) > 400:
		hide()
		return
	show()
	age += delta
	retry = maxf(0.0, retry - delta)
	var axis := item.visual.spin_axis.normalized() if item.visual != null else Vector3.UP
	if axis.is_zero_approx():
		axis = Vector3.UP
	spin.rotate(axis, deg_to_rad(collection_spin_speed if state == Phase.COLLECTING else spin_speed) * delta)
	match state:
		Phase.EJECTING:
			var t := clampf(age / maxf(0.01, ejection_duration), 0, 1)
			global_position = origin.lerp(landing, t) + Vector3.UP * (sin(t * PI) * 0.9 + clearance)
			if t >= 1.0:
				state = Phase.AVAILABLE
				age = 0.0
		Phase.AVAILABLE:
			global_position = landing + Vector3.UP * (clearance + hover_height + bob_amplitude * sin(age * TAU / maxf(0.01, bob_period)))
			if retry == 0 and global_position.distance_squared_to(player.global_position + collection_target) < attraction_radius * attraction_radius 					and _has_path():
				state = Phase.COLLECTING
				flight_start = global_position
				age = 0
		Phase.COLLECTING:
			if player.global_position.distance_squared_to(landing) > 36 or not _has_path():
				_cancel()
				return
			var t := clampf(age / maxf(0.01, collection_duration), 0, 1)
			global_position = flight_start.lerp(player.global_position + collection_target, t * t)
			spin.scale = Vector3.ONE * lerpf(1.0, final_scale, t)
			if t >= 1.0:
				state = Phase.COLLECTED
				if ledger.collect(source, index):
					queue_free()
				else:
					_cancel()

func _cancel() -> void:
	state = Phase.AVAILABLE
	spin.scale = Vector3.ONE
	age = 0.0
	retry = 0.85

func _has_path() -> bool:
	var query := PhysicsRayQueryParameters3D.create(
		landing + Vector3.UP * maxf(0.22, clearance + hover_height), player.global_position + collection_target, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()
