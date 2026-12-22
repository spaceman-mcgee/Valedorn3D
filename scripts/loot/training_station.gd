class_name ValTreasureStation3D
extends Node3D

const CHEST := preload("res://scenes/loot/chest.tscn")
const PICKUP := preload("res://scenes/loot/pickup.tscn")
const SHOWCASE := preload("res://resources/loot/showcase.tres")
var ledger := ValLootLedger3D.new()
var actor: Node3D
var land: ValWorld3D
var generation := 0

func build(player: Node3D, world: ValWorld3D) -> void:
	actor = player
	land = world
	reset()

func reset() -> void:
	for node in get_children():
		remove_child(node)
		node.queue_free()
	ledger.restore({})
	generation += 1
	_place_chest("standard", Vector2(11, 29), null, "Woodland chest")
	_place_chest("showcase", Vector2(11, 34), SHOWCASE, "All six treasures")
	_label("Treasure testing · E open · Y reset", _ground(Vector2(10, 25.5)) + Vector3.UP * 1.0)
	var samples: Array[Dictionary] = []
	for item in ValLootLedger3D.CATALOG.items:
		samples.append({"id": item.id, "amount": 1})
	ledger.resolve("training:samples", samples)
	for i in samples.size():
		var point := _ground(Vector2(9.0 + (i % 3) * 1.8, 39.0 + floori(i / 3.0) * 2.0))
		var item := ValLootLedger3D.CATALOG.item(samples[i].id)
		var pickup := PICKUP.instantiate() as ValLootPickup3D
		add_child(pickup)
		pickup.setup(item, ledger, actor, "training:samples", i, point, point, false)
		_label(item.title, point + Vector3.UP * 0.85)

func _place_chest(id: String, point: Vector2, table: ValLootTable3D, caption: String) -> void:
	var chest := CHEST.instantiate() as ValTreasureChest3D
	chest.stable_id = "training:" + id
	if table != null:
		chest.loot_table = table
	add_child(chest)
	chest.global_position = _ground(point)
	# Face the approach so the spill lands toward the training player.
	chest.rotation.y = PI
	chest.bind(ledger, actor, land.seed_value + generation)
	_label(caption, chest.global_position + Vector3.UP * 0.95)

func _ground(point: Vector2) -> Vector3:
	return Vector3(point.x, land.terrain.surface_height(land.map, point), point.y)

func _label(value: String, point: Vector3) -> void:
	var label := Label3D.new()
	label.text = value
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.006
	add_child(label)
	label.global_position = point
