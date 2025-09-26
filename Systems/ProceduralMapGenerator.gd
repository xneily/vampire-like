extends Node
class_name ProceduralMapGenerator

# Room templates
var room_templates: Dictionary = {}

# Map generation parameters
@export var map_seed: int = 0
@export var target_path_length: int = 8
@export var max_side_branches: int = 6
@export var side_branch_length: int = 3
@export var room_spacing: Vector2i = Vector2i(400, 300)

# Generated map data
var generated_rooms: Dictionary = {}  # String -> RoomData
var room_graph: Dictionary = {}       # String -> Array[String] (connections)
var start_room_pos: Vector2i
var boss_room_pos: Vector2i

# Room types
enum RoomType {
	START,
	COMBAT,
	BOSS,
	SHOP,
	TREASURE,
	SECRET
}

# Room data structure
class RoomData:
	var grid_position: Vector2i
	var room_type: RoomType
	var room_scene_path: String
	var connections: Array[Vector2i] = []
	var distance_from_start: int = 0

func _ready():
	load_room_templates()

func pos_to_key(pos: Vector2i) -> String:
	"""Convert Vector2i position to string key"""
	return str(pos.x) + "," + str(pos.y)

func key_to_pos(key: String) -> Vector2i:
	"""Convert string key to Vector2i position"""
	var parts = key.split(",")
	if parts.size() == 2:
		return Vector2i(int(parts[0]), int(parts[1]))
	return Vector2i.ZERO

func load_room_templates():
	"""Load all available room templates"""
	room_templates[RoomType.START] = "res://start_room.tscn"
	room_templates[RoomType.COMBAT] = [
		"res://room.tscn",
		"res://room_2.tscn"
	]
	room_templates[RoomType.BOSS] = "res://boss_room.tscn"
	room_templates[RoomType.SHOP] = "res://shop_room.tscn"
	room_templates[RoomType.TREASURE] = "res://shop_room.tscn"  # Use shop as treasure for now
	room_templates[RoomType.SECRET] = "res://room.tscn"  # Use combat as secret for now
	
	print("ProceduralMapGenerator: Loaded room templates")

func generate_map(seed_value: int = 0) -> Dictionary:
	"""Generate a complete procedural map"""
	print("ProceduralMapGenerator: Generating map with seed: ", seed_value)
	
	# Set random seed
	map_seed = seed_value
	seed(seed_value)
	
	# Clear previous data
	generated_rooms.clear()
	room_graph.clear()
	
	# Step 1: ALWAYS create start room at (0,0) - this is guaranteed
	start_room_pos = Vector2i.ZERO
	add_room_to_map(start_room_pos, RoomType.START)
	print("ProceduralMapGenerator: GUARANTEED start room at (0,0)")
	
	# Step 2: Create main path from start to boss
	create_main_path()
	
	# Step 3: Add side branches
	add_side_branches()
	
	# Step 4: Assign room types (start room is already set)
	assign_room_types()
	
	# Step 5: Place secret rooms
	place_secret_rooms()
	
	# Step 6: Validate connectivity
	validate_connectivity()
	
	# Step 7: Calculate distances from start
	calculate_distances()
	
	print("ProceduralMapGenerator: Generated map with ", generated_rooms.size(), " rooms")
	return {
		"rooms": generated_rooms,
		"graph": room_graph,
		"start_pos": start_room_pos,
		"boss_pos": boss_room_pos
	}

