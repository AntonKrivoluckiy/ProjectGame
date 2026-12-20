extends CanvasLayer

@onready var food_layer: Label = $ResourcesUI/FoodUI
@onready var wood_layer: Label = $ResourcesUI/WoodUI
@onready var woodboards_layer: Label = $ResourcesUI/WoodBoardsUI
@onready var stone_layer: Label = $ResourcesUI/StoneUI
@onready var ironore_layer: Label = $ResourcesUI/IronOreUI
@onready var goldore_layer: Label = $ResourcesUI/GoldOreUI

func _process(delta: float) -> void:
	var food_value = ResourcesManager.food
	var wood_value = ResourcesManager.wood
	var woodboards_value = ResourcesManager.wood_boards
	var stone_value = ResourcesManager.stone
	var ironore_value = ResourcesManager.iron_ore
	var goldore_value = ResourcesManager.gold_ore
	
	food_layer.text = "Food: %.0f" % food_value
	wood_layer.text = "Wood: %.0f" % wood_value
	woodboards_layer.text = "Wood boards: %.0f" % woodboards_value
	stone_layer.text = "Stone: %.0f" % stone_value
	ironore_layer.text = "Iron ore: %.0f" % ironore_value
	goldore_layer.text = "Gold ore: %.0f" % goldore_value
