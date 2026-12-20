extends Node

var region_info_mode: bool = false
var citizen_info_mode: bool = false

@onready var map: Node2D = get_tree().root.find_child("MapGenerator", true, false)

func _input(event: InputEvent) -> void:
	if not region_info_mode and not citizen_info_mode:
		return
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		return
	
	var console = get_tree().root.find_child("ConsoleUI", true, false)
	if console == null or not console.visible:
		return
	
	if map == null:
		map = get_tree().root.find_child("MapGenerator", true, false)
	if map == null:
		return
	
	var tilemap: TileMapLayer = map.get_node_or_null("TileMapLayer")
	if tilemap == null:
		return
	
	var tile_pos: Vector2i = tilemap.local_to_map(map.get_global_mouse_position())
	
	if region_info_mode:
		_print_region_info(tile_pos)
	if citizen_info_mode:
		_print_citizen_info(tile_pos)

func _print_region_info(tile_pos: Vector2i) -> void:
	# границы — через TileDatabase, чтобы не тянуть MapWidth из генератора
	var cell: CellData = TileDatabase.GetCell(tile_pos)
	if cell == null:
		return
	
	var plant := cell.plant_type if cell.have_plant else "none"
	var ore := cell.ore_type if cell.have_ore else "none"
	var ore_amt := cell.ore_amount if cell.have_ore else 0
	var build := cell.build_type if cell.have_builds else "none"
	var build_tile := cell.build_tile_type if cell.have_builds else "none"
	
	Console.add_message(
"
==========REGION INFO==========
Position: {0}:
	__________
	Biom type: {1}
		Can walk: {2}
		- Walk speed: {3}
		Can swim: {4}
		- Swim speed: {5}
		Fertility: {6}
		- Have plant: {7}
		- Plant type: {8}
		Have ores: {9}
		- Ore type: {10}
		- Ore amount: {11}
		Can have builds: {12}
		- Have build: {13}
		- Build type: {14}
		- Build tile type: {15}
	__________
==========REGION INFO=========="
.format([
tile_pos,
cell.name,
cell.walk, cell.walk_speed,
cell.swim, cell.swim_speed,
cell.fertility, cell.have_plant, plant,
cell.have_ore, ore, ore_amt,
cell.can_have_builds, cell.have_builds, build, build_tile
]))

func _print_citizen_info(tile_pos: Vector2i) -> void:
	var citizen = PopManager.find_citizen_at_tile(tile_pos)
	if citizen == null:
		return
	Console.add_message(
"
==========CITIZEN INFO==========
Citizen id {0}:
Citizen Gender: {1}
	Citizen Name: {2}
Position: {3}
Health: {4}
Hunger: {5}
==========CITIZEN INFO=========="
.format([
citizen.id,
citizen.gender, citizen.name,
citizen.position,
citizen.health,
citizen.hunger
]))