func create_main_path():
	"""Create the main path from start to boss room"""
	print("ProceduralMapGenerator: Creating main path...")
	
	# Start at center (start room already exists)
	var current_pos = start_room_pos
	var path_length = 0
	
	# Random walk to create main path
	var directions = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]  # N, E, S, W
	var last_direction = Vector2i.ZERO
	
	while path_length < target_path_length:
		# Choose direction (prefer continuing in same direction)
		var available_dirs = directions.duplicate()
		
		# Remove direction that would go back
		if last_direction != Vector2i.ZERO:
			available_dirs.erase(-last_direction)
		
		# Prefer continuing in same direction (70% chance)
		if last_direction != Vector2i.ZERO and randf() < 0.7:
			var next_pos = current_pos + last_direction
			if not generated_rooms.has(pos_to_key(next_pos)):
				current_pos = next_pos
				path_length += 1
				continue
		
		# Choose random direction
		var direction = available_dirs[randi() % available_dirs.size()]
		var next_pos = current_pos + direction
		
		# Check if position is available
		if not generated_rooms.has(pos_to_key(next_pos)):
			# Connect rooms
			connect_rooms(current_pos, next_pos)
			
			# Move to next position
			current_pos = next_pos
			path_length += 1
			last_direction = direction
			
			# Add combat room (but don't overwrite start room)
			if current_pos != start_room_pos:
				add_room_to_map(current_pos, RoomType.COMBAT)
			else:
				print("ProceduralMapGenerator: Skipping start room position for combat room")
		else:
			# Try a different direction
			last_direction = Vector2i.ZERO
	
	# Place boss room at the end
	boss_room_pos = current_pos
	var boss_key = pos_to_key(boss_room_pos)
	
	print("ProceduralMapGenerator: Boss room position: ", boss_room_pos, " key: '", boss_key, "'")
	print("ProceduralMapGenerator: Available keys: ", generated_rooms.keys())
	
	# Make sure the boss room exists in the dictionary
	if generated_rooms.has(boss_key):
		generated_rooms[boss_key].room_type = RoomType.BOSS
		print("ProceduralMapGenerator: Set boss room type at key: '", boss_key, "'")
	else:
		print("ProceduralMapGenerator: ERROR - Boss room not found at key: '", boss_key, "'")
		# Add the boss room if it doesn't exist
		add_room_to_map(boss_room_pos, RoomType.BOSS)
	
	print("ProceduralMapGenerator: Main path created, length: ", path_length)
	print("ProceduralMapGenerator: Boss room at: ", boss_room_pos)

func add_side_branches():
	"""Add side branches off the main path"""
	print("ProceduralMapGenerator: Adding side branches...")
	
	var branches_added = 0
	var max_attempts = max_side_branches * 3  # Allow multiple attempts
	var attempts = 0
	
	while branches_added < max_side_branches and attempts < max_attempts:
		attempts += 1
		
		# Pick a random room from the main path (not start or boss)
		var main_path_keys = []
		for key in generated_rooms.keys():
			var room_data = generated_rooms[key]
			if room_data.room_type == RoomType.COMBAT:
				main_path_keys.append(key)
		
		if main_path_keys.size() == 0:
			break
		
		var branch_start_key = main_path_keys[randi() % main_path_keys.size()]
		var branch_start_pos = key_to_pos(branch_start_key)
		var branch_length = randi_range(1, side_branch_length)
		
		# Try to create branch
		if create_branch(branch_start_pos, branch_length):
			branches_added += 1
	
	print("ProceduralMapGenerator: Added ", branches_added, " side branches")

func create_branch(start_pos: Vector2i, length: int) -> bool:
	"""Create a side branch from the given position"""
	var current_pos = start_pos
	var directions = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	
	for i in range(length):
		# Find available directions
		var available_dirs = []
		for dir in directions:
			var next_pos = current_pos + dir
			if not generated_rooms.has(pos_to_key(next_pos)):
				available_dirs.append(dir)
		
		if available_dirs.size() == 0:
			return false  # Can't continue branch
		
		# Choose random direction
		var direction = available_dirs[randi() % available_dirs.size()]
		var next_pos = current_pos + direction
		
		# Connect rooms
		connect_rooms(current_pos, next_pos)
		
		# Add combat room
		add_room_to_map(next_pos, RoomType.COMBAT)
		
		# Move to next position
		current_pos = next_pos
	
	return true

