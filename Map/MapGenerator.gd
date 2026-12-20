extends Node2D

# --- размер карты ---
var MapWidth: int = 1024
var MapHeight: int = 1024
var TileSize: int = 16

# --- форма острова ---
var island_radius: float = 0.97   # меньше = меньше остров
var edge_width: float = 0.14     # ширина «мягкого» берега
var peak_strength: float = 0.42  # сила центральной горы
var peak_radius: float = 0.22    # радиус конуса горы (доля карты)
var peak_offset_max: float = 0.08 # гора не ровно в центре (доля карты)

# --- частоты шумов ---
var height_frequency: float = 0.0028
var moisture_frequency: float = 0.0035
var temperature_frequency: float = 0.0030

# --- пороги высоты (0…1) ---
var H_DEEPWATER: float = 0.22
var H_WATER: float = 0.30
var H_SANDWATER: float = 0.36
var H_BEACH: float = 0.40
var H_LAND_MAX: float = 0.68   # до этого — равнина/лес
var H_HILLS: float = 0.78
var H_MOUNTAIN: float = 0.88
# выше H_MOUNTAIN → Snowmountain

# --- пороги влажности на равнине ---
var M_FIELD: float = 0.35
var M_SMALFOREST: float = 0.55
var M_FOREST: float = 0.75
# выше → Bigforest

# --- холод ---
var T_COLD: float = 0.38

@onready var tilemap: TileMapLayer = $TileMapLayer
@onready var camera: Camera2D = $Camera2D

var tile_data: Dictionary = {}
var world_seed: int = 0  # 0 = случайный при каждой генерации

func _ready() -> void:
	GenerateRegionMap()

func GenerateRegionMap() -> void:
	tile_data.clear()
	tilemap.clear()
	
	# --- настройки из меню ---
	world_seed = MapGenSettings.world_seed
	var height_bias: float = (MapGenSettings.height_level - 0.5) * 0.35
	# 0% → -0.175, 50% → 0, 75% → +0.0875
	var moisture_bias: float = (MapGenSettings.humidity_level - 0.5) * 0.4
	
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	# пока так, чтобы карта всегда была одинаковой
	#if world_seed == 0: 
		#world_seed = rng.randi()
	
	var noise_h := _make_noise(world_seed, height_frequency)
	var noise_m := _make_noise(world_seed + 1, moisture_frequency)
	var noise_t := _make_noise(world_seed + 2, temperature_frequency)
	
	# гора чуть смещена от центра
	var peak_ox: float = (rng.randf() * 2.0 - 1.0) * peak_offset_max
	var peak_oy: float = (rng.randf() * 2.0 - 1.0) * peak_offset_max
	
	var cx: float = MapWidth * 0.5
	var cy: float = MapHeight * 0.5
	
	for x in range(MapWidth):
		for y in range(MapHeight):
			var tile_pos := Vector2i(x, y)
			
			# --- маска острова (0 на краю, 1 в центре) ---
			var dx: float = (x - cx) / cx
			var dy: float = (y - cy) / cy
			var dist: float = sqrt(dx * dx + dy * dy)
			var island: float = 1.0 - _smoothstep(island_radius - edge_width, island_radius, dist)
			
			# --- шумы 0…1 ---
			var h_noise: float = (noise_h.get_noise_2d(x, y) + 1.0) * 0.5
			var moisture: float = (noise_m.get_noise_2d(x, y) + 1.0) * 0.5
			var temperature: float = (noise_t.get_noise_2d(x, y) + 1.0) * 0.5
			
			# высота: шум * маска острова
			var height: float = h_noise * island
			
			# центральная гора / «вулкан»
			var pdx: float = dx - peak_ox
			var pdy: float = dy - peak_oy
			var pdist: float = sqrt(pdx * pdx + pdy * pdy)
			if pdist < peak_radius and island > 0.05:
				var t: float = 1.0 - (pdist / peak_radius)
				height = minf(height + t * t * peak_strength * island, 1.0)
			
			height = clampf(height + height_bias * island, 0.0, 1.0)
			moisture = clampf(moisture + moisture_bias, 0.0, 1.0)
			
			var cell_type: int = _pick_biome(height, moisture, temperature)
			var atlas: Vector2i = _atlas_for_type(cell_type)
			
			tilemap.set_cell(tile_pos, 0, atlas)
			tile_data[tile_pos] = TileDatabase.CreateCellData(cell_type)
	
	TileDatabase.SetMapData(tile_data, MapWidth, MapHeight)
	GeneratePlants()
	GenerateOres()
	camera.update_bounds(MapWidth, MapHeight, TileSize)

