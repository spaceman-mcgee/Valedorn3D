class_name ValLootLedger3D
extends RefCounted

signal changed
signal received(item: ValLootItem3D, amount: int)
const CATALOG := preload("res://resources/loot/catalog.tres")
const CAPACITY := 24
const MAX_BALANCE := 1_000_000_000
var wallet := {"bronze": 0, "silver": 0, "gold": 0}
var stacks: Array[Dictionary] = []
var sources := {}
var totals := {"chests": 0, "received": {}}

func resolve(source: String, rewards: Array[Dictionary], chest := false) -> bool:
	if source.is_empty() or sources.has(source):
		return false
	sources[source] = rewards.duplicate(true)
	if chest:
		totals.chests += 1
	changed.emit()
	return true

func collect(source: String, index: int) -> bool:
	if not sources.has(source) or index < 0 or index >= sources[source].size():
		return false
	var row: Dictionary = sources[source][index]
	var item := CATALOG.item(str(row.get("id", "")))
	var count := int(row.get("amount", 0))
	if item == null or count <= 0 or count > 100000 or row.get("claimed", false):
		return false
	if item.category == "currency":
		if not wallet.has(item.id) or wallet[item.id] > MAX_BALANCE - count:
			return false
		wallet[item.id] += count
	else:
		var space := maxi(0, CAPACITY - stacks.size()) * item.stack_limit
		for stack in stacks:
			if stack.id == item.id:
				space += maxi(0, item.stack_limit - stack.amount)
		if space < count:
			return false
		var remaining := count
		for stack in stacks:
			if stack.id == item.id:
				var transfer := mini(remaining, maxi(0, item.stack_limit - stack.amount))
				stack.amount += transfer
				remaining -= transfer
		while remaining > 0:
			var transfer := mini(item.stack_limit, remaining)
			stacks.append({"id": item.id, "amount": transfer})
			remaining -= transfer
	row.claimed = true
	totals.received[item.id] = totals.received.get(item.id, 0) + count
	changed.emit()
	received.emit(item, count)
	return true

## Only explicit services should invoke exchange. Purchases can use change_wallet with exact prices.
func exchange(from: String, to: String, units: int) -> bool:
	if not ((from == "bronze" and to == "silver") or (from == "silver" and to == "gold")):
		return false
	if units <= 0 or units > MAX_BALANCE / 10.0:
		return false
	return change_wallet({from: -units * 10, to: units})

func change_wallet(changes: Dictionary) -> bool:
	for id in changes:
		if not wallet.has(id) or not changes[id] is int or changes[id] < -wallet[id] or changes[id] > MAX_BALANCE - wallet[id]:
			return false
	for id in changes:
		wallet[id] += changes[id]
	changed.emit()
	return true

func snapshot() -> Dictionary:
	return {"wallet": wallet, "stacks": stacks, "sources": sources, "totals": totals}.duplicate(true)

func restore(data: Variant) -> void:
	var saved: Dictionary = data if data is Dictionary else {}
	var balances: Variant = saved.get("wallet", {})
	for id in wallet:
		wallet[id] = clampi(balances.get(id, 0), 0, MAX_BALANCE) if balances is Dictionary and balances.get(id, 0) is int else 0
	stacks.clear()
	for row in saved.get("stacks", []) if saved.get("stacks", []) is Array else []:
		if not row is Dictionary or stacks.size() >= CAPACITY:
			continue
		var item := CATALOG.item(str(row.get("id", "")))
		if item != null and item.category != "currency" and row.get("amount") is int and row.amount in range(1, item.stack_limit + 1):
			stacks.append({"id": item.id, "amount": row.amount})
	sources.clear()
	var entries: Variant = saved.get("sources")
	if entries is Dictionary:
		for source in entries:
			if source is String and entries[source] is Array:
				var rewards: Array[Dictionary] = []
				for row in entries[source]:
					if row is Dictionary:
						rewards.append(row.duplicate(true))
				sources[source] = rewards
	var saved_totals: Variant = saved.get("totals")
	totals = saved_totals.duplicate(true) if saved_totals is Dictionary and saved_totals.get("chests") is int and saved_totals.get("received") is Dictionary else {"chests": 0, "received": {}}
	changed.emit()
