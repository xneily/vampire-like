extends Node
class_name RoomEnemySpawner

# Enemy spawning per room
var current_room: Room = null
var enemies_in_room: Array[Enemy] = []
var spawn_timer: float = 0.0
var spawn_interval: float = 2.0  # Spawn every 2 seconds

# Room completion system
var total_enemies_to_spawn: int = 0
var enemies_spawned: int = 0
var enemies_killed: int = 0
var is_room_cleared: bool = false

# Stage progression
var current_stage: int = 1

# Enemy scene
var enemy_scene: PackedScene

# Player reference
var player: Player = null

# Signals
signal room_cleared(room: Room)
signal stage_completed(stage: int)
signal enemy_count_updated(killed: int, total: int)

func _ready():
	# Add to group for easy access
	add_to_group("room_enemy_spawner")
	print("RoomEnemySpawner: Added to 'room_enemy_spawner' group")
	
	# Load enemy scene
	enemy_scene = preload("res://Enemy Stuff/EnemyScenes/enemy.tscn")
	
	# Get player reference
	player = get_tree().get_first_node_in_group("players")
	if not player:
		print("RoomEnemySpawner: Warning - No player found!")
	else:
		print("RoomEnemySpawner: Found player: ", player.name)

func _process(delta):
	if not current_room:
		return
	
	# Only spawn if room has enemies and player is alive
	if current_room.has_tag("combat") and player and player.is_alive():
		update_spawning(delta)

func set_current_room(room: Room):
	"""Set the current room and clear previous enemies"""
	print("RoomEnemySpawner: Setting current room to: ", room.room_id)
	print("RoomEnemySpawner: Room has combat tag: ", room.has_tag("combat"))
	
	# Clear previous room's enemies
	clear_room_enemies()
	
	# Reset room completion state
	is_room_cleared = false
	enemies_spawned = 0
	enemies_killed = 0
	
	# Set new room
	current_room = room
	
	# Only spawn enemies in combat rooms
	if room.has_tag("combat") or room.has_tag("combat_2"):
		print("RoomEnemySpawner: Room is combat room, spawning enemies...")
		setup_room_enemies()
	else:
		print("RoomEnemySpawner: Room is not a combat room, no enemies will spawn")
		# Non-combat rooms are immediately cleared
		is_room_cleared = true
		room_cleared.emit(room)

func setup_room_enemies():
	"""Set up enemy spawning for the current room"""
	if not current_room:
		print("RoomEnemySpawner: ERROR - No current room!")
		return
	
	print("RoomEnemySpawner: Setting up room enemies for: ", current_room.name)
	print("RoomEnemySpawner: Room type: ", current_room.get_class())
	print("RoomEnemySpawner: Room has combat tag: ", current_room.has_tag("combat"))
	
	# Determine how many enemies to spawn based on room difficulty
	total_enemies_to_spawn = calculate_enemy_count()
	enemies_spawned = 0
	is_room_cleared = false
	
	print("RoomEnemySpawner: Room will spawn ", total_enemies_to_spawn, " enemies")
	
	# Update UI with initial enemy count (0/total) - delay to ensure UI is ready
	await get_tree().process_frame
	print("RoomEnemySpawner: About to emit enemy_count_updated signal: ", enemies_killed, "/", total_enemies_to_spawn)
	enemy_count_updated.emit(enemies_killed, total_enemies_to_spawn)
	print("RoomEnemySpawner: Emitted initial enemy count: ", enemies_killed, "/", total_enemies_to_spawn)
	
	# Spawn initial enemies
	spawn_initial_enemies()

func calculate_enemy_count() -> int:
	"""Calculate how many enemies to spawn in this room"""
	if not current_room:
		return 0
	
	# Base enemy count increases with stage
	var base_count = 3 + (current_stage - 1) * 2
	
	# Add difficulty scaling
	var difficulty_bonus = current_room.difficulty - 1
	
	# Add some randomness
	var random_bonus = randi_range(0, 3)
	
	var total_count = base_count + difficulty_bonus + random_bonus
	
	# Cap at reasonable maximum (increases with stage)
	var max_enemies = 8 + (current_stage - 1) * 3
	return min(total_count, max_enemies)