func _make_noise(seed_value: int, frequency: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = seed_value
	n.frequency = frequency
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 4
	n.fractal_gain = 0.5
	n.fractal_lacunarity = 2.0
	return n

func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	if edge1 <= edge0:
		return 0.0 if x < edge0 else 1.0
	var t: float = clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func _pick_biome(height: float, moisture: float, temperature: float) -> int:
	# вода и берег
	if height < H_DEEPWATER:
		return TileDatabase.TileType.Deepwater
	if height < H_WATER:
		return TileDatabase.TileType.Water
	if height < H_SANDWATER:
		return TileDatabase.TileType.Sandwater
	if height < H_BEACH:
		return TileDatabase.TileType.Beach
	
	# равнины / леса / «холодные равнины»
	if height < H_LAND_MAX:
		# холодно и не слишком влажно → холодная равнина (пока тот же Field)
		if temperature < T_COLD and moisture < 0.55:
			return TileDatabase.TileType.Field
		if moisture < M_FIELD:
			return TileDatabase.TileType.Field
		if moisture < M_SMALFOREST:
			return TileDatabase.TileType.Smalforest
		if moisture < M_FOREST:
			return TileDatabase.TileType.Forest
		return TileDatabase.TileType.Bigforest
	
	# возвышенности
	if height < H_HILLS:
		return TileDatabase.TileType.Hills
	if height < H_MOUNTAIN:
		return TileDatabase.TileType.Mountain
	return TileDatabase.TileType.Snowmountain

func _atlas_for_type(cell_type: int) -> Vector2i:
	match cell_type:
		TileDatabase.TileType.Deepwater:
			return Vector2i(10, 0)
		TileDatabase.TileType.Water:
			return Vector2i(9, 0)
		TileDatabase.TileType.Sandwater:
			return Vector2i(8, 0)
		TileDatabase.TileType.Beach:
			return Vector2i(7, 0)
		TileDatabase.TileType.Field:
			return Vector2i(6, 0)
		TileDatabase.TileType.Smalforest:
			return Vector2i(5, 0)
		TileDatabase.TileType.Forest:
			return Vector2i(4, 0)
		TileDatabase.TileType.Bigforest:
			return Vector2i(3, 0)
		TileDatabase.TileType.Hills:
			return Vector2i(2, 0)
		TileDatabase.TileType.Mountain:
			return Vector2i(1, 0)
		TileDatabase.TileType.Snowmountain:
			return Vector2i(0, 0)
		_:
			return Vector2i(6, 0)

var region_info_mode = false
var citizen_info_mode = false

func _is_pointer_over_blocking_ui() -> bool:
	var hovered = get_viewport().gui_get_hovered_control()
	if hovered == null:
		return false
	# клики по консоли для info-режимов разрешаем «сквозь» логику карты
	# блокируем только меню построек и т.п.
	if hovered is LineEdit:
		return true  # печатаем в консоль — карту не трогаем
	var build_menu = get_tree().root.find_child("BuildMenuUI", true, false)
	if build_menu and build_menu.is_ancestor_of(hovered):
		return true
	return false

const PLANT_SCENE := preload("res://scenes/Plants.tscn")
const TILE := 16.0

# шансы за одну клетку (подкручивай)
const CHANCE := {
	# biome → { grass, bush, tree }
	TileDatabase.TileType.Field:      {"grass": 0.04, "bush": 0.008, "tree": 0.001},
	TileDatabase.TileType.Smalforest: {"grass": 0.03, "bush": 0.02,  "tree": 0.015},
	TileDatabase.TileType.Forest:     {"grass": 0.02, "bush": 0.03,  "tree": 0.04},
	TileDatabase.TileType.Bigforest:  {"grass": 0.01, "bush": 0.04,  "tree": 0.07},
	TileDatabase.TileType.Hills:      {"grass": 0.02, "bush": 0.01,  "tree": 0.008},
}

@onready var plants_root: Node2D = $PlantsRoot  # создай ноду

func GeneratePlants() -> void:
	# очистить старые (если перегенерация)
	for c in plants_root.get_children():
		c.queue_free()
	
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 99  # стабильно от seed карты
	
	# тот же moisture-шум, что у биомов
	var noise_m := _make_noise(world_seed + 1, moisture_frequency)
	var moisture_bias: float = (MapGenSettings.humidity_level - 0.5) * 0.4
	
	const MIN_FERTILITY_GRASS := 0.3
	const MIN_FERTILITY_BUSH := 0.4
	const MIN_FERTILITY_TREE := 0.5
	
	var count := 0
	for x in range(MapWidth):
		for y in range(MapHeight):
			var pos := Vector2i(x, y)
			var cell: CellData = tile_data.get(pos)
			if cell == null:
				continue
			if not CHANCE.has(cell.tile_type):
				continue
			if cell.have_builds:
				continue
			
			var moisture: float = (noise_m.get_noise_2d(x, y) + 1.0) * 0.5
			moisture = clampf(moisture + moisture_bias, 0.0, 1.0)
			
			# влажность усиливает кусты/деревья, чуть ослабляет «голую» траву
			var mult_tree: float = lerpf(0.4, 1.6, moisture)
			var mult_bush: float = lerpf(0.5, 1.4, moisture)
			var mult_grass: float = lerpf(1.2, 0.7, moisture)
			
			var chances: Dictionary = CHANCE[cell.tile_type]
			var roll := rng.randf()
			
			# один тип на клетку: приоритет дерево → куст → трава
			var kind := ""
			if roll < chances["tree"] * mult_tree:
				kind = "tree"
			elif roll < chances["tree"] * mult_tree + chances["bush"] * mult_bush:
				kind = "bush"
			elif roll < chances["tree"] * mult_tree + chances["bush"] * mult_bush + chances["grass"] * mult_grass:
				kind = "grass"
			else:
				continue
			
			if kind == "tree" and cell.fertility < MIN_FERTILITY_TREE:
				continue
			if kind == "bush" and cell.fertility < MIN_FERTILITY_BUSH:
				continue
			if kind == "grass" and cell.fertility < MIN_FERTILITY_GRASS:
				continue
			
			_spawn_plant(pos, kind, rng)
			_apply_plant_to_cell(pos, kind)
			count += 1
	
	print("Plants spawned: ", count)

func _spawn_plant(tile: Vector2i, kind: String, rng: RandomNumberGenerator) -> void:
	var inst := PLANT_SCENE.instantiate()
	plants_root.add_child(inst)
	# центр тайла + лёгкий разброс
	var jitter := Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4))
	inst.position = Vector2(tile) * TILE + Vector2(TILE * 0.5, TILE * 0.5) + jitter
	
	var trees: AnimatedSprite2D = inst.get_node("TreesTexture")
	var plants: AnimatedSprite2D = inst.get_node("PlantsTexture")
	
	match kind:
		"tree":
			plants.visible = false
			trees.visible = true
			var anims := ["Oak_1", "Oak_2", "Maple_1"]
			trees.play(anims[rng.randi() % anims.size()])
		"bush":
			trees.visible = false
			plants.visible = true
			plants.play(["Bush_1", "Bush_2"][rng.randi() % 2])
		"grass":
			trees.visible = false
			plants.visible = true
			plants.play(["Grass_1", "Grass_2"][rng.randi() % 2])

