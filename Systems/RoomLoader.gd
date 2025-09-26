extends Node
class_name RoomLoader

# Room management
var current_rooms: Dictionary = {}  # grid_pos -> Room instance
var current_room: Room = null
var room_size_pixels: Vector2i = Vector2i(400, 300)  # Pixel size per room

# Player reference
var player: Player = null

# Room transition
signal room_changed(new_room: Room, old_room: Room)

func _ready():
	# Get player reference
	player = get_tree().get_first_node_in_group("players")
	if not player:
		print("RoomLoader: Warning - No player found!")

func setup_room_door_handling(room: Room):
	"""Set up door handling for a single room"""
	if not room:
		print("RoomLoader: ERROR - No room provided for door handling setup!")
		return
	
	print("RoomLoader: Setting up door handling for room: ", room.room_id)
	
	# Connect door areas to the door handler
	connect_room_doors(room)
	
	# Set this as the current room
	current_room = room
	
	print("RoomLoader: Door handling setup complete for room: ", room.room_id)

func load_floor(floor_data: Dictionary):
	"""Load a complete floor from generated data"""
	print("RoomLoader: Loading floor with ", floor_data.rooms.size(), " rooms")
	
	# Clear existing rooms
	clear_all_rooms()
	
	# Load all rooms
	for pos in floor_data.rooms.keys():
		var room_config = floor_data.rooms[pos]
		print("RoomLoader: Loading room at position ", pos, " with config: ", room_config.room_id, " tags: ", room_config.tags)
		load_room_at_position(room_config, pos)
	
	print("RoomLoader: Loaded ", current_rooms.size(), " rooms total")
	
	# Find and set start room as current
	var start_room = find_start_room()
	if start_room:
		set_current_room(start_room)
		print("RoomLoader: Set start room as current: ", start_room.room_id)
	else:
		print("RoomLoader: ERROR - No start room found!")
		print("RoomLoader: Available rooms: ", current_rooms.keys())
		for room in current_rooms.values():
			print("RoomLoader: Room ", room.room_id, " has tags: ", room.tags)

func load_room_at_position(room_config: RoomConfig, grid_pos: Vector2i):
	"""Load a room at the specified grid position"""
	var room_scene = get_room_template(room_config)
	if not room_scene:
		print("RoomLoader: ERROR - No template for room type: ", room_config.tags)
		return null
	
	# Instantiate room
	print("RoomLoader: Instantiating room scene...")
	print("RoomLoader: Room scene path: ", room_scene.resource_path)
	var room_instance = room_scene.instantiate()
	if not room_instance:
		print("RoomLoader: ERROR - Failed to instantiate room scene")
		return null
	
	print("RoomLoader: Room instantiated successfully, type: ", room_instance.get_class())
	
	print("RoomLoader: Room instantiated successfully, setting properties...")
	
	# Set room properties
	room_instance.room_id = room_config.room_id
	# Copy tags from config to room instance
	for tag in room_config.tags:
		room_instance.add_tag(tag)
	room_instance.difficulty = room_config.difficulty
	room_instance.grid_size = Vector2i(1, 1)
	
	print("RoomLoader: Room properties set - ID: ", room_instance.room_id, " Tags: ", room_instance.tags)
	
	# Set door configuration
	room_instance.set_doors(
		room_config.has_north,
		room_config.has_east,
		room_config.has_south,
		room_config.has_west
	)
	
	# Position room in world
	var world_pos = grid_pos * room_size_pixels
	room_instance.global_position = world_pos
	print("RoomLoader: Room positioned at world coordinates: ", world_pos)
	print("RoomLoader: Room size pixels: ", room_size_pixels)
	print("RoomLoader: Grid position: ", grid_pos)
	
	# Add to scene
	print("RoomLoader: Adding room to scene...")
	get_tree().current_scene.add_child(room_instance)
	print("RoomLoader: Room added to scene successfully")
	
	# Add a debug visual to make sure room is visible
	var debug_rect = ColorRect.new()
	debug_rect.color = Color.RED
	debug_rect.size = Vector2(100, 100)
	debug_rect.position = Vector2(-50, -50)  # Center it on the room
	room_instance.add_child(debug_rect)
	print("RoomLoader: Added debug red rectangle to room")
	print("RoomLoader: Room parent: ", room_instance.get_parent())
	print("RoomLoader: Room scene path: ", room_instance.scene_file_path)
	print("RoomLoader: Room visible: ", room_instance.visible)
	
	# Check if room has visual children
	var tilemaps = room_instance.get_node("TileMaps")
	if tilemaps:
		print("RoomLoader: TileMaps found with ", tilemaps.get_child_count(), " children")
		for child in tilemaps.get_children():
			print("RoomLoader: TileMap child: ", child.name, " visible: ", child.visible)
	else:
		print("RoomLoader: No TileMaps found in room!")
	
	# Store reference
	current_rooms[grid_pos] = room_instance
	print("RoomLoader: Room stored in current_rooms at position ", grid_pos)
	
	# Connect door signals
	connect_room_doors(room_instance)
	print("RoomLoader: Door signals connected")
	
	# Set up enemy spawning for this room
	setup_room_enemy_spawning(room_instance)
	
	print("RoomLoader: Loaded room ", room_config.room_id, " at ", grid_pos, " -> ", world_pos)
	return room_instance

