extends Node
class_name RoomGenerator

# Generation parameters
@export var target_room_count: int = 12
@export var max_room_count: int = 18
@export var branching_probability: float = 0.3
@export var room_size: Vector2i = Vector2i(1, 1)  # Grid units per room

# Special room placement rules
@export var min_distance_to_boss: int = 6
@export var shop_distance_range: Vector2i = Vector2i(3, 8)
@export var treasure_distance_range: Vector2i = Vector2i(2, 6)

# Room templates
var room_templates: Dictionary = {}

# Generation state
var rng: RandomNumberGenerator
var generated_rooms: Dictionary = {}  # grid_pos -> RoomConfig
var room_graph: Dictionary = {}  # room_id -> Array[connected_room_ids]

func _ready():
	# Initialize room templates
	load_room_templates()

func load_room_templates():
	"""Load available room template scenes"""
	room_templates = {
		"combat": preload("res://room.tscn"),
		"combat_2": preload("res://room_2.tscn"),
		"start": preload("res://room.tscn"),
		"boss": preload("res://room.tscn"),
		"shop": preload("res://room.tscn"),
		"treasure": preload("res://room.tscn")
	}
	print("RoomGenerator: Loaded ", room_templates.size(), " room templates")

func generate_floor(seed_value: int = 0) -> Dictionary:
	"""Generate a complete floor layout"""
	print("RoomGenerator: Generating floor with seed: ", seed_value)
	
	# Initialize RNG
	rng = RandomNumberGenerator.new()
	rng.seed = seed_value
	
	# Clear previous generation
	generated_rooms.clear()
	room_graph.clear()
	
	# Generate room layout
	generate_room_layout()
	
	# Assign special rooms
	assign_special_rooms()
	
	# Connect doors between adjacent rooms
	connect_room_doors()
	
	print("RoomGenerator: Generated ", generated_rooms.size(), " rooms")
	return {
		"rooms": generated_rooms,
		"graph": room_graph,
		"seed": seed_value
	}

func generate_room_layout():
	"""Generate the basic room layout with main path and branches"""
	var main_path_length = rng.randi_range(6, 10)
	var current_pos = Vector2i.ZERO
	
	# Create main path
	var main_path_rooms = []
	for i in range(main_path_length):
		var room_id = "room_" + str(i)
		var room_config = RoomConfig.new(room_id, current_pos)
		room_config.add_tag("main_path")
		if i == 0:
			room_config.add_tag("start")
		elif i == main_path_length - 1:
			room_config.add_tag("boss")
		else:
			# Randomly choose between combat room types
			var combat_type = choose_combat_room_type()
			room_config.add_tag(combat_type)
		
		generated_rooms[current_pos] = room_config
		main_path_rooms.append(current_pos)
		
		# Move to next position (always east for main path)
		current_pos += Vector2i(1, 0)
	
	# Add branches from main path
	add_branches(main_path_rooms)

func add_branches(main_path_rooms: Array):
	"""Add branch rooms from the main path"""
	var branch_count = 0
	var max_branches = min(6, max_room_count - generated_rooms.size())
	
	for pos in main_path_rooms:
		if branch_count >= max_branches:
			break
			
		# Skip start and boss rooms for branches
		var room_config = generated_rooms[pos]
		if room_config.has_tag("start") or room_config.has_tag("boss"):
			continue
		
		# Random chance to add branch
		if rng.randf() < branching_probability:
			var branch_direction = get_available_direction(pos)
			if branch_direction != Vector2i.ZERO:
				var branch_pos = pos + branch_direction
				if not generated_rooms.has(branch_pos):
					var branch_id = "branch_" + str(branch_count)
					var branch_room = RoomConfig.new(branch_id, branch_pos)
					var combat_type = choose_combat_room_type()
					branch_room.add_tag(combat_type)
					branch_room.add_tag("branch")
					
					generated_rooms[branch_pos] = branch_room
					branch_count += 1

