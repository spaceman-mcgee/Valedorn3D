class_name ValQuestState
extends RefCounted

signal accomplished(kind: String, id: String, title: String, text: String)
signal changed(quest_id: String, structure_changed: bool)

const KNOWN := 0
const ACTIVE := 1
const COMPLETED := 2
var catalog: ValQuestCatalog
var quests := {}
var lines := {}
var categories := {}
var progress := {}
var discovered_lines := {}
var completed_lines := {}
var flags := {}
var outcomes := {}
var pins := {}
var mode := ""
var tracked := ""
var branch := ""
var previous := ""
var context := {"class_id": "", "specialization_id": ""}
var enforce_context := true

func _init(data: ValQuestCatalog) -> void:
	catalog = data
	for error in data.validate():
		push_error(error)
	for definition in data.quests:
		quests[definition.id] = definition
	for definition in data.storylines:
		lines[definition.id] = definition
	for definition in data.categories:
		categories[definition.id] = definition

func meets(required: PackedStringArray) -> bool:
	return Array(required).all(func(flag): return flags.has(flag))

func lifecycle(id: String) -> int:
	return int(progress.get(id, {}).get("state", -1))

func discover_line(id: String) -> bool:
	if not lines.has(id) or not meets(lines[id].discovery_flags):
		return false
	discovered_lines[id] = true
	_notify("", true)
	return true

func discover(id: String) -> bool:
	if not quests.has(id) or progress.has(id) or not meets(quests[id].discovery_flags):
		return false
	var line_id: String = quests[id].storyline_id
	if not discovered_lines.has(line_id):
		if not meets(lines[line_id].discovery_flags):
			return false
		discovered_lines[line_id] = true
	progress[id] = {"state": KNOWN, "objectives": {}}
	changed.emit(id, true)
	return true

func can_activate(id: String) -> bool:
	if lifecycle(id) != KNOWN:
		return false
	var quest: ValQuestDefinition = quests[id]
	var story: ValStoryline = lines[quest.storyline_id]
	if enforce_context and ((not story.class_id.is_empty() and story.class_id != context.class_id) \
			or (not story.specialization_id.is_empty() and story.specialization_id != context.specialization_id)):
		return false
	return not completed_lines.has(quest.storyline_id) and meets(quest.activation_flags) \
		and Array(quest.prerequisites).all(func(key): return lifecycle(key) == COMPLETED) \
		and (quest.any_prerequisite.is_empty() or Array(quest.any_prerequisite).any(func(key): return lifecycle(key) == COMPLETED))

func activate(id: String) -> bool:
	return activate_many([id]) == 1

## Batched activation preserves branch choice when two options become available together.
func activate_many(ids: Array) -> int:
	var activated := 0
	var last := ""
	for id: String in ids:
		if can_activate(id):
			progress[id].state = ACTIVE
			activated += 1
			last = id
	if activated > 0:
		_notify(last, true)
	return activated

func set_flag(id: String) -> void:
	if not id.is_empty() and not flags.has(id):
		flags[id] = true
		_notify("", true)

func record_outcome(id: String, result: String) -> bool:
	if lifecycle(id) != COMPLETED or outcomes.has(id) or result.is_empty():
		return false
	outcomes[id] = result
	accomplished.emit("decision", id, quests[id].title, result)
	changed.emit(id, false)
	return true

func known_objectives(id: String) -> Array[ValQuestObjective]:
	var result: Array[ValQuestObjective] = []
	if progress.has(id):
		for objective: ValQuestObjective in quests[id].objectives:
			if meets(objective.reveal_flags):
				result.append(objective)
	return result

func amount(id: String, objective_id: String) -> int:
	return int(progress.get(id, {}).get("objectives", {}).get(objective_id, 0))

func advance(id: String, objective_id: String, delta := 1) -> bool:
	if lifecycle(id) != ACTIVE or delta <= 0:
		return false
	for objective in known_objectives(id):
		if objective.id == objective_id:
			var next := mini(objective.target, amount(id, objective.id) + delta)
			if amount(id, objective.id) == next:
				return false
			progress[id].objectives[objective.id] = next
			changed.emit(id, false)
			return true
	return false

func record_event(event_id: String, count := 1) -> void:
	if event_id.is_empty():
		return
	for id: String in progress.keys():
		if lifecycle(id) == ACTIVE:
			for objective in known_objectives(id):
				if objective.event_id == event_id:
					advance(id, objective.id, count)

func complete(id: String) -> bool:
	if lifecycle(id) != ACTIVE or not meets(quests[id].completion_flags):
		return false
	for objective: ValQuestObjective in quests[id].objectives:
		if objective.required and amount(id, objective.id) < objective.target:
			return false
	progress[id].state = COMPLETED
	accomplished.emit("quest", id, quests[id].title, "Quest completed.")
	_notify(id, true)
	return true

func known_quests(line_id: String) -> Array[String]:
	var result: Array[String] = []
	for id: String in progress:
		if quests[id].storyline_id == line_id:
			result.append(id)
	result.sort_custom(func(a, b): return quests[a].order < quests[b].order if quests[a].order != quests[b].order else a < b)
	return result

