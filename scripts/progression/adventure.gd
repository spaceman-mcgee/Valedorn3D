class_name ValAdventureProgress3D
extends RefCounted

const RULES := preload("res://resources/progression/early_game.tres")
const DISCOVERY_XP := 14
var level := 1
var experience := 0

func required() -> int:
	return RULES.xp_required(level)

func gain(amount: int) -> void:
	experience += maxi(0, amount)
	while level < int(RULES.ranks[0].cap) and experience >= required():
		experience -= required()
		level += 1
	experience = mini(experience, required() * RULES.bank_levels)

func load_values(data: Dictionary) -> void:
	level = clampi(data.get("level", 1), 1, RULES.ranks[0].cap)
	experience = clampi(data.get("experience", 0), 0, required() * RULES.bank_levels)
