extends Node
class_name EnemySpawner

# Spawning data
@export var base_spawn_interval: float = 2.0  # Base seconds between spawns
@export var base_max_enemies: int = 20
@export var spawn_distance: float = 800.0  # Distance from player to spawn (increased from 400)

# Scaling data
@export var spawn_interval_scaling: float = 0.1  # How much faster spawning gets per level
@export var max_enemies_scaling: float = 5.0  # How many more enemies per level (increased from 2.0)
@export var health_scaling: float = 1.2  # Health multiplier per level
@export var speed_scaling: float = 10.0  # How much faster enemies get per level

# Wave data
var current_wave: int = 1
var enemies_spawned_this_wave: int = 0
var enemies_per_wave: int = 10
var wave_complete: bool = false

# Current scaled values
var current_spawn_interval: float
var current_max_enemies: int

# State
var spawn_timer: float = 0.0
var is_spawning: bool = true

# References
var player: Player
var enemy_scene: PackedScene
var experience_system: ExperienceSystem

# Signals
signal wave_completed(wave_number: int)
signal enemy_spawned(enemy: Enemy)

func _ready():
	add_to_group("enemy_spawner")
	
	# Get player reference
	player = get_tree().get_first_node_in_group("players")
	if not player:
		print("EnemySpawner: Could not find player!")
	else:
		print("EnemySpawner: Player found!")
		# Get experience system from player
		experience_system = player.get_node("Components/ExperienceSystem")
		if experience_system:
			print("EnemySpawner: Experience system found!")
			# Connect to level up signal to update scaling
			experience_system.level_up.connect(_on_player_level_up)
		else:
			print("EnemySpawner: No experience system found!")
	
	# Load enemy scene
	enemy_scene = preload("res://Enemy Stuff/EnemyScenes/enemy.tscn")
	if enemy_scene:
		print("EnemySpawner: Enemy scene loaded!")
	else:
		print("EnemySpawner: Failed to load enemy scene!")
	
	# Initialize scaling
	update_scaling()

func _process(delta):
	if not is_spawning or not player or not player.is_alive():
		return
	
	spawn_timer += delta
	
	# Check if we should spawn an enemy
	if spawn_timer >= current_spawn_interval and get_enemy_count() < current_max_enemies:
		spawn_enemy()
		spawn_timer = 0.0
	
	# Check if wave is complete
	if enemies_spawned_this_wave >= enemies_per_wave and not wave_complete:
		complete_wave()

func spawn_enemy():
	if not enemy_scene or not player:
		print("EnemySpawner: Cannot spawn - missing scene or player")
		return
	
	# Create enemy
	var enemy = enemy_scene.instantiate()
	
	# Set z-index to appear above room but below player
	if enemy is CanvasItem:
		enemy.z_index = 5  # Above room (z_index -10) but below player (z_index 10)
		print("EnemySpawner: Set enemy z_index to: ", enemy.z_index)
	
	get_tree().current_scene.add_child(enemy)
	
	# Position enemy at random location around player
	var spawn_pos = get_random_spawn_position()
	enemy.global_position = spawn_pos
	
	# Apply scaled health and random speed to the enemy
	apply_scaled_health(enemy)
	apply_random_speed(enemy)
	
	# Connect enemy death signal
	enemy.enemy_died.connect(_on_enemy_died)
	
	# Update counters
	enemies_spawned_this_wave += 1
	enemy_spawned.emit(enemy)
	
	print("Spawned enemy at: ", spawn_pos, " with health: ", get_scaled_health(), " and speed: ", get_scaled_speed())
	print("Total enemies in scene: ", get_enemy_count())

func get_random_spawn_position() -> Vector2:
	if not player:
		return Vector2.ZERO
	
	# Generate random position around player
	var angle = randf() * 2 * PI
	var distance = randf_range(spawn_distance * 0.8, spawn_distance * 1.2)
	
	return player.global_position + Vector2(cos(angle), sin(angle)) * distance

