extends  Node

var buildings: Dictionary = {}
var next_id: int = 0

var blueprints: Dictionary = {}

signal building_created(building_id: int)
signal building_remowed(building_id: int)

func _ready() -> void:
	_register_default_blueprints()
	
func _process(delta: float) -> void:
	UpdateProduction(delta)
	
func UpdateProduction(delta: float) -> void:
	for b in buildings.values():
		var bp: Blueprint = GetBlueprint(b.blueprint_id)
		if bp == null:
			continue
		if bp.production_interval <= 0.0:
			continue
		if bp.outputs.is_empty():
			continue
		
		b.production_timer -= delta
		if b.production_timer > 0.0:
			continue
		
		# не хватает входа — ждем следующий тик (или сбрось таймер как хочешь)
		if not ResourcesManager.has_amounts(bp.inputs):
			b.production_timer = bp.production_interval
			continue
		
		ResourcesManager.spend(bp.inputs)
		for res in bp.outputs:
			ResourcesManager.add_amount(res, bp.outputs[res])
		
		b.production_timer = bp.production_interval
	
func _register_default_blueprints() -> void:
	# заглушка house 2x2: пол + стены по краю + дверь
	#var hut = Blueprint.new("house", "simple_hut", "dwelling")
	var hut = Blueprint.new("house", "simple_hut")
	hut.costs = {"wood_boards": 15}
	# floor
	hut.add_cell(Vector2i(1, 1), "floor")
	hut.add_cell(Vector2i(1, 2), "floor")
	hut.add_cell(Vector2i(2, 1), "floor")
	hut.add_cell(Vector2i(2, 2), "floor")
	# walls
	hut.add_cell(Vector2i(0, 0), "wall")
	hut.add_cell(Vector2i(0, 1), "wall")
	hut.add_cell(Vector2i(0, 2), "wall")
	hut.add_cell(Vector2i(0, 3), "wall")
	hut.add_cell(Vector2i(1, 0), "wall")
	hut.add_cell(Vector2i(1, 3), "wall")
	hut.add_cell(Vector2i(2, 0), "wall")
	hut.add_cell(Vector2i(2, 3), "wall")
	hut.add_cell(Vector2i(3, 0), "wall")
	hut.add_cell(Vector2i(3, 1), "wall")
	hut.add_cell(Vector2i(3, 2), "door")
	hut.add_cell(Vector2i(3, 3), "wall")
	
	# заглушка farm 2х2: 4 поля
	#var farm = Blueprint.new("farm", "simple_farm", "farmers")
	var farm = Blueprint.new("farm", "simple_farm")
	farm.costs = {"wood": 10}
	farm.production_interval = 60.0
	farm.outputs = {"food": 5}
	farm.inputs = {}
	farm.add_cell(Vector2i(0, 0), "field")
	farm.add_cell(Vector2i(0, 1), "field")
	farm.add_cell(Vector2i(1, 0), "field")
	farm.add_cell(Vector2i(1, 1), "field")
	
	# заглушка mill 3x4: стены по краю + дверь
	var mill = Blueprint.new("factory", "simple_mill")
	mill.costs = {"wood_boards": 10}
	mill.production_interval = 60.0
	mill.inputs = {"wood": 1}
	mill.outputs = {"wood_boards": 4}
	# fence
	mill.add_cell(Vector2i(0, 0), "fence")
	mill.add_cell(Vector2i(0, 1), "fence")
	mill.add_cell(Vector2i(0, 2), "fence")
	mill.add_cell(Vector2i(0, 3), "fence")
	mill.add_cell(Vector2i(1, 0), "fence")
	mill.add_cell(Vector2i(2, 0), "fence")
	mill.add_cell(Vector2i(2, 1), "fence")
	mill.add_cell(Vector2i(2, 2), "fence")
	mill.add_cell(Vector2i(2, 3), "fence")
	# flor
	mill.add_cell(Vector2i(1, 1), "floor")
	mill.add_cell(Vector2i(1, 2), "floor")
	
	mill.add_cell(Vector2i(1, 3), "door")
	
	# заглушка lumberjack_camp 3х3: пару заборчиков по краям
	var lumberjack_camp = Blueprint.new("extractor", "simple_lumberjack_camp")
	lumberjack_camp.costs = {"wood": 5}
	lumberjack_camp.production_interval = 60.0
	lumberjack_camp.inputs = {}
	lumberjack_camp.outputs = {"wood": 2}
	# wall
	lumberjack_camp.add_cell(Vector2i(0, 0), "wall")
	lumberjack_camp.add_cell(Vector2i(2, 2), "wall")
	# floor
	lumberjack_camp.add_cell(Vector2i(0, 1), "floor")
	lumberjack_camp.add_cell(Vector2i(0, 2), "floor")
	lumberjack_camp.add_cell(Vector2i(1, 0), "floor")
	lumberjack_camp.add_cell(Vector2i(1, 1), "floor")
	lumberjack_camp.add_cell(Vector2i(1, 2), "floor")
	lumberjack_camp.add_cell(Vector2i(2, 0), "floor")
	lumberjack_camp.add_cell(Vector2i(2, 1), "floor")
	
	blueprints[hut.id] = hut
	blueprints[farm.id] = farm
	blueprints[mill.id] = mill
	blueprints[lumberjack_camp.id] = lumberjack_camp
	
