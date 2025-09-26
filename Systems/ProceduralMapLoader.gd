extends Node
class_name ProceduralMapLoader

# References
var map_generator: ProceduralMapGenerator
var room_enemy_spawner: RoomEnemySpawner
var player: Player

# Current map data
var current_map_data: Dictionary = {}
var instantiated_rooms: Dictionary = {}  # String -> Room instance
var current_room: Room = null
var room_spacing: Vector2i = Vector2i(400, 300)

# Signals
signal room_entered(room: Room, room_data)
signal map_loaded(map_data: Dictionary)

func _ready():
	# Get references
	player = get_tree().get_first_node_in_group("players")
	room_enemy_spawner = get_tree().get_first_node_in_group("room_enemy_spawner")
	
	# Create map generator
	map_generator = ProceduralMapGenerator.new()
	add_child(map_generator)
	
	print("ProceduralMapLoader: Initialized")

func pos_to_key(pos: Vector2i) -> String:
	"""Convert Vector2i position to string key"""
	return str(pos.x) + "," + str(pos.y)

func key_to_pos(key: String) -> Vector2i:
	"""Convert string key to Vector2i position"""
	var parts = key.split(",")
	if parts.size() == 2:
		return Vector2i(int(parts[0]), int(parts[1]))
	return Vector2i.ZERO

func load_procedural_map(seed_value: int = 0) -> bool:
	"""Load a complete procedural map"""
	print("ProceduralMapLoader: Loading procedural map with seed: ", seed_value)
	
	# Clear existing rooms
	clear_all_rooms()
	
	# Generate map data
	current_map_data = map_generator.generate_map(seed_value)
	if current_map_data.rooms.size() == 0:
		print("ProceduralMapLoader: ERROR - Failed to generate map!")
		return false
	
	# Instantiate all rooms
	instantiate_all_rooms()
	
	# Set up door connections
	setup_door_connections()
	
	# Set start room as current
	var start_pos = current_map_data.start_pos
	var start_key = pos_to_key(start_pos)
	print("ProceduralMapLoader: Looking for start room at pos: ", start_pos, " key: '", start_key, "'")
	print("ProceduralMapLoader: Available rooms: ", instantiated_rooms.keys())
	
	# Debug: Check all rooms and their types
	print("ProceduralMapLoader: === ROOM DEBUG INFO ===")
	for key in instantiated_rooms.keys():
		var room = instantiated_rooms[key]
		var room_type = room.get_meta("room_type", "unknown")
		print("ProceduralMapLoader: Room at ", key, " is type: ", room_type, " ID: ", room.room_id, " position: ", room.global_position)
	print("ProceduralMapLoader: === END ROOM DEBUG ===")
	
	if instantiated_rooms.has(start_key):
		var start_room = instantiated_rooms[start_key]
		print("ProceduralMapLoader: Found start room: ", start_room.room_id, " type: ", start_room.get_meta("room_type", "unknown"))
		print("ProceduralMapLoader: Start room position: ", start_room.global_position)
		print("ProceduralMapLoader: Start room tags: ", start_room.tags)
		set_current_room(start_room)
		print("ProceduralMapLoader: Set start room as current")
		
		# Debug: Check what room is actually current after setting
		print("ProceduralMapLoader: Current room after setting: ", current_room.room_id, " type: ", current_room.get_meta("room_type", "unknown"))
	else:
		print("ProceduralMapLoader: ERROR - No start room found!")
		return false
	
	# Emit signal
	map_loaded.emit(current_map_data)
	
	print("ProceduralMapLoader: Map loaded successfully with ", instantiated_rooms.size(), " rooms")
	return true

func instantiate_all_rooms():
	"""Instantiate all rooms in the generated map"""
	print("ProceduralMapLoader: Instantiating all rooms...")
	
	for key in current_map_data.rooms.keys():
		var room_data = current_map_data.rooms[key]
		var pos = key_to_pos(key)
		instantiate_room(pos, room_data)
	
	print("ProceduralMapLoader: Instantiated ", instantiated_rooms.size(), " rooms")

