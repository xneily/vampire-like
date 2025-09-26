extends Node
class_name SimpleRoomSystem

# Simple room system that always starts with start room
# Each door leads to a random room with different enemy counts

# Room templates
var room_templates: Array[PackedScene] = []
var current_room: Room = null
var player: Player = null

# Room management
var room_history: Array[Room] = []  # Track room history for back navigation
var current_room_index: int = 0

# Signals
signal room_changed(new_room: Room)
signal room_cleared(room: Room)

func _ready():
	print("SimpleRoomSystem: _ready() called")
	
	# Load room templates
	load_room_templates()
	
	# Get player reference
	player = get_tree().get_first_node_in_group("players")
	if not player:
		print("SimpleRoomSystem: ERROR - No player found!")
	else:
		print("SimpleRoomSystem: Player found: ", player.name)
	
	# Create RoomEnemySpawner if it doesn't exist
	create_room_enemy_spawner()

func load_room_templates():
	"""Load all available room templates"""
	room_templates = [
		preload("res://start_room.tscn"),
		preload("res://room.tscn"),
		preload("res://room_2.tscn"),
		preload("res://boss_room.tscn"),
		preload("res://shop_room.tscn")
	]
	print("SimpleRoomSystem: Loaded ", room_templates.size(), " room templates")

func start_game():
	"""Start the game with the start room"""
	print("SimpleRoomSystem: Starting game with start room")
	print("SimpleRoomSystem: Room templates loaded: ", room_templates.size())
	
	# Clear any existing rooms
	clear_all_rooms()
	
	# Load start room (always index 0)
	print("SimpleRoomSystem: About to load start room...")
	load_room(0, Vector2.ZERO)
	
	# Set up enemy spawning for start room
	print("SimpleRoomSystem: Setting up enemy spawning...")
	setup_room_enemies()

func load_room(template_index: int, position: Vector2):
	"""Load a room from template"""
	print("SimpleRoomSystem: load_room called with template_index: ", template_index, " position: ", position)
	
	if template_index >= room_templates.size():
		print("SimpleRoomSystem: ERROR - Invalid room template index: ", template_index)
		return
	
	# Instantiate room
	var room_scene = room_templates[template_index]
	print("SimpleRoomSystem: Room scene loaded: ", room_scene)
	var room = room_scene.instantiate()
	
	if not room:
		print("SimpleRoomSystem: ERROR - Failed to instantiate room")
		return
	
	print("SimpleRoomSystem: Room instantiated: ", room.name)
	
	# Position room
	room.global_position = position
	
	# Add to scene - add to the main scene
	var main_scene = get_tree().current_scene
	print("SimpleRoomSystem: Main scene: ", main_scene.name if main_scene else "null")
	main_scene.add_child(room)
	print("SimpleRoomSystem: Room added to main scene")
	
	# Set as current room
	current_room = room
	room_history.append(room)
	current_room_index = room_history.size() - 1
	
	# Set up room properties
	setup_room_properties(room, template_index)
	
	# Set up doors
	setup_room_doors(room)
	
	# Set up enemy spawning
	setup_room_enemies()
	
	# Position player in the room
	position_player_in_room(room)
	
	print("SimpleRoomSystem: Loaded room: ", room.name, " at position: ", position)
	room_changed.emit(room)

func setup_room_properties(room: Room, template_index: int):
	"""Set up room properties based on template"""
	# Set room ID
	room.room_id = "room_" + str(template_index) + "_" + str(current_room_index)
	
	# Set difficulty based on template
	match template_index:
		0:  # Start room
			room.difficulty = 1
			room.add_tag("start")
			room.add_tag("combat")  # Start room also has combat
		1, 2:  # Combat rooms
			room.difficulty = 2 + current_room_index
			room.add_tag("combat")
		3:  # Boss room
			room.difficulty = 5 + current_room_index
			room.add_tag("boss")
		4:  # Shop room
			room.difficulty = 1
			room.add_tag("shop")
	
	# Set doors (all rooms have all doors for simplicity)
	room.set_doors(true, true, true, true)
	
	print("SimpleRoomSystem: Set up room properties - ID: ", room.room_id, " difficulty: ", room.difficulty, " tags: ", room.tags)

func setup_room_doors(room: Room):
	"""Set up door collision detection"""
	var door_areas = [
		room.get_node("DoorAreas/DoorAreaN"),
		room.get_node("DoorAreas/DoorAreaE"),
		room.get_node("DoorAreas/DoorAreaS"),
		room.get_node("DoorAreas/DoorAreaW")
	]
	
	for i in range(door_areas.size()):
		var door_area = door_areas[i]
		if door_area:
			# Disconnect any existing connections first
			if door_area.is_connected("body_entered", _on_door_entered):
				door_area.disconnect("body_entered", _on_door_entered)
			
			# Configure collision detection
			door_area.collision_layer = 0  # Don't collide with anything
			door_area.collision_mask = 1   # Detect layer 1 (player)
			door_area.monitoring = true    # Monitor for bodies entering
			door_area.monitorable = false  # Don't be detected by others
			
			# Connect signal
			var direction = ["north", "east", "south", "west"][i]
			door_area.body_entered.connect(_on_door_entered.bind(direction))
			
			print("SimpleRoomSystem: Set up door: ", direction)