func GetBlueprint(blueprint_id: String) -> Blueprint:
	return blueprints.get(blueprint_id, null)

func CreateBuilding(blueprint_id: String, origin: Vector2i) -> int:
	var bp = GetBlueprint(blueprint_id)
	if bp == null:
		return -1
	
	var b = Building.new()
	b.id = next_id
	b.blueprint_id = blueprint_id
	b.origin = origin
	b.production_timer = bp.production_interval
	
	buildings[next_id] = b
	building_created.emit(next_id)
	next_id += 1
	return b.id

func GetBuilding(id: int) -> Building:
	return buildings.get(id, null)

func RemoveBuilding(id: int) -> void:
	if not buildings.has(id):
		return
	var b = buildings[id]
	var bp = GetBlueprint(b.blueprint_id)
	if bp:
		_mark_cells_occupied(b.blueprint_id, b.origin, false)
		ResourcesManager.wood += int(bp.cost_wood * 0.5)
	
	# render должен очистить тайлы, пока building ещё в словаре:
	building_remowed.emit(id)
	buildings.erase(id)

func GetBuildingAtTile(tile: Vector2i) -> Building:
	for b in buildings.values():
		var bp: Blueprint = GetBlueprint(b.blueprint_id)
		if bp == null:
			continue
		for cell in bp.cells:
			if b.origin + cell.offset == tile:
				return b
	return null

var selected_blueprint_id = "" # "" - ничего не выбрано
var bulldoze_mode: bool = false

func SetBulldozeMode(enabled: bool) -> void:
	bulldoze_mode = enabled
	if enabled:
		selected_blueprint_id = ""  # нельзя строить и сносить сразу
	selection_changed.emit(selected_blueprint_id)

func ToggleBulldozeMode() -> void:
	SetBulldozeMode(not bulldoze_mode)

signal selection_changed(blueprint_id: String)

func SelectBlueprint(blueprint_id: String) -> void:
	# повторный клик - снять выбор
	bulldoze_mode = false
	if selected_blueprint_id == blueprint_id:
		selected_blueprint_id = ""
	else:
		selected_blueprint_id = blueprint_id
	selection_changed.emit(selected_blueprint_id)
	
func ClearSelection() -> void:
	selected_blueprint_id = ""
	selection_changed.emit(selected_blueprint_id)
	
func IsSelected(blueprint_id: String) -> bool:
	return selected_blueprint_id == blueprint_id