func assign_room_types():
	"""Assign room types based on position and connectivity"""
	print("ProceduralMapGenerator: Assigning room types...")
	
	for key in generated_rooms.keys():
		var room_data = generated_rooms[key]
		
		# Skip start and boss (already assigned)
		if room_data.room_type == RoomType.START or room_data.room_type == RoomType.BOSS:
			continue
		
		# Count connections
		var connection_count = room_graph.get(key, []).size()
		
		# Dead ends (1 connection) are good for treasure/shop
		if connection_count == 1:
			# 50% chance for shop, 50% for treasure
			if randf() < 0.5:
				room_data.room_type = RoomType.SHOP
			else:
				room_data.room_type = RoomType.TREASURE
		# Otherwise keep as combat
		else:
			room_data.room_type = RoomType.COMBAT

func place_secret_rooms():
	"""Place secret rooms in empty cells that touch 2-3 existing rooms"""
	print("ProceduralMapGenerator: Placing secret rooms...")
	
	# Find empty cells that touch 2-3 existing rooms
	var secret_candidates = []
	
	# Check all empty cells around existing rooms
	for key in generated_rooms.keys():
		var pos = key_to_pos(key)
		var directions = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
		for dir in directions:
			var check_pos = pos + dir
			if not generated_rooms.has(pos_to_key(check_pos)):
				# Count how many existing rooms this empty cell touches
				var touching_rooms = 0
				for check_dir in directions:
					var neighbor_pos = check_pos + check_dir
					if generated_rooms.has(pos_to_key(neighbor_pos)):
						touching_rooms += 1
				
				# Good candidate if touches 2-3 rooms
				if touching_rooms >= 2 and touching_rooms <= 3:
					secret_candidates.append(check_pos)
	
	# Place secret rooms (limit to 2-3)
	var secrets_to_place = min(3, secret_candidates.size())
	for i in range(secrets_to_place):
		var secret_pos = secret_candidates[randi() % secret_candidates.size()]
		secret_candidates.erase(secret_pos)  # Remove to avoid duplicates
		
		# Add secret room
		add_room_to_map(secret_pos, RoomType.SECRET)
		
		# Connect to all touching rooms
		var directions = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
		for dir in directions:
			var neighbor_pos = secret_pos + dir
			if generated_rooms.has(pos_to_key(neighbor_pos)):
				connect_rooms(secret_pos, neighbor_pos)
	
	print("ProceduralMapGenerator: Placed ", secrets_to_place, " secret rooms")

func add_room_to_map(pos: Vector2i, room_type: RoomType):
	"""Add a room to the generated map"""
	var key = pos_to_key(pos)
	
	# PROTECTION: Never overwrite the start room
	if pos == start_room_pos and generated_rooms.has(key):
		print("ProceduralMapGenerator: PROTECTED - Start room at ", pos, " cannot be overwritten!")
		return
	
	# Check if room already exists
	if generated_rooms.has(key):
		print("ProceduralMapGenerator: WARNING - Room already exists at ", pos, " overwriting with type: ", RoomType.keys()[room_type])
	
	var room_data = RoomData.new()
	room_data.grid_position = pos
	room_data.room_type = room_type
	room_data.room_scene_path = get_room_scene_path(room_type)
	
	print("ProceduralMapGenerator: Adding room with key: '", key, "' for pos: ", pos)
	generated_rooms[key] = room_data
	room_graph[key] = []
	
	print("ProceduralMapGenerator: Added room at ", pos, " type: ", RoomType.keys()[room_type])