func setup_room_enemies():
	"""Set up enemy spawning for current room"""
	if not current_room:
		return
	
	# Get room enemy spawner
	var room_enemy_spawner = get_tree().get_first_node_in_group("room_enemy_spawner")
	if room_enemy_spawner:
		room_enemy_spawner.set_current_room(current_room)
		print("SimpleRoomSystem: Set up enemy spawning for room: ", current_room.room_id)

func _on_door_entered(direction: String):
	"""Handle player entering a door"""
	print("SimpleRoomSystem: Door entry signal received for direction: ", direction)
	
	if not player:
		print("SimpleRoomSystem: No player found!")
		return
	
	print("SimpleRoomSystem: Player entered ", direction, " door")
	
	# Check if current room is cleared
	var room_cleared = is_room_cleared()
	print("SimpleRoomSystem: Room cleared status: ", room_cleared)
	
	if not room_cleared:
		print("SimpleRoomSystem: Room not cleared yet! Kill all enemies first.")
		return
	
	print("SimpleRoomSystem: Room is cleared, loading random room...")
	# Load a random room
	load_random_room(direction)

func load_random_room(from_direction: String):
	"""Load a random room when entering a door"""
	# Calculate new position based on direction
	var new_position = current_room.global_position
	match from_direction:
		"north": new_position.y -= 400
		"east": new_position.x += 400
		"south": new_position.y += 400
		"west": new_position.x -= 400
	
	# Choose random room template (excluding start room for variety)
	var available_templates = range(1, room_templates.size())  # Skip start room (index 0)
	var random_template = available_templates[randi() % available_templates.size()]
	
	# Clear current room
	clear_current_room()
	
	# Load new room
	load_room(random_template, new_position)
	
	print("SimpleRoomSystem: Loaded random room: ", random_template, " at position: ", new_position)

func is_room_cleared() -> bool:
	"""Check if current room is cleared"""
	print("SimpleRoomSystem: Checking if room is cleared...")
	
	if not current_room:
		print("SimpleRoomSystem: No current room!")
		return true
	
	print("SimpleRoomSystem: Current room: ", current_room.room_id)
	print("SimpleRoomSystem: Room has combat tag: ", current_room.has_tag("combat"))
	print("SimpleRoomSystem: Room has boss tag: ", current_room.has_tag("boss"))
	
	# Non-combat rooms are always cleared
	if not (current_room.has_tag("combat") or current_room.has_tag("boss")):
		print("SimpleRoomSystem: Non-combat room, always cleared")
		return true
	
	# Get room enemy spawner
	var room_enemy_spawner = get_tree().get_first_node_in_group("room_enemy_spawner")
	if not room_enemy_spawner:
		print("SimpleRoomSystem: No room enemy spawner found!")
		return false
	
	# Check if room is cleared
	var cleared = room_enemy_spawner.is_room_clear()
	print("SimpleRoomSystem: Room enemy spawner says cleared: ", cleared)
	return cleared

func clear_current_room():
	"""Clear the current room"""
	if current_room and is_instance_valid(current_room):
		current_room.queue_free()
		current_room = null

func clear_all_rooms():
	"""Clear all rooms"""
	for room in room_history:
		if is_instance_valid(room):
			room.queue_free()
	room_history.clear()
	current_room_index = 0

func get_current_room() -> Room:
	"""Get the current room"""
	return current_room

func get_room_count() -> int:
	"""Get total number of rooms visited"""
	return room_history.size()

func create_room_enemy_spawner():
	"""Create RoomEnemySpawner if it doesn't exist"""
	var room_enemy_spawner = get_tree().get_first_node_in_group("room_enemy_spawner")
	if not room_enemy_spawner:
		print("SimpleRoomSystem: Creating RoomEnemySpawner...")
		room_enemy_spawner = RoomEnemySpawner.new()
		room_enemy_spawner.name = "RoomEnemySpawner"
		get_tree().current_scene.add_child(room_enemy_spawner)
		print("SimpleRoomSystem: RoomEnemySpawner created and added to scene")
	else:
		print("SimpleRoomSystem: RoomEnemySpawner already exists")

func position_player_in_room(room: Room):
	"""Position the player in the room"""
	if not player or not room:
		print("SimpleRoomSystem: Cannot position player - player or room is null")
		return
	
	print("SimpleRoomSystem: Positioning player in room: ", room.room_id)
	
	# Try to find a player spawn marker first
	var spawn_marker = room.get_node("Markers/PlayerSpawn")
	if spawn_marker:
		player.global_position = spawn_marker.global_position
		print("SimpleRoomSystem: Player positioned at spawn marker: ", player.global_position)
	else:
		# Fallback to room center
		player.global_position = room.global_position
		print("SimpleRoomSystem: Player positioned at room center: ", player.global_position)
