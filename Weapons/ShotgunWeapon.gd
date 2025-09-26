extends WeaponSystem
class_name ShotgunWeapon

# Shotgun-specific properties
@export var pellet_count: int = 5
@export var spread_angle: float = 30.0  # Degrees

func _ready():
	# Call parent _ready to set up player reference and projectile scene
	super._ready()
	
	# Wait a frame to ensure player is fully initialized
	await get_tree().process_frame
	
	print("ShotgunWeapon: READY! Pellet count: ", pellet_count, " Spread: ", spread_angle, " Damage: ", damage, " Fire rate: ", fire_rate)
	print("ShotgunWeapon: Player reference: ", player)
	
	# Test fire immediately to see if it works
	if player:
		call_deferred("test_fire_shotgun")
	else:
		print("ShotgunWeapon: ERROR - No player reference!")

func _process(delta):
	# Override parent _process to handle our own firing logic
	if not can_fire or not player or not player.is_alive():
		return
	
	# Manual test - fire projectiles with ENTER
	if Input.is_action_just_pressed("ui_accept"):
		print("ShotgunWeapon: DEBUG - Manual test triggered!")
		test_fire_shotgun()
	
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
			print("ShotgunWeapon: Auto-firing at enemy!")
			fire_at_target(nearest_enemy)

func fire_at_target(target: Enemy):
	"""Override to fire multiple pellets in a spread"""
	if not projectile_scene or not player:
		print("ShotgunWeapon: Cannot fire - missing projectile scene or player")
		return
	
	if not target:
		print("ShotgunWeapon: Cannot fire - no target")
		return
	
	# Calculate base direction to target
	var base_direction = (target.global_position - player.global_position).normalized()
	
	# Get effective damage from player stats
	var effective_damage = damage
	var player_stats = player.get_node("Components/PlayerStats")
	if player_stats:
		effective_damage = player_stats.get_effective_damage(damage)
	
	# Fire multiple pellets
	for i in range(pellet_count):
		# Calculate spread angle for this pellet
		# For 5 pellets: i=0,1,2,3,4 -> offset = -30, -15, 0, 15, 30 degrees
		var angle_offset = (float(i) / float(pellet_count - 1) - 0.5) * spread_angle
		var pellet_direction = base_direction.rotated(deg_to_rad(angle_offset))
		
		# Create projectile
		var projectile = projectile_scene.instantiate()
		
		# Set z-index to appear above enemies but below player
		if projectile is CanvasItem:
			projectile.z_index = 8  # Above enemies (z_index 5) but below player (z_index 10)
			print("ShotgunWeapon: Set projectile z_index to: ", projectile.z_index)
		
		get_tree().current_scene.add_child(projectile)
		
		# Position projectile slightly away from player
		projectile.global_position = player.global_position + pellet_direction * 20
		
		# Setup projectile with shotgun color
		projectile.setup(pellet_direction, projectile_speed, effective_damage)
		
		# Make shotgun pellets bigger
		if projectile.get_node("ColorRect"):
			var color_rect = projectile.get_node("ColorRect")
			color_rect.size = Vector2(16, 16)  # Make pellets bigger
		
		print("ShotgunWeapon: Created pellet ", i + 1, " at ", projectile.global_position)
	
	# Reset fire timer
	fire_timer = 0.0
	
	# Emit signal
	weapon_fired.emit(null)  # No specific projectile for shotgun

func test_fire_shotgun():
	"""Test function to manually fire the shotgun"""
	print("ShotgunWeapon: TEST - Manually firing shotgun!")
	
	if not player:
		print("ShotgunWeapon: TEST - ERROR - No player reference!")
		return
	
	# Find any enemy to test with
	var enemies = get_tree().get_nodes_in_group("enemies")
	if enemies.size() > 0:
		var test_enemy = enemies[0]
		print("ShotgunWeapon: TEST - Firing at test enemy: ", test_enemy.name)
		fire_at_target(test_enemy)
	else:
		print("ShotgunWeapon: TEST - No enemies found, firing in default direction")
		# Fire in a default direction (up) - create a simple test target
		fire_in_direction(Vector2(0, -1))

func fire_in_direction(direction: Vector2):
	"""Fire shotgun in a specific direction (for testing)"""
	if not projectile_scene or not player:
		print("ShotgunWeapon: Cannot fire - missing projectile scene or player")
		return
	
	# Get effective damage from player stats
	var effective_damage = damage
	var player_stats = player.get_node("Components/PlayerStats")
	if player_stats:
		effective_damage = player_stats.get_effective_damage(damage)
	
	# Fire multiple pellets
	for i in range(pellet_count):
		# Calculate spread angle for this pellet
		var angle_offset = (float(i) / float(pellet_count - 1) - 0.5) * spread_angle
		var pellet_direction = direction.rotated(deg_to_rad(angle_offset))
		
		# Create projectile
		var projectile = projectile_scene.instantiate()
		
		# Set z-index to appear above enemies but below player
		if projectile is CanvasItem:
			projectile.z_index = 8  # Above enemies (z_index 5) but below player (z_index 10)
			print("ShotgunWeapon: Set projectile z_index to: ", projectile.z_index)
		
		get_tree().current_scene.add_child(projectile)
		
		# Position projectile slightly away from player
		projectile.global_position = player.global_position + pellet_direction * 20
		
		# Setup projectile with shotgun color
		projectile.setup(pellet_direction, projectile_speed, effective_damage)
		
		# Make shotgun pellets bigger
		if projectile.get_node("ColorRect"):
			var color_rect = projectile.get_node("ColorRect")
			color_rect.size = Vector2(16, 16)  # Make pellets bigger
	
	# Reset fire timer
	fire_timer = 0.0
	
	# Emit signal
	weapon_fired.emit(null)