func instantiate_room(grid_pos: Vector2i, room_data):
	"""Instantiate a single room"""
	print("ProceduralMapLoader: Instantiating room at ", grid_pos, " type: ", room_data.room_type)
	
	# Load room scene
	var room_scene = load(room_data.room_scene_path)
	if not room_scene:
		print("ProceduralMapLoader: ERROR - Failed to load room scene: ", room_data.room_scene_path)
		return
	
	# Instantiate room
	var room_instance = room_scene.instantiate()
	if not room_instance:
		print("ProceduralMapLoader: ERROR - Failed to instantiate room")
		return
	
	# Cast to Room type
	var room = room_instance as Room
	if not room:
		print("ProceduralMapLoader: ERROR - Room instance is not of type Room!")
		return
	
	# Position room in world space
	var world_pos = Vector2(grid_pos.x * room_spacing.x, grid_pos.y * room_spacing.y)
	room.global_position = world_pos
	
	# Set room properties
	room.room_id = "room_" + str(grid_pos.x) + "_" + str(grid_pos.y)
	room.difficulty = room_data.distance_from_start + 1
	
	# Store room type as metadata for debugging
	var room_type_names = ["START", "COMBAT", "BOSS", "SHOP", "TREASURE", "SECRET"]
	room.set_meta("room_type", room_type_names[room_data.room_type])
	
	print("ProceduralMapLoader: Room type: ", room_type_names[room_data.room_type], " at pos: ", grid_pos)
	
	# Add room to scene
	get_tree().current_scene.add_child(room)
	
	# Store reference
	var key = pos_to_key(grid_pos)
	instantiated_rooms[key] = room
	
	print("ProceduralMapLoader: Room instantiated at world pos: ", world_pos)

func setup_door_connections():
	"""Set up door connections between rooms"""
	print("ProceduralMapLoader: Setting up door connections...")
	
	for key in instantiated_rooms.keys():
		var room = instantiated_rooms[key]
		var grid_pos = key_to_pos(key)
		var connections = current_map_data.graph.get(key, [])
		
		# Determine which doors should be active
		var has_north = false
		var has_east = false
		var has_south = false
		var has_west = false
		
		for connected_key in connections:
			var connected_pos = key_to_pos(connected_key)
			var relative_pos = connected_pos - grid_pos
			if relative_pos == Vector2i(0, -1):  # North
				has_north = true
			elif relative_pos == Vector2i(1, 0):   # East
				has_east = true
			elif relative_pos == Vector2i(0, 1):   # South
				has_south = true
			elif relative_pos == Vector2i(-1, 0):  # West
				has_west = true
		
		# Set doors on room
		room.set_doors(has_north, has_east, has_south, has_west)
		
		# Configure door areas for collision detection
		setup_door_areas(room)
		
		# Connect door areas to transition handler
		connect_room_doors(room, grid_pos)
	
	print("ProceduralMapLoader: Door connections set up")

func connect_room_doors(room: Room, grid_pos: Vector2i):
	"""Connect door areas to the transition handler"""
	var door_areas = [
		["north", room.get_node("DoorAreas/DoorAreaN")],
		["east", room.get_node("DoorAreas/DoorAreaE")],
		["south", room.get_node("DoorAreas/DoorAreaS")],
		["west", room.get_node("DoorAreas/DoorAreaW")]
	]
	
	for door_data in door_areas:
		var dir_name = door_data[0]
		var door_area = door_data[1]
		
		if door_area:
			# Disconnect if already connected
			if door_area.is_connected("body_entered", _on_door_entered):
				door_area.disconnect("body_entered", _on_door_entered)
			
			# Connect door area
			door_area.body_entered.connect(_on_door_entered.bind(dir_name, grid_pos))
			print("ProceduralMapLoader: Connected door area ", dir_name, " for room at ", grid_pos)
			print("ProceduralMapLoader: Door area collision - layer: ", door_area.collision_layer, " mask: ", door_area.collision_mask, " monitoring: ", door_area.monitoring)
		else:
			print("ProceduralMapLoader: WARNING - No door area found for ", dir_name, " in room at ", grid_pos)