func get_room_scene_path(room_type: RoomType) -> String:
	"""Get the scene path for a room type"""
	match room_type:
		RoomType.START:
			return room_templates[RoomType.START]
		RoomType.BOSS:
			return room_templates[RoomType.BOSS]
		RoomType.SHOP:
			return room_templates[RoomType.SHOP]
		RoomType.TREASURE:
			return room_templates[RoomType.TREASURE]
		RoomType.SECRET:
			return room_templates[RoomType.SECRET]
		RoomType.COMBAT:
			# Randomly choose from combat room templates
			var combat_templates = room_templates[RoomType.COMBAT]
			return combat_templates[randi() % combat_templates.size()]
		_:
			return room_templates[RoomType.COMBAT][0]

func connect_rooms(pos1: Vector2i, pos2: Vector2i):
	"""Connect two rooms in the graph"""
	var key1 = pos_to_key(pos1)
	var key2 = pos_to_key(pos2)
	
	print("ProceduralMapGenerator: Connecting rooms with keys: '", key1, "' and '", key2, "'")
	
	if not room_graph.has(key1):
		room_graph[key1] = []
	if not room_graph.has(key2):
		room_graph[key2] = []
	
	if not room_graph[key1].has(key2):
		room_graph[key1].append(key2)
	if not room_graph[key2].has(key1):
		room_graph[key2].append(key1)

func validate_connectivity():
	"""Validate that all rooms are reachable from start"""
	print("ProceduralMapGenerator: Validating connectivity...")
	
	var visited = {}
	var start_key = pos_to_key(start_room_pos)
	var queue = [start_key]
	visited[start_key] = true
	
	# BFS from start room
	while queue.size() > 0:
		var current = queue.pop_front()
		var connections = room_graph.get(current, [])
		
		for neighbor in connections:
			if not visited.has(neighbor):
				visited[neighbor] = true
				queue.append(neighbor)
	
	# Check if all rooms are reachable
	var unreachable = []
	for key in generated_rooms.keys():
		if not visited.has(key):
			unreachable.append(key)
	
	if unreachable.size() > 0:
		print("ProceduralMapGenerator: WARNING - ", unreachable.size(), " unreachable rooms!")
		# Remove unreachable rooms
		for key in unreachable:
			generated_rooms.erase(key)
			room_graph.erase(key)
	else:
		print("ProceduralMapGenerator: All rooms are reachable!")

func calculate_distances():
	"""Calculate distance from start for each room"""
	print("ProceduralMapGenerator: Calculating distances...")
	
	var visited = {}
	var start_key = pos_to_key(start_room_pos)
	var queue = [start_key]
	visited[start_key] = true
	generated_rooms[start_key].distance_from_start = 0
	
	# BFS to calculate distances
	while queue.size() > 0:
		var current = queue.pop_front()
		var current_distance = generated_rooms[current].distance_from_start
		var connections = room_graph.get(current, [])
		
		for neighbor in connections:
			if not visited.has(neighbor):
				visited[neighbor] = true
				generated_rooms[neighbor].distance_from_start = current_distance + 1
				queue.append(neighbor)
	
	print("ProceduralMapGenerator: Distance calculation complete")

func get_room_at_position(pos: Vector2i) -> RoomData:
	"""Get room data at a specific position"""
	var key = pos_to_key(pos)
	return generated_rooms.get(key, null)

func get_room_connections(pos: Vector2i) -> Array[Vector2i]:
	"""Get connections for a room at a specific position"""
	var key = pos_to_key(pos)
	var string_connections = room_graph.get(key, [])
	var vector_connections = []
	for conn_key in string_connections:
		vector_connections.append(key_to_pos(conn_key))
	return vector_connections

func get_map_bounds() -> Rect2i:
	"""Get the bounding rectangle of the generated map"""
	if generated_rooms.size() == 0:
		return Rect2i()
	
	var min_x = 999999
	var min_y = 999999
	var max_x = -999999
	var max_y = -999999
	
	for key in generated_rooms.keys():
		var pos = key_to_pos(key)
		min_x = min(min_x, pos.x)
		min_y = min(min_y, pos.y)
		max_x = max(max_x, pos.x)
		max_y = max(max_y, pos.y)
	
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)