func clear_room_enemies():
	"""Clear all enemies from the current room"""
	for enemy in enemies_in_room:
		if is_instance_valid(enemy):
			enemy.queue_free()
	enemies_in_room.clear()
	print("RoomEnemySpawner: Cleared room enemies")

func spawn_initial_enemies():
	"""Spawn initial enemies in the room"""
	if not current_room:
		print("RoomEnemySpawner: ERROR - No current room in spawn_initial_enemies!")
		return
	if not enemy_scene:
		print("RoomEnemySpawner: ERROR - No enemy scene loaded!")
		return
	
	print("RoomEnemySpawner: Looking for enemy spawn markers in room: ", current_room.name)
	
	# Get enemy spawn markers
	var spawn_markers = get_enemy_spawn_markers()
	print("RoomEnemySpawner: Found ", spawn_markers.size(), " enemy spawn markers")
	
	if spawn_markers.size() == 0:
		print("RoomEnemySpawner: ERROR - No enemy spawn markers found in room!")
		print("RoomEnemySpawner: Room children: ", current_room.get_children())
		return
	
	# Spawn initial batch (up to 3 enemies or total count, whichever is smaller)
	var initial_count = min(3, total_enemies_to_spawn)
	print("RoomEnemySpawner: Spawning ", initial_count, " initial enemies")
	
	for i in range(initial_count):
		spawn_enemy_at_marker(spawn_markers[i])
		enemies_spawned += 1

func update_spawning(delta: float):
	"""Update enemy spawning timer"""
	# Don't spawn if room is already cleared
	if is_room_cleared:
		return
		
	spawn_timer += delta
	
	# Only spawn if we haven't spawned all enemies yet
	if enemies_spawned < total_enemies_to_spawn:
		# Spawn new enemy if timer is up
		if spawn_timer >= spawn_interval:
			spawn_timer = 0.0
			spawn_random_enemy()

func spawn_random_enemy():
	"""Spawn an enemy at a random spawn marker"""
	if not current_room or not enemy_scene or enemies_spawned >= total_enemies_to_spawn:
		return
	
	var spawn_markers = get_enemy_spawn_markers()
	if spawn_markers.size() == 0:
		return
	
	# Pick random spawn marker
	var random_marker = spawn_markers[randi() % spawn_markers.size()]
	spawn_enemy_at_marker(random_marker)
	enemies_spawned += 1

func spawn_enemy_at_marker(marker: Marker2D):
	"""Spawn an enemy at a specific marker"""
	if not enemy_scene or not marker:
		return
	
	# Instantiate enemy
	var enemy = enemy_scene.instantiate()
	if not enemy:
		print("RoomEnemySpawner: Failed to instantiate enemy")
		return
	
	# Position enemy at marker
	enemy.global_position = marker.global_position
	
	# Set z-index to appear above room but below player
	if enemy is CanvasItem:
		enemy.z_index = 5  # Above room (z_index -10) but below player (z_index 10)
		print("RoomEnemySpawner: Set enemy z_index to: ", enemy.z_index)
	
	# Add to scene
	get_tree().current_scene.add_child(enemy)
	
	# Set up enemy collision layers
	if enemy is CharacterBody2D:
		enemy.collision_layer = 8  # Enemies on layer 8
		enemy.collision_mask = 2   # Collide with layer 2 (walls) for movement
		print("RoomEnemySpawner: Set enemy collision - layer: 8, mask: 2")
	
	# Set up enemy hitbox for projectiles
	var hitbox = enemy.get_node("Hitbox")
	if hitbox:
		hitbox.collision_layer = 8  # Enemies on layer 8
		hitbox.collision_mask = 4   # Collide with layer 4 (projectiles)
		print("RoomEnemySpawner: Set enemy hitbox collision - layer: 8, mask: 4")
	
	# Add to room's enemy list
	enemies_in_room.append(enemy)
	
	# Apply random speed variation (15-30)
	apply_random_speed(enemy)
	
	# Connect to enemy death signal
	if enemy.has_signal("enemy_died"):
		enemy.enemy_died.connect(_on_enemy_died)
	
	print("RoomEnemySpawner: Spawned enemy at ", marker.global_position)

