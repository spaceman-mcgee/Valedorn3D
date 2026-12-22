class_name ValChronicleRecorder
extends RefCounted

signal changed(section: String)
const VERSION := 1
const SECTIONS := ["Discoveries", "Bestiary", "People", "Lore", "Legacy", "Notes"]
var definitions: Dictionary = {}
var records: Dictionary = {}
var notes: Dictionary = {}
var next_note := 1
var world_id: String
var time: Callable

func _init(scope: String, clock: Callable) -> void:
	world_id = scope
	time = clock

func register(entry: ValChronicleEntry) -> bool:
	var key := entry.section + ":" + entry.id
	if entry.id.is_empty() or entry.title.is_empty() or definitions.has(key) or entry.section not in SECTIONS:
		return false
	definitions[key] = entry
	return true

func now() -> float:
	return maxf(0.0, float(time.call()))

static func date(value: float) -> String:
	if value < 0:
		return "Date not recorded"
	var minute := int(fposmod(value, 1.0) * 1440)
	return "Day %d · %02d:%02d" % [int(value) + 1, int(minute / 60.0), minute % 60]

## Entry identity is stable. Occurrence identity is required for recurring events.
## Data contains only already disclosed values. Private authored facts stay in definitions.
func record(kind: String, ref: String, occurrence := "", data := {}, stamp := -2.0) -> bool:
	var section := ref.get_slice(":", 0)
	var valid := {
		"Discoveries": ["discover", "visit", "checkpoint", "conquer", "price"],
		"Bestiary": ["encounter", "defeat", "fact"],
		"People": ["introduce", "visit", "fact", "relationship"],
		"Lore": ["learn", "read", "fact"],
		"Legacy": ["milestone"],
	}
	if kind not in valid.get(section, []) or ref.get_slice(":", 1).is_empty():
		return false
	var definition: ValChronicleEntry = definitions.get(ref)
	var existing: Dictionary = records.get(ref, {})
	var first := existing.is_empty()
	if kind == "price" and not _valid_price(data):
		return false
	var repeat: bool = kind in ["encounter", "defeat", "checkpoint", "price", "relationship"]
	var once: bool = kind in ["discover", "introduce", "learn", "milestone", "conquer", "read"]
	if repeat and (occurrence.is_empty() or existing.get("seen", {}).has(kind + ":" + occurrence)):
		return false
	if first and kind in ["visit", "checkpoint", "price", "relationship", "fact", "conquer"]:
		return false
	if once and existing.get("actions", {}).has(kind):
		return false
	if kind == "fact":
		var fact: String = data.get("fact", "")
		if definition == null or not definition.facts.has(fact) or existing.get("facts", {}).has(fact):
			return false
	var title: String = definition.title if definition != null else data.get("title", "")
	if first and title.is_empty():
		return false
	var when := now() if stamp == -2.0 else stamp
	var row := existing
	if first:
		row = {"title": title, "category": definition.category if definition else data.get("category", ""),
			"region": definition.region if definition else data.get("region", ""),
			"text": definition.introduction if definition else data.get("text", ""),
			"first": when, "last": when, "facts": {}, "seen": {}, "actions": {}, "events": [],
			"links": Array(definition.links) if definition else data.get("links", []).duplicate(),
			"encounters": 0, "defeats": 0, "unread": true}
		records[ref] = row
	if when >= 0:
		row.last = maxf(row.last, when)
	row.actions[kind] = true
	if repeat:
		row.seen[kind + ":" + occurrence] = true
	match kind:
		"encounter", "defeat":
			var counter := "encounters" if kind == "encounter" else "defeats"
			row[counter] += 1
			if definition != null:
				for fact in definition.encounter_thresholds:
					if row.encounters >= definition.encounter_thresholds[fact]:
						_reveal(row, definition, fact, "Field observation", when)
		"fact":
			_reveal(row, definition, data.fact, data.get("source", ""), when)
		"checkpoint", "conquer", "price", "relationship":
			var event := {"kind": kind, "date": when, "text": str(data.get("text", ""))}
			if kind == "price":
				for key in ["commodity_id", "commodity", "merchant", "currency", "buy", "sell", "source"]:
					event[key] = data[key]
				event.text = "%s · %s · Buy %d %s · Sell %d %s. Historical observation." % [
					event.commodity, event.merchant, event.buy, event.currency, event.sell, event.currency]
			row.events.append(event)
			row.unread = true
			if kind == "checkpoint":
				row.depth = maxi(int(row.get("depth", 0)), int(data.get("layer", 0)))
		"read":
			if definition != null:
				for target in definition.reading_unlocks:
					record("fact", target, "", {"fact": definition.reading_unlocks[target], "source": row.title}, when)
	if section == "Legacy":
		row.event_type = str(data.get("event_type", "Accomplishment"))
	changed.emit(section)
	return true

func _reveal(row: Dictionary, entry: ValChronicleEntry, fact: String, source: String, when: float) -> void:
	if entry.facts.has(fact) and not row.facts.has(fact):
		row.facts[fact] = {"text": entry.facts[fact], "source": source, "date": when}
		row.unread = true

func mark_read(ref: String) -> void:
	if records.has(ref) and records[ref].unread:
		records[ref].unread = false
		changed.emit(ref.get_slice(":", 0))

func save_note(id: String, title: String, body: String, tags: String, pinned: bool, links: Array) -> String:
	if id.is_empty():
		id = str(next_note)
		next_note += 1
	var before: Dictionary = notes.get(id, {})
	notes[id] = {"title": title.strip_edges().left(120), "text": body.left(32000), "tags": tags.left(240),
		"pinned": pinned, "links": links.duplicate(), "first": before.get("first", now()), "last": now()}
	changed.emit("Notes")
	return id

func delete_note(id: String) -> void:
	if notes.erase(id):
		changed.emit("Notes")

func snapshot() -> Dictionary:
	return {"version": VERSION, "world": world_id, "records": records.duplicate(true),
		"notes": notes.duplicate(true), "next_note": next_note}

func restore(data: Variant) -> bool:
	if not data is Dictionary or data.get("version") != VERSION or data.get("world") != world_id:
		return false
	if not data.get("records") is Dictionary or not data.get("notes") is Dictionary:
		return false
	records = data.records.duplicate(true)
	notes = data.notes.duplicate(true)
	next_note = maxi(1, int(data.get("next_note", 1)))
	while notes.has(str(next_note)):
		next_note += 1
	changed.emit("")
	return true

func _valid_price(data: Dictionary) -> bool:
	for key in ["commodity_id", "commodity", "merchant", "currency", "source"]:
		if not data.get(key) is String or data[key].is_empty():
			return false
	return data.currency in ["Bronze", "Silver", "Gold"] and data.get("buy") is int and data.get("sell") is int and data.buy >= 0 and data.sell >= 0
