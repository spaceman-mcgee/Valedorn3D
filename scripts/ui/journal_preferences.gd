class_name ValJournalPreferences
extends RefCounted

static func sanitize(value: Variant, state: ValQuestState, discoveries: Dictionary) -> Dictionary:
	if not value is Dictionary:
		return {}
	var result := {"expanded": {}, "selected": "", "filter": 0, "scroll": 0}
	var expanded: Variant = value.get("expanded")
	if expanded is Dictionary:
		for key in expanded:
			if key is String and expanded[key] is bool and ((key.begins_with("c:") and state.categories.has(key.substr(2))) \
					or (key.begins_with("l:") and state.discovered_lines.has(key.substr(2)))):
				result.expanded[key] = expanded[key]
	var selected: Variant = value.get("selected")
	if selected is String and ((selected.begins_with("q:") and state.progress.has(selected.substr(2))) \
			or (selected.begins_with("l:") and state.discovered_lines.has(selected.substr(2))) \
			or (selected.begins_with("d:") and discoveries.has(selected.substr(2)))):
		result.selected = selected
	if value.get("filter") is int:
		result.filter = clampi(value.filter, 0, 3)
	if value.get("scroll") is int:
		result.scroll = maxi(0, value.scroll)
	if value.get("search") is String:
		result.search = value.search.left(120)
	return result
