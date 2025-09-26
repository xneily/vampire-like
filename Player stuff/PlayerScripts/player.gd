extends CharacterBody2D
class_name Player

# Component references
@onready var input_handler = $Components/InputHandler
@onready var stats = $Components/Stats
@onready var combat = $Components/Combat
@onready var experience_system = $Components/ExperienceSystem
@onready var weapon_manager = $Components/WeaponManager
@onready var player_stats = $Components/PlayerStats

# Base movement speed - will be modified by stats later
const BASE_SPEED = 200.0

# Walk animation
var walk_tween: Tween
var is_walking: bool = false
var walk_sway_amount: float = 2.0  # How much to sway left/right (reduced from 3.0)
var walk_sway_speed: float = 4.0   # How fast to sway (reduced from 8.0)
var walk_offset: float = 0.0       # Current walk offset
var walk_rotation: float = 0.0     # Current walk rotation
var walk_rotation_amount: float = 0.05  # How much to rotate left/right (reduced from 0.1)

func _ready():
	add_to_group("player")
	add_to_group("players")
	setup_components()
	connect_to_enemy_deaths()

func _physics_process(delta):
	handle_movement(delta)

func _input(event):
	# Debug: Test level up with SPACE key
	if OS.is_debug_build() and event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		print("Player: DEBUG - Manually triggering level up")
		if experience_system:
			experience_system.perform_level_up()
		else:
			print("Player: ERROR - No experience system found!")

func setup_components():
	# Let components initialize and get references to each other if needed
	# This is where we'd set up any component-to-component communication
	
	# Connect to experience system level up signal
	if experience_system:
		experience_system.level_up.connect(_on_level_up)

func connect_to_enemy_deaths():
	print("Player: connect_to_enemy_deaths called")
	
	# Connect to all existing enemies
	var enemies = get_tree().get_nodes_in_group("enemies")
	print("Player: Found ", enemies.size(), " enemies in 'enemies' group")
	for enemy in enemies:
		print("Player: Connecting to enemy: ", enemy.name)
		if enemy.has_signal("enemy_died"):
			enemy.enemy_died.connect(_on_enemy_died)
			print("Player: Connected to enemy death signal for: ", enemy.name)
		else:
			print("Player: Enemy ", enemy.name, " has no enemy_died signal")
	
	# Connect to future enemies via the spawner
	var spawner = get_tree().get_first_node_in_group("enemy_spawner")
	if spawner and spawner.has_signal("enemy_spawned"):
		spawner.enemy_spawned.connect(_on_enemy_spawned)
		print("Player: Connected to enemy_spawned signal")
	else:
		print("Player: No enemy spawner found or no enemy_spawned signal")

func _on_enemy_spawned(enemy: Enemy):
	# Connect to the newly spawned enemy
	if enemy.has_signal("enemy_died"):
		enemy.enemy_died.connect(_on_enemy_died)

func _on_enemy_died(enemy: Enemy):
	print("Player: _on_enemy_died called for enemy: ", enemy.name, " at position: ", enemy.global_position)
	
	# Give XP when enemy dies
	print("Player: Enemy died, giving XP...")
	if experience_system:
		var xp_gained = 15  # Base XP per enemy kill (increased from 10)
		experience_system.gain_xp(xp_gained)
		print("Player: XP given to experience system")
		
		# Show XP feedback
		show_xp_feedback(xp_gained, enemy.global_position)
	else:
		print("Player: ERROR - No experience system found!")
	
	# Note: Gem dropping is now handled directly by the enemy when it dies

func _on_level_up(new_level: int):
	"""Called when player levels up - show scaling info"""
	print("Player: Leveled up to ", new_level, "!")
	
	# Show XP requirements info
	if experience_system and experience_system.has_method("get_xp_requirements_info"):
		print("XP Requirements:\n", experience_system.get_xp_requirements_info())
	
	# Show enemy scaling info
	var spawner = get_tree().get_first_node_in_group("enemy_spawner")
	if spawner and spawner.has_method("get_scaling_info"):
		print("Enemy Scaling: ", spawner.get_scaling_info())

