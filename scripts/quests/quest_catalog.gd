class_name ValQuestCatalog
extends Resource

@export var categories: Array[ValQuestCategory]
@export var storylines: Array[ValStoryline]
@export var quests: Array[ValQuestDefinition]

func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	var category_ids := {}
	var lines := {}
	var entries := {}
	for category in categories:
		if category == null or category.id.is_empty() or category_ids.has(category.id):
			errors.append("Missing or duplicate category ID.")
		else:
			category_ids[category.id] = true
	for line in storylines:
		if line == null or line.id.is_empty() or lines.has(line.id):
			errors.append("Missing or duplicate storyline ID.")
			continue
		lines[line.id] = line
		if not category_ids.has(line.category_id):
			errors.append("Unknown category for " + line.id)
	for quest in quests:
		if quest == null or quest.id.is_empty() or entries.has(quest.id):
			errors.append("Missing or duplicate quest ID.")
			continue
		entries[quest.id] = quest
		if not lines.has(quest.storyline_id):
			errors.append("Unknown storyline for " + quest.id)
		var objective_ids := {}
		for objective in quest.objectives:
			if objective == null or objective.id.is_empty() or objective_ids.has(objective.id) or objective.target < 1:
				errors.append("Invalid objective in " + quest.id)
			else:
				objective_ids[objective.id] = true
	for quest: ValQuestDefinition in entries.values():
		for reference in quest.prerequisites + quest.any_prerequisite + quest.successors:
			if not entries.has(reference):
				errors.append("Unknown quest %s referenced by %s" % [reference, quest.id])
	for line: ValStoryline in lines.values():
		for id in line.completion_quests:
			if not entries.has(id) or entries[id].storyline_id != line.id:
				errors.append("Invalid completion quest %s for %s" % [id, line.id])
	var reachable := {}
	var keep_scanning := true
	while keep_scanning:
		keep_scanning = false
		for quest: ValQuestDefinition in entries.values():
			if reachable.has(quest.id):
				continue
			if not Array(quest.prerequisites).all(func(id): return reachable.has(id)):
				continue
			if not quest.any_prerequisite.is_empty() and not Array(quest.any_prerequisite).any(func(id): return reachable.has(id)):
				continue
			reachable[quest.id] = true
			keep_scanning = true
	for id in entries:
		if not reachable.has(id):
			errors.append("Unreachable quest or prerequisite cycle: " + id)
	var visited := {}
	for id in entries:
		if _successor_cycle(id, entries, visited):
			errors.append("Successor cycle: " + id)
	return errors

func _successor_cycle(id: String, entries: Dictionary, visited: Dictionary) -> bool:
	if not entries.has(id) or visited.get(id, 0) == 2:
		return false
	if visited.get(id, 0) == 1:
		return true
	visited[id] = 1
	var cycle := false
	for next in entries[id].successors:
		if _successor_cycle(next, entries, visited):
			cycle = true
	visited[id] = 2
	return cycle
