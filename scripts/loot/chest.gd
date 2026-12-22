class_name ValTreasureChest3D
extends StaticBody3D

const PICKUP := preload("res://scenes/loot/pickup.tscn")
@export var stable_id: String
@export var loot_table: ValLootTable3D = preload("res://resources/loot/woodland.tres")
@export var opening_duration := 0.42
@export var open_angle := -108.0
@export var interaction_radius := 2.1
@export var ejection_distance := 1.8
@export var visual_lid: Node3D
@export var loot_spawn: Marker3D
@export var opening_sound: AudioStream
@export var opening_effect: PackedScene
var ledger: ValLootLedger3D
var actor: Node3D
var seed_value: int
var drops: Array[Node3D] = []
var opening: Tween

func _ready() -> void:
	add_to_group("treasure_chest")

func bind(owner_ledger: ValLootLedger3D, player: Node3D, world_seed: int) -> void:
	ledger = owner_ledger
	actor = player
	seed_value = world_seed
	refresh()

func can_open(player: Node3D) -> bool:
	return ledger != null and loot_table != null and not stable_id.is_empty() and not ledger.sources.has(stable_id) 		and player.global_position.distance_squared_to(global_position) <= interaction_radius * interaction_radius

func interact(player: Node3D) -> bool:
	if not can_open(player) or not ledger.resolve(stable_id, loot_table.roll(hash([seed_value, stable_id]), stable_id, ValLootLedger3D.CATALOG), true):
		return false
	if opening_sound != null:
		var sound := AudioStreamPlayer3D.new()
		sound.stream = opening_sound
		add_child(sound)
		sound.finished.connect(sound.queue_free)
		sound.play()
	opening = create_tween().set_parallel()
	if visual_lid != null:
		opening.tween_property(visual_lid, "rotation_degrees:x", open_angle, opening_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	opening.tween_callback(_release).set_delay(opening_duration * 0.70)
	return true

func _release() -> void:
	if opening_effect != null:
		var effect := opening_effect.instantiate()
		(loot_spawn if loot_spawn != null else self).add_child(effect)
		get_tree().create_timer(2.0).timeout.connect(effect.queue_free)
	_spawn(true)

func refresh() -> void:
	if opening != null and opening.is_valid():
		opening.kill()
	for drop in drops:
		if is_instance_valid(drop):
			drop.queue_free()
	drops.clear()
	if visual_lid != null:
		visual_lid.rotation_degrees.x = open_angle if ledger.sources.has(stable_id) else 0.0
	if ledger.sources.has(stable_id):
		_spawn(false)

func _spawn(eject: bool) -> void:
	var entries: Array = ledger.sources.get(stable_id, [])
	var start := loot_spawn.global_position if loot_spawn != null else global_position + Vector3.UP * 0.5
	for i in entries.size():
		var row: Dictionary = entries[i]
		var item := ValLootLedger3D.CATALOG.item(str(row.get("id", "")))
		if row.get("claimed", false) or item == null:
			continue
		var drop := PICKUP.instantiate() as ValLootPickup3D
		drops.append(drop)
		add_child(drop)
		var ground: Vector3 = row.get("landing", Vector3.INF)
		if not ground.is_finite():
			ground = to_local(_landing(i, entries.size(), start))
			row.landing = ground
		drop.setup(item, ledger, actor, stable_id, i, start, to_global(ground), eject)

func _landing(index: int, count: int, start: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	for offset in [0.0, 0.8, -0.8, 1.6, -1.6, PI]:
		var angle: float = lerpf(-0.92, 0.92, float(index) / maxi(1, count - 1)) + offset
		var outward := global_basis.z.normalized().rotated(Vector3.UP, angle)
		var point := global_position + outward * ejection_distance
		var floor_ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 1.6, point - Vector3.UP * 2, 1, [get_rid()])
		var hit := space.intersect_ray(floor_ray)
		if not hit.is_empty() and hit.normal.y >= 0.65:
			var ground: Vector3 = hit.position
			var path := PhysicsRayQueryParameters3D.create(start, ground + Vector3.UP * 0.38, 1, [get_rid()])
			if space.intersect_ray(path).is_empty():
				return ground
	# Opening requires proximity. Fall back to the player's reachable floor.
	var fallback := actor.global_position
	var floor_ray := PhysicsRayQueryParameters3D.create(fallback + Vector3.UP * 0.2, fallback - Vector3.UP * 2, 1)
	var floor_hit := space.intersect_ray(floor_ray)
	return floor_hit.get("position", fallback)