func CanPlaceBuilding(blueprint_id: String, origin: Vector2i) -> bool:
	var bp = GetBlueprint(blueprint_id)
	if bp == null:
		return false
	
	for cell in bp.cells:
		var tile: Vector2i = origin + cell.offset
		var map_cell = TileDatabase.GetCell(tile)
		
		# нет клетки / за краем карты
		if map_cell == null:
			return false
		# биом не позволяет строить (вода, горы…)
		if not map_cell.can_have_builds:
			return false
		# уже что-то стоит
		if map_cell.have_builds:
			return false
		# на всякий случай — другой building
		if GetBuildingAtTile(tile) != null:
			return false
	
	return true
	
func TryPlaceBuilding(blueprint_id: String, origin: Vector2i) -> int:
	var bp = GetBlueprint(blueprint_id)
	if bp == null:
		return -1
	
	if not ResourcesManager.has_amounts(bp.costs):
		return -1
		
	if not CanPlaceBuilding(blueprint_id, origin):
		return -1
	
	var id = CreateBuilding(blueprint_id, origin)
	if id < 0:
		return -1
	
	ResourcesManager.spend(bp.costs)
	_mark_cells_occupied(blueprint_id, origin, true)
	return id

func _mark_cells_occupied(blueprint_id: String, origin: Vector2i, occupied: bool) -> void:
	var bp = GetBlueprint(blueprint_id)
	if bp == null:
		return
	for cell in bp.cells:
		var map_cell = TileDatabase.GetCell(origin + cell.offset)
		if map_cell == null:
			continue
		
		if occupied:
			if not map_cell.have_builds:
				map_cell.base_walk = map_cell.walk
				map_cell.base_walk_speed = map_cell.walk_speed
			map_cell.have_builds = true
			match cell.part_id:
				"wall":
					map_cell.walk = false
					map_cell.walk_speed = 0.0
					
					map_cell.build_type = blueprint_id
					map_cell.build_tile_type = "wall"
				"door":
					map_cell.walk = true
					# walk_speed можно не трогать
					
					map_cell.build_type = blueprint_id
					map_cell.build_tile_type = "door"
				"floor":
					map_cell.walk = true
					map_cell.walk_speed = 1.0
					
					map_cell.build_type = blueprint_id
					map_cell.build_tile_type = "floor"
				"field":
					map_cell.walk = true
					map_cell.walk_speed = 0.4
					
					map_cell.build_type = blueprint_id
					map_cell.build_tile_type = "field"
				"fence":
					map_cell.walk = true
					map_cell.walk_speed = 0.05
					
					map_cell.build_type = blueprint_id
					map_cell.build_tile_type = "fence"
		else:
			map_cell.have_builds = false
			map_cell.walk = map_cell.base_walk
			map_cell.walk_speed = map_cell.base_walk_speed

func _refund_costs(bp: Blueprint) -> void:
	for res in bp.costs:
		var half: int = int(bp.costs[res] * 0.5)
		if half > 0:
			ResourcesManager.add_amount(res, half)

func TryDemolishAt(tile: Vector2i) -> bool:
	var b = GetBuildingAtTile(tile)
	if b == null:
		return false
	
	var bp = GetBlueprint(b.blueprint_id)
	if bp == null:
		return false
	
	var origin = b.origin
	var blueprint_id = b.blueprint_id
	var id = b.id
	
	# 1) клетки карты обратно
	_mark_cells_occupied(blueprint_id, origin, false)
	
	# 2) возврат 50% (целочисленно)
	_refund_costs(bp)
	# если появятся cost_food — так же
	
	# 3) убрать из словаря + сигнал для render
	# сигнал лучше с данными для очистки тайлов:
	building_remowed.emit(id)
	# или пока оставить emit(id), но чистить слой ДО erase — см. ниже
	
	buildings.erase(id)
	return true
