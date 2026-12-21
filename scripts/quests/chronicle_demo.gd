class_name ValChronicleDemo
extends RefCounted

const CATALOG := preload("res://resources/quests/chronicle_demo.tres")
const FILE := "user://chronicle_demo.cfg"

static func create() -> ValQuestState:
	var state := ValQuestState.new(CATALOG)
	state.enforce_context = false
	var completed := ["unfamiliar", "promise", "steel", "first_trade", "bramble_story"]
	var active := ["greenfold_whispers", "first_shrine", "timberline", "goods", "purpose",
		"momentum", "roots", "fortune", "tools", "trinket_story", "sprig_story",
		"adventurer_sample", "explorer_sample", "glimmer_story", "cinder_story"]
	var waiting := ["waiting_voice", "warrior_trial", "ground", "village", "reputation", "treasure_keep"]
	for id in completed + active + waiting:
		state.discover(id)
	for id in completed:
		state.activate(id)
		for objective in state.known_objectives(id):
			state.advance(id, objective.id, objective.target)
		state.complete(id)
	for id in active:
		state.activate(id)
	state.advance("greenfold_whispers", "step_1")
	state.advance("greenfold_whispers", "step_2", 4)
	state.advance("tools", "step_1", 4)
	state.track_quest("greenfold_whispers")
	state.context.class_id = "warrior"
	state.enforce_context = true
	return state

static func preferences() -> Dictionary:
	return {"expanded": {"c:main": true, "c:side": true, "c:class": true,
		"l:mother": true, "l:alder": true, "l:warrior": true},
		"selected": "q:greenfold_whispers", "filter": 0, "scroll": 0}
