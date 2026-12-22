extends SceneTree

const CHEST := preload("res://scenes/loot/chest.tscn")
const TABLE := preload("res://resources/loot/woodland.tres")
const SHOWCASE := preload("res://resources/loot/showcase.tres")
const TRIALS := 70000
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, failure: String) -> void:
	if not condition:
		failures += 1
		push_error(failure)

func near_count(count: int, samples: int, probability: float, label: String) -> void:
	var mean := samples * probability
	var deviation := sqrt(samples * probability * (1.0 - probability))
	check(absf(count - mean) < 6.0 * deviation, label + " outside six standard deviations")

func statistics() -> void:
	var count := {}
	var quantities := {}
	var coins := 0
	var gems := 0
	var all_rewards := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 74117
	var denomination := {"bronze": 0, "silver": 0, "gold": 0}
	for trial in TRIALS:
		denomination[ValLootTable3D.denomination(rng)] += 1
		for row in TABLE.roll(trial, "statistics", ValLootLedger3D.CATALOG):
			count[row.id] = count.get(row.id, 0) + 1
			var bins: Dictionary = quantities.get_or_add(row.id, {})
			bins[row.amount] = bins.get(row.amount, 0) + 1
			all_rewards += 1
			if row.id in ValLootTable3D.COINS:
				coins += 1
			else:
				gems += 1
	for entry in [["bronze", 4.0 / 7], ["silver", 2.0 / 7], ["gold", 1.0 / 7]]:
		near_count(denomination[entry[0]], TRIALS, entry[1], entry[0])
		near_count(count[entry[0]], coins, entry[1], entry[0] + " in chest")
	for id in ["ruby", "emerald", "sapphire"]:
		near_count(count[id], TRIALS, 1.0 / 14, id)
	check(absf(coins - TRIALS * (1.25 + 3.0 / 14)) < 1000, "Total chest currency rate")
	for id in quantities:
		var bounds: Vector2i = TABLE.quantities[id]
		check(quantities[id].size() == bounds.y - bounds.x + 1, "Range coverage for " + id)
		for quantity in quantities[id]:
			check(quantity >= bounds.x and quantity <= bounds.y, "Quantity outside authored range")
	print("Chest trials ", TRIALS, " ordinary rolls ", TRIALS * 3, " bonus attempts ", TRIALS,
		" total rewards ", all_rewards, " currency ", coins, " gems ", gems,
		" by item ", count, " conditional trials ", denomination)
	print("Quantity histograms ", quantities)

func run() -> void:
	statistics()
	change_scene_to_file("res://scenes/core/game.tscn")
	await scene_changed
	await physics_frame
	var game := current_scene
	var ledger: ValLootLedger3D = game.loot
	var chest := CHEST.instantiate() as ValTreasureChest3D
	chest.stable_id = "test:woodland"
	chest.loot_table = SHOWCASE
	game.add_child(chest)
	var start: Vector3 = game.player.global_position
	chest.global_position = start + Vector3(0, 0, 1.5)
	chest.bind(ledger, game.player, game.world.seed_value)
	await physics_frame
	check(game._nearby_chest() == chest, "Normal interaction did not detect chest")
	check(chest.interact(game.player) and not chest.interact(game.player), "Chest rolled twice")
	await create_timer(0.85).timeout
	check(chest.drops.size() == 6 and chest.visual_lid.rotation_degrees.x < -100.0, "Chest animation or six drops missing")
	for drop in chest.drops:
		if is_instance_valid(drop):
			check(drop.clearance > 0.0 and drop.spin.get_child_count() == 1, "Imported visual absent")
	for index in 6:
		ledger.collect(chest.stable_id, index)
		check(not ledger.collect(chest.stable_id, index), "Duplicate collection succeeded")
	check(ledger.wallet == {"gold": 1, "silver": 1, "bronze": 1} and ledger.stacks.size() == 3, "Receipt grants wrong")
	check(not ledger.change_wallet({"gold": -2, "bronze": 100}), "Mixed unaffordable wallet change")
	check(ledger.change_wallet({"bronze": 20}) and ledger.exchange("bronze", "silver", 2) and ledger.wallet.bronze == 1, "Exact exchange")
	for index in range(ledger.stacks.size(), ValLootLedger3D.CAPACITY):
		ledger.stacks.append({"id": "ruby", "amount": 49})
	ledger.stacks[0] = {"id": "emerald", "amount": 49}
	ledger.resolve("test:full", [{"id": "emerald", "amount": 49}])
	check(not ledger.collect("test:full", 0) and not ledger.sources["test:full"][0].get("claimed", false), "Full bag lost reward")
	var pending := CHEST.instantiate() as ValTreasureChest3D
	pending.stable_id = "test:pending"
	pending.loot_table = SHOWCASE
	game.add_child(pending)
	pending.global_position = start + Vector3(1.6, 0, 0)
	pending.bind(ledger, game.player, game.world.seed_value)
	check(pending.interact(game.player), "Could not open second chest")
	var path := "user://loot_smoke.cfg"
	check(game.save_game(path) == OK, "Save failed")
	ledger.restore({})
	check(game.load_game(path), "Load failed")
	check(chest.visual_lid.rotation_degrees.x < -100.0 and ledger.sources["test:woodland"].size() == 6, "Chest state lost")
	check(not ledger.collect("test:woodland", 0) and not ledger.sources["test:full"][0].get("claimed", false), "Reward validity lost on load")
	check(pending.drops.size() == 6 and pending.visual_lid.rotation_degrees.x < -100.0, "Save during lid animation lost pending drops")
	var location := pending.global_position
	game.remove_child(pending)
	pending.queue_free()
	var reloaded := CHEST.instantiate() as ValTreasureChest3D
	reloaded.stable_id = "test:pending"
	game.add_child(reloaded)
	reloaded.global_position = location
	reloaded.bind(ledger, game.player, game.world.seed_value)
	check(reloaded.drops.size() == 6 and not reloaded.can_open(game.player), "Reinstanced chest rerolled or lost loot")
	reloaded.queue_free()
	chest.queue_free()
	game._place_player(Vector3(9, 0.3, 38.2))
	await create_timer(0.7).timeout
	check(is_instance_valid(game.treasure_station), "Training station missing")
	if is_instance_valid(game.treasure_station):
		var training: ValLootLedger3D = game.treasure_station.ledger
		check(training.wallet.bronze == 1, "No physical attraction receipt")
		check(ledger.wallet.gold == 1, "Training reward leaked")
		game.treasure_station.reset()
		check(training.wallet.bronze == 0 and training.sources["training:samples"].size() == 6, "Training reset failed")
	game._place_player(start)
	await create_timer(0.2).timeout
	check(not is_instance_valid(game.treasure_station), "Training state not released")
	if failures == 0:
		print("PASS treasure loot, visuals, wallet, capacity, persistence, and training isolation.")
	quit(1 if failures else 0)
