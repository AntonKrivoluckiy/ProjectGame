class_name Blueprint
extends RefCounted

var id: String = ""
var name: String = ""
#var building_type_id: String = "dwelling"
var cells: Array[BlueprintCell] = []

var cost_wood: int = 0
var cost_wood_boards: int = 0

var production_timer: float = 0.0 

var produces_food: int = 0 # 0 - ничего
var produce_wood: int = 0
var produce_wood_boards: int = 0

var intake_wood: int = 0

func _init(p_id: String = "", p_name: String = "", p_type: String = "dwelling") -> void:
	id = p_id
	name = p_name
	#building_type_id = p_type
	
func add_cell(offset: Vector2i, part_id: String, layer: int = 0) -> void:
	cells.append(BlueprintCell.new(offset, part_id, layer))
	
func get_world_cells(origin: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in cells:
		result.append(origin + cell.offset)
	return result