func _apply_plant_to_cell(tile: Vector2i, kind: String) -> void:
	var cell: CellData = tile_data.get(tile)
	if cell == null:
		return
	
	match kind:
		"tree":
			# скорость -0.1, строить нельзя
			cell.walk_speed = maxf(cell.walk_speed - 0.1, 0.05)
			cell.can_have_builds = false
			# чтобы снос здания / логика base_* не вернула «можно строить» зря —
			# дерево остаётся, пока не срубите (позже)
			cell.have_plant = true
			cell.plant_type = kind
		"bush":
			cell.walk_speed = maxf(cell.walk_speed - 0.1, 0.05)
			# can_have_builds не трогаем
			cell.have_plant = true
			cell.plant_type = kind
		"grass":
			cell.have_plant = true
			cell.plant_type = kind
			  # ни на что не влияет


const ORE_SCENE := preload("res://scenes/Ores.tscn")
var BASE_ORE_AMOUNT = MapGenSettings.wealth

# шансы за клетку по биому
const ORE_CHANCE := {
	TileDatabase.TileType.Hills: {
		"stone": 0.012,   # было ~0.06
		"iron":  0.001,
		"gold":  0.0003,
	},
	TileDatabase.TileType.Mountain: {
		"stone": 0.008,
		"iron":  0.004,   # было ~0.025
		"gold":  0.0012,
	},
	TileDatabase.TileType.Snowmountain: {
		"stone": 0.0006,
		"iron":  0.0003,
		"gold":  0.001,  # золото чуть чаще на самых высоких пиках
	},
}

@onready var ores_root: Node2D = $OresRoot  # создай ноду рядом с PlantsRoot

const MIN_ORE_DISTANCE := 30