func get_room_template(room_config: RoomConfig) -> PackedScene:
	"""Get the appropriate room template based on room tags"""
	# Check for specific room types first
	if room_config.has_tag("combat_2"):
		var room_scene = preload("res://room_2.tscn")
		print("RoomLoader: Loading room_2 template: ", room_scene.resource_path)
		return room_scene
	elif room_config.has_tag("combat"):
		var room_scene = preload("res://room.tscn")
		print("RoomLoader: Loading room template: ", room_scene.resource_path)
		return room_scene
	else:
		# Default to room.tscn for other types
		var room_scene = preload("res://room.tscn")
		print("RoomLoader: Loading default room template: ", room_scene.resource_path)
		return room_scene

func connect_room_doors(room: Room):
	"""Connect door area signals for room transitions"""
	var door_areas = [
		["north", room.get_node("DoorAreas/DoorAreaN")],
		["east", room.get_node("DoorAreas/DoorAreaE")],
		["south", room.get_node("DoorAreas/DoorAreaS")],
		["west", room.get_node("DoorAreas/DoorAreaW")]
	]
	
	for door_data in door_areas:
		var dir_name = door_data[0]
		var door_area = door_data[1]
		
		if door_area and door_area.is_connected("body_entered", _on_door_entered):
			door_area.disconnect("body_entered", _on_door_entered)
		
		if door_area:
			door_area.body_entered.connect(_on_door_entered.bind(dir_name, room))

func _on_door_entered(direction: String, room: Room, body: Node2D):
	"""Handle player entering a door"""
	if body != player:
		return
	
	print("RoomLoader: Player entered ", direction, " door in room ", room.room_id)
	
	# Check if room is cleared before allowing transition
	if not is_room_cleared(room):
		print("RoomLoader: Room not cleared yet! Kill all enemies first.")
		return
	
	# Calculate target room position
	var target_pos = get_target_room_position(room, direction)
	if target_pos == Vector2i.ZERO:
		print("RoomLoader: No target room for direction ", direction)
		return
	
	# Get target room
	var target_room = current_rooms.get(target_pos)
	if not target_room:
		print("RoomLoader: Target room not found at ", target_pos)
		return
	
	# Transition to target room
	transition_to_room(target_room, room)