func get_enemy_count() -> int:
	return get_tree().get_nodes_in_group("enemies").size()

func complete_wave():
	wave_complete = true
	wave_completed.emit(current_wave)
	
	# Start next wave after delay
	await get_tree().create_timer(5.0).timeout
	start_next_wave()

func start_next_wave():
	current_wave += 1
	enemies_spawned_this_wave = 0
	wave_complete = false
	
	# Increase difficulty
	enemies_per_wave += 2
	
	# Update scaling based on current player level
	update_scaling()
	
	print("Starting wave ", current_wave)

func _on_enemy_died(enemy: Enemy):
	# Enemy died, check if wave is complete
	if wave_complete and get_enemy_count() <= 1:  # Only the dying enemy left
		complete_wave()

func stop_spawning():
	is_spawning = false

func start_spawning():
	is_spawning = true

func update_scaling():
	"""Update enemy scaling based on player level"""
	if not experience_system:
		# Use default values if no experience system
		current_spawn_interval = base_spawn_interval
		current_max_enemies = base_max_enemies
		return
	
	var player_level = experience_system.get_current_level()
	
	# Calculate scaled values
	current_spawn_interval = max(0.1, base_spawn_interval - (player_level - 1) * spawn_interval_scaling)
	current_max_enemies = int(base_max_enemies + (player_level - 1) * max_enemies_scaling)
	
	print("EnemySpawner: Level ", player_level, " - Spawn interval: ", current_spawn_interval, ", Max enemies: ", current_max_enemies)

func _on_player_level_up(new_level: int):
	"""Called when player levels up"""
	print("EnemySpawner: Player leveled up to ", new_level, " - updating scaling")
	update_scaling()

func get_scaled_health() -> int:
	"""Get scaled health for enemies based on player level"""
	if not experience_system:
		return 30  # Default enemy health
	
	var player_level = experience_system.get_current_level()
	var scaled_health = int(30 * pow(health_scaling, player_level - 1))
	return scaled_health

func apply_scaled_health(enemy: Enemy):
	"""Apply scaled health to a newly spawned enemy"""
	var scaled_health = get_scaled_health()
	
	# Get the enemy's health component and update it
	if enemy.get_node("Components/Health"):
		var health_component = enemy.get_node("Components/Health")
		health_component.max_health = scaled_health
		health_component.current_health = scaled_health
		health_component.health_changed.emit(scaled_health, scaled_health)
		print("EnemySpawner: Applied scaled health ", scaled_health, " to enemy")

func get_scaled_speed() -> float:
	"""Get scaled speed for enemies based on player level"""
	if not experience_system:
		return 80.0  # Default enemy speed
	
	var player_level = experience_system.get_current_level()
	var scaled_speed = 80.0 + (player_level - 1) * speed_scaling
	return scaled_speed

func apply_scaled_speed(enemy: Enemy):
	"""Apply scaled speed to a newly spawned enemy"""
	var scaled_speed = get_scaled_speed()
	
	# Get the enemy's movement component and update it
	if enemy.get_node("Components/Movement"):
		var movement_component = enemy.get_node("Components/Movement")
		movement_component.set_move_speed(scaled_speed)
		print("EnemySpawner: Applied scaled speed ", scaled_speed, " to enemy")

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
		print("EnemySpawner: Applied random speed ", random_speed, " to enemy")
	else:
		print("EnemySpawner: ERROR - No movement component found on enemy!")

func get_scaling_info() -> String:
	"""Get a string describing current scaling"""
	if not experience_system:
		return "No scaling (no experience system)"
	
	var player_level = experience_system.get_current_level()
	return "Level %d: Spawn every %.1fs, Max %d enemies, Health %d, Speed %.1f" % [
		player_level, 
		current_spawn_interval, 
		current_max_enemies, 
		get_scaled_health(),
		get_scaled_speed()
	]