func track_quest(id: String) -> bool:
	if lifecycle(id) != ACTIVE:
		return false
	mode = "quest"
	tracked = id
	branch = ""
	previous = ""
	changed.emit("", true)
	return true

func track_line(id: String) -> bool:
	if not discovered_lines.has(id) or completed_lines.has(id):
		return false
	var current := hud_quest()
	var keep: bool = lifecycle(current) == ACTIVE and quests[current].storyline_id == id
	mode = "line"
	tracked = id
	branch = current if keep else ""
	previous = ""
	_notify("", true)
	return true

func untrack() -> void:
	_clear_tracking()
	changed.emit("", true)

func _clear_tracking() -> void:
	mode = ""
	tracked = ""
	branch = ""
	previous = ""

func toggle_pin(id: String) -> void:
	if not progress.has(id):
		return
	if pins.has(id):
		pins.erase(id)
	else:
		pins[id] = true
	changed.emit("", true)

func candidates() -> Array[String]:
	var result: Array[String] = []
	if mode != "line" or not lines.has(tracked):
		return result
	for id in known_quests(tracked):
		if lifecycle(id) == ACTIVE and (previous.is_empty() or id in quests[previous].successors):
			result.append(id)
	return result

func choose_branch(id: String) -> bool:
	if id not in candidates():
		return false
	branch = id
	changed.emit("", true)
	return true

func hud_quest() -> String:
	return tracked if mode == "quest" else branch

func _notify(id: String, structure: bool, report_accomplishments := true) -> void:
	for key: String in discovered_lines:
		var line: ValStoryline = lines[key]
		if not completed_lines.has(key) and (not line.completion_flags.is_empty() or not line.completion_quests.is_empty()) \
				and meets(line.completion_flags) and Array(line.completion_quests).all(func(quest): return lifecycle(quest) == COMPLETED):
			completed_lines[key] = true
			if report_accomplishments:
				accomplished.emit("story", key, line.title, "Storyline completed.")
	_update_tracking()
	changed.emit(id, structure)

func _update_tracking() -> void:
	if mode == "quest" and lifecycle(tracked) != ACTIVE:
		_clear_tracking()
	elif mode == "line":
		if not discovered_lines.has(tracked) or completed_lines.has(tracked):
			_clear_tracking()
			return
		if not branch.is_empty() and lifecycle(branch) == COMPLETED:
			previous = branch
			branch = ""
		var options := candidates()
		if branch not in options:
			branch = options[0] if options.size() == 1 else ""

func snapshot() -> Dictionary:
	return {"progress": progress.duplicate(true), "lines": discovered_lines.keys(), "completed": completed_lines.keys(),
		"flags": flags.keys(), "outcomes": outcomes.duplicate(), "pins": pins.keys(), "mode": mode, "tracked": tracked,
		"branch": branch, "previous": previous}

func restore(data: Dictionary) -> void:
	progress.clear()
	discovered_lines.clear()
	completed_lines.clear()
	flags.clear()
	pins.clear()
	outcomes.clear()
	_clear_tracking()
	for flag in _array(data.get("flags")):
		if flag is String:
			flags[flag] = true
	for id in _array(data.get("lines")):
		if id is String and lines.has(id):
			discovered_lines[id] = true
	var saved_progress: Variant = data.get("progress")
	if saved_progress is Dictionary:
		for id in saved_progress:
			var row: Variant = saved_progress[id]
			if not id is String or not quests.has(id) or not row is Dictionary:
				continue
			var status: Variant = row.get("state")
			if not status is int or status < KNOWN or status > COMPLETED:
				continue
			discovered_lines[quests[id].storyline_id] = true
			progress[id] = {"state": status, "objectives": {}}
			var values: Variant = row.get("objectives")
			if values is Dictionary:
				for objective: ValQuestObjective in quests[id].objectives:
					var value: Variant = values.get(objective.id)
					if value is int:
						progress[id].objectives[objective.id] = clampi(value, 0, objective.target)
	for id in _array(data.get("pins")):
		if id is String and progress.has(id):
			pins[id] = true
	for id in _array(data.get("completed")):
		if id is String and discovered_lines.has(id):
			completed_lines[id] = true
	var saved_outcomes: Variant = data.get("outcomes")
	if saved_outcomes is Dictionary:
		for id in saved_outcomes:
			if lifecycle(str(id)) == COMPLETED and saved_outcomes[id] is String:
				outcomes[id] = saved_outcomes[id]
	mode = str(data.get("mode", ""))
	tracked = str(data.get("tracked", ""))
	if mode == "line" and lines.has(tracked):
		var prior := str(data.get("previous", ""))
		var selection := str(data.get("branch", ""))
		if lifecycle(prior) == COMPLETED and quests[prior].storyline_id == tracked:
			previous = prior
		if lifecycle(selection) == ACTIVE and quests[selection].storyline_id == tracked:
			branch = selection
	elif mode != "quest":
		_clear_tracking()
	_notify("", true, false)

func _array(value: Variant) -> Array:
	return value if value is Array else []
