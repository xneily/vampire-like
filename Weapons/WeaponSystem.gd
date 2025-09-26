extends Node
class_name WeaponSystem

# Weapon data
@export var damage: int = 10
@export var fire_rate: float = 2.0  # Shots per second
@export var projectile_speed: float = 500.0
@export var range: float = 600.0

# State
var fire_timer: float = 0.0
var can_fire: bool = true

# References
var player: Player
var projectile_scene: PackedScene

# Signals
signal weapon_fired(projectile: Projectile)

func _ready():
	# Get player reference - try different paths
	player = get_parent() as Player
	if not player:
		player = get_parent().get_parent() as Player
	if not player:
		# Try to find player in the scene tree
		player = get_tree().get_first_node_in_group("players")
	if not player:
		print("WeaponSystem: Could not find player reference!")
	
	# Load projectile scene
	projectile_scene = preload("res://Weapons/Projectile.tscn")
	if not projectile_scene:
		print("WeaponSystem: Failed to load projectile scene!")
	
	# Create debug range indicator
	create_range_indicator()
	
	# Test projectile firing in all directions
	call_deferred("test_projectile_directions")
	
	# Add a simple test to fire projectiles manually
	call_deferred("add_manual_test")

func _process(delta):
	if not can_fire or not player or not player.is_alive():
		return
	
	# Manual test - fire projectiles with SPACE
	if Input.is_action_just_pressed("ui_accept"):
		test_fire_projectile()
	
	# Update fire timer
	fire_timer += delta
	
	# Get effective fire rate from player stats
	var effective_fire_rate = fire_rate
	var player_stats = player.get_node("Components/PlayerStats")
	if player_stats:
		effective_fire_rate = player_stats.get_effective_fire_rate(fire_rate)
	
	# Check if we can fire
	if fire_timer >= 1.0 / effective_fire_rate:
		# Find nearest enemy
		var nearest_enemy = find_nearest_enemy()
		if nearest_enemy and is_enemy_in_range(nearest_enemy):
			fire_at_target(nearest_enemy)

func find_nearest_enemy() -> Enemy:
	var enemies = get_tree().get_nodes_in_group("enemies")
	
	if enemies.is_empty():
		return null
	
	var nearest_enemy: Enemy = null
	var nearest_distance = range + 1.0
	
	for enemy in enemies:
		if enemy is Enemy and enemy.is_alive():
			var distance = player.global_position.distance_to(enemy.global_position)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest_enemy = enemy
	
	return nearest_enemy

func is_enemy_in_range(enemy: Enemy) -> bool:
	if not enemy or not player:
		return false
	
	# Get effective range from player stats
	var effective_range = range
	var player_stats = player.get_node("Components/PlayerStats")
	if player_stats:
		effective_range = player_stats.get_effective_range(range)
	
	return player.global_position.distance_to(enemy.global_position) <= effective_range

func has_line_of_sight(from: Vector2, to: Vector2) -> bool:
	"""Check if there's a clear line of sight between two points"""
	# Create a space state query
	var space_state = get_tree().current_scene.get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(from, to)
	
	# Only check for walls (collision layer 2)
	query.collision_mask = 2
	query.exclude = [player]  # Exclude player from raycast
	
	# Perform the raycast
	var result = space_state.intersect_ray(query)
	
	# If no collision, we have line of sight
	return result.is_empty()

func fire_at_target(target: Enemy):
	if not projectile_scene or not player:
		print("WeaponSystem: Cannot fire - missing projectile scene or player")
		return
	
	# Check line of sight before firing
	if not has_line_of_sight(player.global_position, target.global_position):
		print("WeaponSystem: No line of sight to target")
		return
	
	# Calculate direction to target
	var direction = (target.global_position - player.global_position).normalized()
	
	# Create projectile
	var projectile = projectile_scene.instantiate()
	
	# Set z-index to appear above enemies but below player
	if projectile is CanvasItem:
		projectile.z_index = 8  # Above enemies (z_index 5) but below player (z_index 10)
		print("WeaponSystem: Set projectile z_index to: ", projectile.z_index)
	
	get_tree().current_scene.add_child(projectile)
	
	# Position projectile slightly away from player to avoid collision
	projectile.global_position = player.global_position + direction * 20
	
	# Get effective damage from player stats
	var effective_damage = damage
	var player_stats = player.get_node("Components/PlayerStats")
	if player_stats:
		effective_damage = player_stats.get_effective_damage(damage)
	
	# Set projectile properties with basic gun color
	projectile.setup(direction, projectile_speed, effective_damage)
	
	# Reset fire timer
	fire_timer = 0.0
	
	# Emit signal
	weapon_fired.emit(projectile)

func upgrade_damage(amount: int):
	damage += amount

func upgrade_fire_rate(amount: float):
	fire_rate += amount

func upgrade_range(amount: float):
	range += amount

func create_range_indicator():
	# Create a debug circle to show weapon range
	var line = Line2D.new()
	line.name = "RangeIndicator"
	line.width = 2.0
	line.default_color = Color(1, 0, 0, 0.5)  # Semi-transparent red
	
	# Create circle points
	var points = PackedVector2Array()
	var segments = 32
	for i in range(segments + 1):
		var angle = (i * 2 * PI) / segments
		var x = cos(angle) * range
		var y = sin(angle) * range
		points.append(Vector2(x, y))
	
	line.points = points
	
	# Add to player so it follows them
	if player:
		player.add_child(line)

func test_projectile_directions():
	# Test firing projectiles in all 4 directions
	if not projectile_scene or not player:
		return
	
	print("Testing projectile directions...")
	
	# Fire in 4 directions with delay
	var directions = [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]
	
	for i in range(directions.size()):
		await get_tree().create_timer(0.5).timeout
		var projectile = projectile_scene.instantiate()
		
		# Set z-index to appear above enemies but below player
		if projectile is CanvasItem:
			projectile.z_index = 8  # Above enemies (z_index 5) but below player (z_index 10)
		
		get_tree().current_scene.add_child(projectile)
		projectile.global_position = player.global_position + directions[i] * 20
		projectile.setup(directions[i], projectile_speed, damage)
		print("Fired projectile in direction: ", directions[i])

func add_manual_test():
	# Add a simple test to fire projectiles with keyboard
	print("Manual test added - press SPACE to fire projectiles")

func test_fire_projectile():
	# Fire a projectile in a random direction for testing
	if not projectile_scene or not player:
		return
	
	var random_direction = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
	var projectile = projectile_scene.instantiate()
	
	# Set z-index to appear above enemies but below player
	if projectile is CanvasItem:
		projectile.z_index = 8  # Above enemies (z_index 5) but below player (z_index 10)
	
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = player.global_position + random_direction * 20
	projectile.setup(random_direction, projectile_speed, damage)
	print("Manual test - fired projectile in direction: ", random_direction)
