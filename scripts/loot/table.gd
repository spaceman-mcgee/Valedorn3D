class_name ValLootTable3D
extends Resource

const COINS := ["bronze", "silver", "gold"]
@export_range(0, 64) var ordinary_rolls := 3
@export var ordinary_weights := {"gear": 5, "coin": 5, "tonic": 2}
@export var ordinary_chance := Vector2i(1, 1)
@export var treasure_chance := Vector2i(3, 7)
@export var treasure_weights := {"coin": 21, "ruby": 7, "emerald": 7, "sapphire": 7}
@export var culture_weights := {"human": {"coin": 2.0}, "goblin": {"ruby": 4.0}, "dwarf": {"emerald": 4.0}}
@export var regional_weights := {}
@export var quantities := {"bronze": Vector2i(14, 35), "silver": Vector2i(4, 12),
	"gold": Vector2i(1, 3), "ruby": Vector2i(1, 2), "emerald": Vector2i(1, 2), "sapphire": Vector2i(1, 2)}
@export var guaranteed: Dictionary[String, int]
@export var culture: String
@export var region: String

static func denomination(rng: RandomNumberGenerator) -> String:
	var roll := rng.randi_range(1, 7)
	return "bronze" if roll <= 4 else ("silver" if roll <= 6 else "gold")

func roll(seed_value: int, source: String, catalog: ValLootCatalog3D) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not guaranteed.is_empty():
		for id in guaranteed:
			if catalog.item(id) != null and guaranteed[id] > 0:
				result.append({"id": id, "amount": guaranteed[id]})
		return result
	var ordinary := RandomNumberGenerator.new()
	ordinary.seed = seed_value
	for index in ordinary_rolls:
		if _chance(ordinary, ordinary_chance):
			_append(result, _weighted(ordinary, ordinary_weights), seed_value, "%s/%d/%d" % [source, seed_value, index], catalog)
	var treasure := RandomNumberGenerator.new()
	treasure.seed = hash([seed_value, source, "treasure"])
	if _chance(treasure, treasure_chance):
		var weights := treasure_weights.duplicate()
		for id in weights:
			weights[id] = roundi(weights[id] * culture_weights.get(culture, {}).get(id, 1.0)
				* regional_weights.get(region, {}).get(id, 1.0))
		_append(result, _weighted(treasure, weights), seed_value, "%s/%d/treasure" % [source, seed_value], catalog, treasure)
	return result

func _append(result: Array[Dictionary], id: String, seed_value: int, uid: String, catalog: ValLootCatalog3D,
		treasure_rng: RandomNumberGenerator = null) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, uid, "denomination"])
	if id == "coin":
		id = denomination(rng)
	elif treasure_rng != null:
		rng = treasure_rng
	if catalog.item(id) == null:
		return
	var bounds: Vector2i = quantities.get(id, Vector2i.ONE)
	result.append({"id": id, "amount": rng.randi_range(maxi(1, bounds.x), maxi(maxi(1, bounds.x), bounds.y))})

static func _chance(rng: RandomNumberGenerator, ratio: Vector2i) -> bool:
	return ratio.y > 0 and ratio.x > 0 and rng.randi_range(1, ratio.y) <= ratio.x

static func _weighted(rng: RandomNumberGenerator, weights: Dictionary) -> String:
	var total := 0
	for weight in weights.values():
		total += maxi(0, int(weight))
	if total == 0:
		return ""
	var ticket := rng.randi_range(1, total)
	for id in weights:
		ticket -= maxi(0, int(weights[id]))
		if ticket <= 0:
			return id
	return ""