func choose_combat_room_type() -> String:
	"""Randomly choose between available combat room types"""
	var combat_types = ["combat", "combat_2"]
	var chosen_type = combat_types[rng.randi() % combat_types.size()]
	print("RoomGenerator: Chose combat room type: ", chosen_type)
	return chosen_type

func get_available_direction(pos: Vector2i) -> Vector2i:
	"""Get a random available direction for branching"""
	var directions = [
		Vector2i(0, 1),   # North
		Vector2i(0, -1),  # South
		Vector2i(-1, 0),  # West
		Vector2i(1, 0)    # East
	]
	
	# Shuffle directions
	rng.randomize()
	directions.shuffle()
	
	# Find first available direction
	for dir in directions:
		var check_pos = pos + dir
		if not generated_rooms.has(check_pos):
			return dir
	
	return Vector2i.ZERO

func assign_special_rooms():
	"""Assign shop and treasure rooms to appropriate positions"""
	var combat_rooms = []
	for pos in generated_rooms.keys():
		var room = generated_rooms[pos]
		if room.has_tag("combat") and not room.has_tag("main_path"):
			combat_rooms.append(pos)
	
	# Add shop room
	if combat_rooms.size() > 0:
		var shop_pos = combat_rooms[rng.randi() % combat_rooms.size()]
		var shop_room = generated_rooms[shop_pos]
		shop_room.remove_tag("combat")
		shop_room.add_tag("shop")
		combat_rooms.erase(shop_pos)
	
	# Add treasure room
	if combat_rooms.size() > 0:
		var treasure_pos = combat_rooms[rng.randi() % combat_rooms.size()]
		var treasure_room = generated_rooms[treasure_pos]
		treasure_room.remove_tag("combat")
		treasure_room.add_tag("treasure")

func connect_room_doors():
	"""Connect doors between adjacent rooms"""
	for pos in generated_rooms.keys():
		var room = generated_rooms[pos]
		
		# Check each direction for adjacent rooms
		var directions = {
			"north": Vector2i(0, 1),
			"south": Vector2i(0, -1),
			"east": Vector2i(1, 0),
			"west": Vector2i(-1, 0)
		}
		
		for dir_name in directions.keys():
			var neighbor_pos = pos + directions[dir_name]
			if generated_rooms.has(neighbor_pos):
				# Both rooms get doors in this direction
				room.set_door(dir_name, true)
				var neighbor = generated_rooms[neighbor_pos]
				var opposite_dir = get_opposite_direction(dir_name)
				neighbor.set_door(opposite_dir, true)
				
				# Add to graph
				if not room_graph.has(room.room_id):
					room_graph[room.room_id] = []
				if not room_graph.has(neighbor.room_id):
					room_graph[neighbor.room_id] = []
				
				room_graph[room.room_id].append(neighbor.room_id)
				room_graph[neighbor.room_id].append(room.room_id)

func get_opposite_direction(dir_name: String) -> String:
	match dir_name:
		"north": return "south"
		"south": return "north"
		"east": return "west"
		"west": return "east"
		_: return ""

func get_room_at_position(pos: Vector2i) -> RoomConfig:
	"""Get room configuration at specific grid position"""
	return generated_rooms.get(pos, null)

func get_room_by_id(room_id: String) -> RoomConfig:
	"""Get room configuration by ID"""
	for room in generated_rooms.values():
		if room.room_id == room_id:
			return room
	return null

func debug_print_layout():
	"""Print the generated layout for debugging"""
	print("=== ROOM LAYOUT ===")
	for pos in generated_rooms.keys():
		var room = generated_rooms[pos]
		var door_str = ""
		if room.has_north: door_str += "N"
		if room.has_east: door_str += "E"
		if room.has_south: door_str += "S"
		if room.has_west: door_str += "W"
		
		print("Room ", room.room_id, " at ", pos, " (", room.tags, ") doors: [", door_str, "]")
