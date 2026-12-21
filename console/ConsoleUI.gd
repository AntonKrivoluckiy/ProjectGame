extends Panel

@onready var history_label: RichTextLabel = $HistoryLabel
@onready var command_line: LineEdit = $CommandLine

var command_history: Array[String] = []
var history_index: int = -1

func _ready() -> void:
	visible = false
	command_line.text_submitted.connect(_on_command_submitted)
	add_message("Console ready. Type 'hello game' or 'help'")

func _on_command_submitted(command: String) -> void:
	if command.strip_edges() == "":
		return
		
	command_history.append(command)
	history_index = -1
	add_message("> " + command)
	execute_command(command)
	command_line.text = ""
	await get_tree().process_frame
	command_line.grab_focus()
	
func execute_command(command: String) -> void:
	var cam_pos = TileDatabase.CameraPosition()
	
	var parts = command.split(" ", false)
	if parts.is_empty():
		return
	
	var cmd = parts[0].to_lower()
	
	var inspect = get_tree().root.find_child("MapInspect", true, false)
	
	var speed_mode = false
	
	match cmd:
		#HELP
		"/help":
			add_message(
"List of commands:
- console - Work with console
	/hello game - hello gamer!
	/clear - Clear console
	/close - Close console
- region - Region DEBUG
	/region_info - Displaying information about the region
- spawn - Spawn entity 
	/spawn citizen - Spawn a citizen
- kill - Kill entity
	/kill citizens <num> - Kill <num> of citizens
- entity info - Entity DEBUG
	/citizen_info - Displaying information abouut the citizen
- add - add resources
	/add food <num> - Add <num> of food
	/add wood <num> - Add <num> of wood
	/add wood_boards <num> - Add <num> of wood boards
	/add stone <num> - Add <num> of stone
	/add iron_ore <num> - Add <num> of iron ore
	/add gold_ore <num> - Add <num> of iron ore
- del - delete resources
	/del food <num> - Delete <num> of food
	/del wood <num> - Delete <num> of wood
	/del wood_boards <num> - Delete <num> of wood boards
	/del stone <num> - Delete <num> of stone
	/del iron_ore <num> - Delete <num> of iron ore
	/del gold_ore <num> - Delete <num> of iron ore
- game - command in game
	/speed_mode - game speed x10
	/extra_speed - game speed x120"
		)
		
		#CONSOLE
		"/hello":
			if parts.size() > 1 and parts[1] == "game":
				add_message("Hello gamer!")
			else:
				add_message("Usage: /hello game")
		"/clear":
			history_label.clear()
		"/close":
			visible = false
			command_line.release_focus()
		
		# REGION
		"/region_info":
			inspect.region_info_mode = not inspect.region_info_mode
			inspect.citizen_info_mode = false
			if inspect.region_info_mode:
				add_message("Region info mode ON. Klick a tile to get info")
			else:
				add_message("Region info mode OFF")
		
		# SPAWN
		"/spawn":
			if parts.size() > 1 and parts[1] == "citizen":
				var spawn_value = 1
				if parts.size() > 2 and parts[2].is_valid_int():
					spawn_value = int(parts[2])
				
				for i in spawn_value:
					var cit_pos = Vector2i(cam_pos.x + randi() % 4, cam_pos.y + randi() % 4)
					var citizen_name = PopManager.GenerateRandomName()
					PopManager.CreateSitizen(
						citizen_name["name"],
						citizen_name["gender"],
						cit_pos
					)
					add_message("Citizen spawn on " + str(cit_pos))
			else:
				add_message("Try Usage: /spawn citizen")
				
		# KILL
		"/kill":
			if parts.size() > 1 and parts[1] == "citizens":
				if parts.size() > 2 and parts[2].is_valid_int():
					var count_to_kill = int(parts[2])
					
					var alive_ids: Array[int] = []
					for id in PopManager.Citizens:
						if PopManager.Citizens[id].is_alive:
							alive_ids.append(id)
							
					var actualy_kill = min(count_to_kill, alive_ids.size())
					
					for i in range(actualy_kill):
						PopManager.MarcCitizenDead(alive_ids[i])
					
					add_message(str(actualy_kill) + " citizens was killed")
			else:
				add_message("Try Ussage: /kill citizens <num>")
				
		# ENTITY INFO
		"/citizen_info":
			inspect.region_info_mode = false
			inspect.citizen_info_mode = not inspect.citizen_info_mode
			if inspect.citizen_info_mode:
				add_message("Citizen info on. Klick a citizen to get info")
			else:
				add_message("Citizen info mode off")
		
		# ADD RESOURCES
		"/add":
			if parts.size() > 1:
				if parts[1] == "food" and parts[2].is_valid_int():
					var add = int(parts[2])
					ResourcesManager.food += add
					add_message("add " + str(add) + " food")
				elif parts[1] == "wood" and parts[2].is_valid_int():
					var add = int(parts[2])
					ResourcesManager.wood += add
					add_message("add " + str(add) + " wood")
				elif parts[1] == "wood_boards" and parts[2].is_valid_int():
					var add = int(parts[2])
					ResourcesManager.wood_boards += add
					add_message("add " + str(add) + " wood boards")
				elif parts[1] == "stone" and parts[2].is_valid_int():
					var add = int(parts[2])
					ResourcesManager.stone += add
					add_message("add " + str(add) + " stone")
				elif parts[1] == "iron_ore" and parts[2].is_valid_int():
					var add = int(parts[2])
					ResourcesManager.iron_ore += add
					add_message("add " + str(add) + " iron ore")
				elif parts[1] == "gold_ore" and parts[2].is_valid_int():
					var add = int(parts[2])
					ResourcesManager.gold_ore += add
					add_message("add " + str(add) + " gold ore")
				
				else:
					add_message("Try Ussage: /add [food, wood, wood_boards, stone, iron_ore, gold_ore] <num>")
		
		# DEL RESOURCES
		"/del":
			if parts.size() > 1:
				if parts[1] == "food" and parts[2].is_valid_int():
					var del = int(parts[2])
					if del == -1:
						ResourcesManager.food = 0
						add_message("Deleted all food")
					else:
						ResourcesManager.food = max(0, ResourcesManager.food - del)
						add_message("Deleted " + str(del) + " food")
				elif parts[1] == "wood" and parts[2].is_valid_int():
					var del = int(parts[2])
					if del == -1:
						ResourcesManager.wood = 0
						add_message("Deleted all wood")
					else:
						ResourcesManager.wood = max(0, ResourcesManager.wood - del)
						add_message("Deleted " + str(del) + " wood")
				elif parts[1] == "wood_boards" and parts[2].is_valid_int():
					var del = int(parts[2])
					if del == -1:
						ResourcesManager.wood_boards = 0
						add_message("Deleted all wood boards")
					else:
						ResourcesManager.wood_boards = max(0, ResourcesManager.wood_boards - del)
						add_message("Deleted " + str(del) + " wood boards")
				elif parts[1] == "stone" and parts[2].is_valid_int():
					var del = int(parts[2])
					if del == -1:
						ResourcesManager.stone = 0
						add_message("Deleted all stone")
					else:
						ResourcesManager.stone = max(0, ResourcesManager.stone - del)
						add_message("Deleted " + str(del) + " stone")
				elif parts[1] == "iron_ore" and parts[2].is_valid_int():
					var del = int(parts[2])
					if del == -1:
						ResourcesManager.iron_ore = 0
						add_message("Deleted all iron_ore")
					else:
						ResourcesManager.iron_ore = max(0, ResourcesManager.iron_ore - del)
						add_message("Deleted " + str(del) + " iron ore")
				elif parts[1] == "gold_ore" and parts[2].is_valid_int():
					var del = int(parts[2])
					if del == -1:
						ResourcesManager.gold_ore = 0
						add_message("Deleted all gold ore")
					else:
						ResourcesManager.gold_ore = max(0, ResourcesManager.gold_ore - del)
						add_message("Deleted " + str(del) + " gold ore")
				
				else:
					add_message("Try Ussage: /del [food, wood, wood_boards, stone, iron_ore, gold_ore] <num>")
		
		# GAME SPEED
		"/speed_mode":
			TimeManager.set_speed(10.0)
		"/extra_speed":
			TimeManager.set_speed(120.0)
		
		_:
			add_message("Unknown kommand: " + cmd + ". Ussage /help")

func add_message(text: String) -> void:
	history_label.append_text(text + "\n")
	await get_tree().process_frame
	history_label.scroll_to_line(history_label.get_line_count() - 1)
