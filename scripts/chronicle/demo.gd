class_name ValKnowledgeDemo
extends RefCounted

const ACTIONS := ["Discover location", "Revisit location", "Discover procedural ruin", "Encounter creature",
	"Defeat creature", "Study creature", "Meet NPC", "Learn NPC information", "Relationship milestone",
	"Discover document", "Read document", "Learn lore", "Dungeon checkpoint", "Complete dungeon", "Earn title",
	"Reputation milestone", "Acquire companion", "Companion Bond milestone", "Observe merchant price",
	"Narrative decision", "Advance a day"]

var calendar := {"elapsed": 5.25}
var elapsed: float:
	get: return calendar.elapsed
	set(value): calendar.elapsed = value
var serial := 20
var recorder: ValChronicleRecorder

func _init() -> void:
	var demo_calendar := calendar
	recorder = ValChronicleRecorder.new("demonstration", func(): return demo_calendar.elapsed)
	var data: Array = JSON.parse_string(FileAccess.get_file_as_string("res://resources/chronicle/demo.json"))
	for row: Array in data:
		var entry := ValChronicleEntry.new()
		var ref: String = row[0]
		entry.section = ref.get_slice(":", 0)
		entry.id = ref.get_slice(":", 1)
		entry.title = row[1]
		entry.category = row[2]
		entry.region = row[3]
		entry.introduction = row[4]
		if row.size() > 5:
			entry.links = PackedStringArray(row[5])
		if row.size() > 6:
			entry.facts.assign(row[6])
		if ref == "Bestiary:thornling":
			entry.encounter_thresholds.assign({"habitat": 7, "attacks": 14, "ecology": 28, "origin": 49})
		if ref == "Lore:field_book":
			entry.reading_unlocks.assign({"Bestiary:thornling": "research"})
		recorder.register(entry)
		if ref in ["Discoveries:ruin", "People:traveler", "Lore:field_book", "Lore:inscription"]:
			continue
		var kind: String = {"Discoveries": "discover", "Bestiary": "encounter", "People": "introduce",
			"Lore": "learn", "Legacy": "milestone"}[entry.section]
		recorder.record(kind, ref, "initial", {"event_type": entry.category}, 0.25 + data.find(row) * 0.14)
	for index in range(1, 7):
		recorder.record("encounter", "Bestiary:thornling", "initial-%d" % index)
	for action in [2, 8, 12, 13, 14, 15, 16, 18]:
		trigger(action)
	for note in [
		["The Forgotten Shrine", "The stone faces west. I want to return at dusk.", "mysteries", true, ["Discoveries:shrine"]],
		["Merchant Price Observations", "Check the supplier next time I pass through Greenmere.", "trade", false, ["Discoveries:greenmere"]],
		["Possible Woodland Passage", "Look for a crossing beyond the high bank.", "travel", true, ["Discoveries:greenfold"]],
		["Questions for the Village Blacksmith", "Ask about the maker’s mark.", "people", false, []]]:
		recorder.save_note("", note[0], note[1], note[2], note[3], note[4])

func trigger(action: int) -> bool:
	serial += 1
	var occurrence := "demo-%d" % serial
	match action:
		0: return recorder.record("discover", "Discoveries:crossing", "", {"title": "West Bank Crossing", "category": "Points of interest", "region": "Greenmere"})
		1: return recorder.record("visit", "Discoveries:greenmere")
		2: return recorder.record("discover", "Discoveries:ruin")
		3: return recorder.record("encounter", "Bestiary:thornling", occurrence)
		4: return recorder.record("defeat", "Bestiary:thornling", occurrence)
		5: return recorder.record("fact", "Bestiary:hare", "", {"fact": "behavior", "source": "Patient observation"})
		6: return recorder.record("introduce", "People:traveler")
		7: return recorder.record("fact", "People:tamsin", "", {"fact": "past", "source": "Conversation"})
		8: return recorder.record("relationship", "People:tamsin", occurrence, {"text": "Thanked you for returning the lost ledger."})
		9: return recorder.record("learn", "Lore:field_book")
		10: return recorder.record("read", "Lore:field_book")
		11: return recorder.record("learn", "Lore:inscription")
		12: return recorder.record("checkpoint", "Discoveries:delve", "layer-five", {"layer": 5, "text": "Activated the refuge at layer five."})
		13: return recorder.record("conquer", "Discoveries:delve", "", {"text": "Reached the end of the trial."})
		14: return recorder.record("milestone", "Legacy:protector", "", {"event_type": "Titles"})
		15: return recorder.record("milestone", "Legacy:recognition", "", {"event_type": "Reputation"})
		16: return recorder.record("milestone", "Legacy:companion", "", {"event_type": "Companions"})
		17: return recorder.record("milestone", "Legacy:bond", "", {"title": "A Familiar Presence", "category": "Companions", "text": "Trinket reached a Bond milestone.", "links": ["People:trinket"]})
		18: return recorder.record("price", "Discoveries:greenmere", occurrence, {"commodity_id": "timber", "commodity": "Timber", "merchant": "Mill merchant", "currency": "Bronze", "buy": 7, "sell": 4, "source": "Mill price board"})
		19: return recorder.record("milestone", "Legacy:choice", "", {"title": "At the Fork", "category": "Decisions", "text": "You chose to return the ledger."})
		20:
			elapsed += 1
			return true
	return false