func get_target_room_position(current_room: Room, direction: String) -> Vector2i:
	"""Calculate the grid position of the target room"""
	var current_pos = Vector2i.ZERO
	
	# Find current room's grid position
	for pos in current_rooms.keys():
		if current_rooms[pos] == current_room:
			current_pos = pos
			break
	
	# Calculate target position
	match direction:
		"north": return current_pos + Vector2i(0, 1)
		"south": return current_pos + Vector2i(0, -1)
		"east": return current_pos + Vector2i(1, 0)
		"west": return current_pos + Vector2i(-1, 0)
		_: return Vector2i.ZERO

func transition_to_room(target_room: Room, current_room: Room):
	"""Handle room transition"""
	print("RoomLoader: Transitioning from ", current_room.room_id, " to ", target_room.room_id)
	
	# Position player at appropriate door in target room
	position_player_at_door(target_room, current_room)
	
	# Set new current room
	set_current_room(target_room)
	
	# Emit signal
	room_changed.emit(target_room, current_room)

func position_player_at_door(target_room: Room, current_room: Room):
	"""Position player at the appropriate door in the target room"""
	if not player:
		return
	
	# Calculate which door to use based on relative positions
	var current_pos = Vector2i.ZERO
	var target_pos = Vector2i.ZERO
	
	# Find positions
	for pos in current_rooms.keys():
		if current_rooms[pos] == current_room:
			current_pos = pos
		if current_rooms[pos] == target_room:
			target_pos = pos
	
	var direction = target_pos - current_pos
	var door_name = ""
	
	# Determine door direction
	if direction == Vector2i(0, 1): door_name = "DoorN"
	elif direction == Vector2i(0, -1): door_name = "DoorS"
	elif direction == Vector2i(1, 0): door_name = "DoorE"
	elif direction == Vector2i(-1, 0): door_name = "DoorW"
	
	# Position player at room's spawn position
	var spawn_position = target_room.get_player_spawn_position()
	player.global_position = spawn_position
	print("RoomLoader: Positioned player at spawn in ", target_room.room_id, " at: ", spawn_position)

func set_current_room(room: Room):
	"""Set the current active room"""
	current_room = room
	print("RoomLoader: Current room set to: ", room.room_id)

func find_start_room() -> Room:
	"""Find the start room"""
	for room in current_rooms.values():
		if room.has_tag("start"):
			return room
	return null

func clear_all_rooms():
	"""Clear all loaded rooms"""
	for room in current_rooms.values():
		if is_instance_valid(room):
			room.queue_free()
	current_rooms.clear()
	current_room = null

func setup_room_enemy_spawning(room: Room):
	"""Set up enemy spawning for a room"""
	# Get or create the room enemy spawner
	var enemy_spawner = get_tree().get_first_node_in_group("room_enemy_spawner")
	if not enemy_spawner:
		# Create room enemy spawner if it doesn't exist
		enemy_spawner = RoomEnemySpawner.new()
		enemy_spawner.name = "RoomEnemySpawner"
		get_tree().current_scene.add_child(enemy_spawner)
		print("RoomLoader: Created RoomEnemySpawner")
	
	# Set the current room for enemy spawning
	enemy_spawner.set_current_room(room)
	print("RoomLoader: Set current room for enemy spawning: ", room.room_id)

func is_room_cleared(room: Room) -> bool:
	"""Check if a room is cleared of enemies"""
	# Non-combat rooms are always cleared
	if not room.has_tag("combat") and not room.has_tag("combat_2"):
		return true
	
	# Get the room enemy spawner
	var enemy_spawner = get_tree().get_first_node_in_group("room_enemy_spawner")
	if not enemy_spawner:
		print("RoomLoader: No room enemy spawner found!")
		return false
	
	# Check if the room is cleared
	return enemy_spawner.is_room_clear()

func get_current_room() -> Room:
	"""Get the current active room"""
	return current_room

func get_room_at_position(grid_pos: Vector2i) -> Room:
	"""Get room instance at grid position"""
	return current_rooms.get(grid_pos, null)