func GenerateOres() -> void:
	for c in ores_root.get_children():
		c.queue_free()
	
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 77
	
	var placed: Array[Vector2i] = []  # тайлы уже с рудой
	var count := 0
	
	for x in range(MapWidth):
		for y in range(MapHeight):
			var pos := Vector2i(x, y)
			var cell: CellData = tile_data.get(pos)
			if cell == null:
				continue
			if not ORE_CHANCE.has(cell.tile_type):
				continue
			if cell.have_plant and cell.plant_type == "tree":
				continue
			
			# --- минимум 30 клеток от любой другой жилы ---
			if _too_close_to_ore(pos, placed, MIN_ORE_DISTANCE):
				continue
			
			var chances: Dictionary = ORE_CHANCE[cell.tile_type]
			var roll := rng.randf()
			
			var kind := ""
			var acc := 0.0
			for ore_name in ["gold", "iron", "stone"]:
				acc += chances.get(ore_name, 0.0)
				if roll < acc:
					kind = ore_name
					break
			if kind == "":
				continue
			
			_spawn_ore(pos, kind, rng)
			_apply_ore_to_cell(pos, kind, rng)
			placed.append(pos)
			count += 1
	
	print("Ores spawned: ", count)

func _too_close_to_ore(pos: Vector2i, placed: Array[Vector2i], min_dist: int) -> bool:
	var min_d2 := min_dist * min_dist  # сравниваем квадраты, без sqrt
	for other in placed:
		var dx := pos.x - other.x
		var dy := pos.y - other.y
		if dx * dx + dy * dy < min_d2:
			return true
	return false

func _spawn_ore(tile: Vector2i, kind: String, rng: RandomNumberGenerator) -> void:
	var inst := ORE_SCENE.instantiate()
	ores_root.add_child(inst)
	var jitter := Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3))
	inst.position = Vector2(tile) * TILE + Vector2(TILE * 0.5, TILE * 0.5) + jitter
	
	var sprite: AnimatedSprite2D = inst.get_node("OreTexture")
	match kind:
		"stone":
			sprite.play("Stone")
		"iron":
			sprite.play("Iron")
		"gold":
			sprite.play("Gold")

func _apply_ore_to_cell(tile: Vector2i, kind: String, rng: RandomNumberGenerator) -> void:
	var cell: CellData = tile_data.get(tile)
	if cell == null:
		return
	cell.have_ore = true
	cell.ore_type = kind
	cell.can_have_builds = false
	# небольшое колебание богатства ±20%
	var factor := rng.randf_range(0.8, 1.2)
	cell.ore_amount = int(BASE_ORE_AMOUNT * factor)

#
func _input(event: InputEvent):
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		return
	
	var console = get_tree().root.find_child("ConsoleUI", true, false)
	var mouse_pos = get_global_mouse_position()
	var tile_pos = tilemap.local_to_map(mouse_pos)
	
	# Bulldoze
	if BuildManager.bulldoze_mode:
		if console and console.visible:
			pass
		elif _is_pointer_over_blocking_ui():
			return
		else:
			BuildManager.TryDemolishAt(tile_pos)  # или RemoveBuilding через GetBuildingAtTile
			return
	
	# Building
	if BuildManager.selected_blueprint_id != "":
		if console and console.visible:
			pass  # не строим, но не return — ниже может быть info
		elif _is_pointer_over_blocking_ui():
			return
		else:
			BuildManager.TryPlaceBuilding(BuildManager.selected_blueprint_id, tile_pos)
			return
	
	# Console
	if console and not console.visible:
		return
	
	#Region info
	if region_info_mode:
		# Проверяем, что координаты в пределах карты
		if tile_pos.x >= 0 and tile_pos.x < MapHeight and tile_pos.y >= 0 and tile_pos.y < MapWidth:
			var region_info = tile_data[tile_pos]
			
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
		Can have builds: {9}
		- Have build: {10}
		- Build type: {11}
		- Build tile type: {12}
	__________
==========REGION INFO=========="
.format([tile_pos, region_info.name, region_info.walk, region_info.walk_speed, region_info.swim, region_info.swim_speed, 
region_info.fertility, region_info.have_plant, region_info.plant_type, region_info.can_have_builds, region_info.have_builds,
region_info.build_type, region_info.build_tile_type]))
		
	#Citizen info
	if citizen_info_mode:
		var citizen = PopManager.find_citizen_at_tile(tile_pos)
		if citizen:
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
.format([citizen.id, citizen.gender, citizen.name, citizen.position, citizen.health, citizen.hunger]))
