extends Node

var food: int = 10
var wood: int = 40
var wood_boards: int = 20
var stone: int = 10
var iron_ore: int = 0
var gold_ore: int = 0

func get_amount(res: String) -> int:
	return get(res) if get(res) != null else 0

func add_amount(res: String, delta: int) -> void:
	if get(res) == null:
		push_warning("Unknown resource: " + res)
		return
	set(res, get(res) + delta)

func has_amounts(costs: Dictionary) -> bool:
	for res in costs:
		if get_amount(res) < costs[res]:
			return false
	return true

func spend(costs: Dictionary) -> bool:
	if not has_amounts(costs):
		return false
	for res in costs:
		add_amount(res, -costs[res])
	return true