func get_enemy_spawn_markers() -> Array[Marker2D]:
	"""Get all enemy spawn markers from the current room"""
	var markers: Array[Marker2D] = []
	
	if not current_room:
		print("RoomEnemySpawner: ERROR - No current room in get_enemy_spawn_markers!")
		return markers
	
	print("RoomEnemySpawner: Looking for Markers node in room: ", current_room.name)
	
	# Look for enemy spawn markers
	var markers_node = current_room.get_node("Markers")
	if markers_node:
		print("RoomEnemySpawner: Found Markers node with ", markers_node.get_children().size(), " children")
		for child in markers_node.get_children():
			print("RoomEnemySpawner: Marker child: ", child.name, " (", child.get_class(), ")")
			if child is Marker2D and child.name.begins_with("EnemySpawn"):
				markers.append(child)
				print("RoomEnemySpawner: Added marker: ", child.name)
	else:
		print("RoomEnemySpawner: ERROR - No Markers node found in room!")
		print("RoomEnemySpawner: Room children: ", current_room.get_children())
	
	print("RoomEnemySpawner: Returning ", markers.size(), " enemy spawn markers")
	return markers

func _on_enemy_died(enemy: Enemy):
	"""Handle enemy death"""
	print("RoomEnemySpawner: Enemy died signal received for: ", enemy.name, " at position: ", enemy.global_position)
	enemies_in_room.erase(enemy)
	enemies_killed += 1
	print("RoomEnemySpawner: Enemy died, remaining: ", enemies_in_room.size(), " killed: ", enemies_killed, "/", total_enemies_to_spawn)
	
	# Emit UI update signal
	enemy_count_updated.emit(enemies_killed, total_enemies_to_spawn)
	print("RoomEnemySpawner: Emitted enemy_count_updated signal: ", enemies_killed, "/", total_enemies_to_spawn)
	
	# Check if room is cleared
	check_room_completion()

func check_room_completion():
	"""Check if the room is cleared and handle completion"""
	if is_room_cleared:
		return
	
	# Room is cleared when all enemies are dead and we've spawned all planned enemies
	if enemies_in_room.size() == 0 and enemies_spawned >= total_enemies_to_spawn:
		is_room_cleared = true
		print("RoomEnemySpawner: Room cleared! All enemies defeated.")
		print("RoomEnemySpawner: Stage ", current_stage, " completed!")
		
	# Emit signals
	room_cleared.emit(current_room)
	stage_completed.emit(current_stage)
	
	# Unlock doors visually
	unlock_doors()
	
	# Don't advance stage in procedural maps - stage represents floor level
	# current_stage += 1
	print("RoomEnemySpawner: Room completed, stage remains: ", current_stage)

func get_enemy_count() -> int:
	"""Get current enemy count in room"""
	return enemies_in_room.size()

func is_room_clear() -> bool:
	"""Check if current room is clear of enemies"""
	return is_room_cleared

func apply_random_speed(enemy: Enemy):
	"""Apply random speed variation to enemy (15-30)"""
	if not enemy:
		return
	
	# Generate random speed between 15-30
	var random_speed = randf_range(15.0, 30.0)
	
	# Get the enemy's movement component and update it
	if enemy.get_node("Components/Movement"):
		var movement_component = enemy.get_node("Components/Movement")
		movement_component.set_move_speed(random_speed)
		print("RoomEnemySpawner: Applied random speed ", random_speed, " to enemy")
	else:
		print("RoomEnemySpawner: ERROR - No movement component found on enemy!")

func unlock_doors():
	"""Unlock doors when room is cleared"""
	if not current_room:
		return
	
	print("RoomEnemySpawner: Unlocking doors for room: ", current_room.room_id)
	
	# Add visual feedback to doors (make them glow or change color)
	var door_areas = [
		current_room.get_node("DoorAreas/DoorAreaN"),
		current_room.get_node("DoorAreas/DoorAreaE"),
		current_room.get_node("DoorAreas/DoorAreaS"),
		current_room.get_node("DoorAreas/DoorAreaW")
	]
	
	for door_area in door_areas:
		if door_area:
			# Add a simple visual effect to show doors are unlocked
			door_area.modulate = Color.GREEN
			print("RoomEnemySpawner: Unlocked door: ", door_area.name)