func show_xp_feedback(amount: int, position: Vector2):
	"""Show XP gain feedback"""
	var damage_feedback = get_tree().get_first_node_in_group("damage_feedback")
	if damage_feedback and damage_feedback.has_method("show_xp"):
		damage_feedback.show_xp(amount, position)


func handle_movement(delta):
	# Get input direction from InputHandler (this includes strength/magnitude)
	var input_vector = input_handler.get_movement_input()
	
	# Get effective speed from player stats
	var effective_speed = BASE_SPEED
	if player_stats:
		effective_speed = player_stats.get_effective_speed()
	
	# Apply movement - input_vector.length() gives us the speed multiplier (0.0 to 1.0)
	velocity = input_vector * effective_speed
	
	# Move and slide with wall sliding enabled
	move_and_slide()
	
	# Handle wall sliding - if we hit a wall, allow sliding along it
	if is_on_wall() and input_vector.length() > 0:
		# Get the wall normal
		var wall_normal = get_wall_normal()
		if wall_normal != Vector2.ZERO:
			# Calculate the slide direction (perpendicular to wall normal)
			var slide_direction = Vector2(-wall_normal.y, wall_normal.x)
			
			# If we're trying to move along the wall, allow it
			if input_vector.dot(slide_direction) > 0:
				# Apply some velocity in the slide direction
				velocity = slide_direction * effective_speed * 0.7  # 70% speed when sliding
				move_and_slide()
	
	# Handle walk animation
	update_walk_animation(input_vector)

func update_walk_animation(input_vector: Vector2):
	"""Update the walk animation based on movement input"""
	var was_walking = is_walking
	is_walking = input_vector.length() > 0.1  # Consider walking if input is significant
	
	# Start walk animation if we just started walking
	if is_walking and not was_walking:
		start_walk_animation()
	# Stop walk animation if we just stopped walking
	elif not is_walking and was_walking:
		stop_walk_animation()

func start_walk_animation():
	"""Start the walking sway animation"""
	if walk_tween:
		walk_tween.kill()
	
	walk_tween = create_tween()
	walk_tween.set_loops()  # Loop infinitely
	walk_tween.parallel().tween_method(update_walk_offset, -walk_sway_amount, walk_sway_amount, 1.0 / walk_sway_speed)
	walk_tween.parallel().tween_method(update_walk_rotation, -walk_rotation_amount, walk_rotation_amount, 1.0 / walk_sway_speed)
	walk_tween.parallel().tween_method(update_walk_offset, walk_sway_amount, -walk_sway_amount, 1.0 / walk_sway_speed)
	walk_tween.parallel().tween_method(update_walk_rotation, walk_rotation_amount, -walk_rotation_amount, 1.0 / walk_sway_speed)

func stop_walk_animation():
	"""Stop the walking sway animation and return to center"""
	if walk_tween:
		walk_tween.kill()
		walk_tween = null
	
	# Smoothly return to center position and rotation
	var return_tween = create_tween()
	return_tween.parallel().tween_method(update_walk_offset, walk_offset, 0.0, 0.2)
	return_tween.parallel().tween_method(update_walk_rotation, walk_rotation, 0.0, 0.2)

func update_walk_offset(offset: float):
	"""Update the walk offset and apply it to the sprite"""
	walk_offset = offset
	# Apply the offset to the sprite's position
	if $Sprite2D:
		$Sprite2D.position.x = walk_offset

func update_walk_rotation(rotation: float):
	"""Update the walk rotation and apply it to the sprite"""
	walk_rotation = rotation
	# Apply the rotation to the sprite
	if $Sprite2D:
		$Sprite2D.rotation = rotation


# Public methods for components to communicate through the player
func take_damage(amount: int):
	print("Player: Taking damage - ", amount)
	if player_stats:
		player_stats.take_damage(amount)

func get_player_stats():
	return stats

func is_alive() -> bool:
	return player_stats.is_alive() if player_stats else false