func _on_door_entered(direction: String, from_grid_pos: Vector2i, body: Node2D):
	"""Handle player entering a door"""
	print("ProceduralMapLoader: Door entered signal received - direction: ", direction, " from: ", from_grid_pos, " body: ", body.name)
	
	if body != player:
		print("ProceduralMapLoader: Not player, ignoring door entry")
		return
	
	print("ProceduralMapLoader: Player entered ", direction, " door from room ", from_grid_pos)
	
	# Check if current room is cleared
	if not is_room_cleared(from_grid_pos):
		print("ProceduralMapLoader: Room not cleared yet! Kill all enemies first.")
		return
	
	# Calculate target room position
	var target_pos = get_target_room_position(from_grid_pos, direction)
	if target_pos == Vector2i.ZERO:
		print("ProceduralMapLoader: No target room for direction ", direction)
		return
	
	# Get target room
	var target_key = pos_to_key(target_pos)
	var target_room = instantiated_rooms.get(target_key)
	if not target_room:
		print("ProceduralMapLoader: Target room not found at ", target_pos)
		return
	
	# Transition to target room
	transition_to_room(target_room, from_grid_pos)

func get_target_room_position(from_pos: Vector2i, direction: String) -> Vector2i:
	"""Get the target room position for a door direction"""
	var direction_offset = Vector2i.ZERO
	match direction:
		"north": direction_offset = Vector2i(0, -1)
		"east": direction_offset = Vector2i(1, 0)
		"south": direction_offset = Vector2i(0, 1)
		"west": direction_offset = Vector2i(-1, 0)
	
	return from_pos + direction_offset

func transition_to_room(target_room: Room, from_grid_pos: Vector2i):
	"""Transition to a target room"""
	print("ProceduralMapLoader: Transitioning to room: ", target_room.room_id)
	
	# Set new current room
	set_current_room(target_room)
	
	# Position player at room center
	if player:
		player.global_position = target_room.global_position
		print("ProceduralMapLoader: Player positioned at: ", player.global_position)
	
	# Emit signal
	var from_key = pos_to_key(from_grid_pos)
	room_entered.emit(target_room, current_map_data.rooms[from_key])

func set_current_room(room: Room):
	"""Set the current active room"""
	print("ProceduralMapLoader: Setting current room to: ", room.room_id, " type: ", room.get_meta("room_type", "unknown"))
	current_room = room
	
	# Set up enemy spawning for this room
	if room_enemy_spawner:
		room_enemy_spawner.set_current_room(room)
		print("ProceduralMapLoader: Set up enemy spawning for room: ", room.room_id)

func is_room_cleared(grid_pos: Vector2i) -> bool:
	"""Check if a room is cleared of enemies"""
	var key = pos_to_key(grid_pos)
	var room_data = current_map_data.rooms.get(key)
	if not room_data:
		return true
	
	# Non-combat rooms are always cleared
	if room_data.room_type != "COMBAT" and room_data.room_type != "BOSS":
		return true
	
	# Check with room enemy spawner
	if room_enemy_spawner:
		return room_enemy_spawner.is_room_clear()
	
	return false

func clear_all_rooms():
	"""Clear all instantiated rooms"""
	print("ProceduralMapLoader: Clearing all rooms...")
	
	for room in instantiated_rooms.values():
		if is_instance_valid(room):
			room.queue_free()
	
	instantiated_rooms.clear()
	current_room = null
	current_map_data.clear()
	
	print("ProceduralMapLoader: All rooms cleared")

func get_current_room() -> Room:
	"""Get the current active room"""
	return current_room

func get_room_at_position(grid_pos: Vector2i) -> Room:
	"""Get room instance at grid position"""
	var key = pos_to_key(grid_pos)
	return instantiated_rooms.get(key, null)

func setup_door_areas(room: Room):
	"""Configure door areas to detect player"""
	if not room:
		return
	
	var door_areas = [
		room.get_node("DoorAreas/DoorAreaN"),
		room.get_node("DoorAreas/DoorAreaE"),
		room.get_node("DoorAreas/DoorAreaS"),
		room.get_node("DoorAreas/DoorAreaW")
	]
	
	for door_area in door_areas:
		if door_area:
			# Set up collision detection for player
			door_area.collision_layer = 0  # Don't collide with anything
			door_area.collision_mask = 1   # Detect layer 1 (player)
			door_area.monitoring = true    # Monitor for bodies entering
			door_area.monitorable = false  # Don't be detected by others
			print("ProceduralMapLoader: Configured door area: ", door_area.name)

func get_map_data() -> Dictionary:
	"""Get the current map data"""
	return current_map_data
