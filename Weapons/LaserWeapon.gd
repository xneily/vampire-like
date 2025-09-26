extends WeaponSystem
class_name LaserWeapon

# Laser-specific properties
@export var beam_width: float = 4.0  # Reduced from 8.0
@export var beam_color: Color = Color.CYAN

# Laser state
var is_firing: bool = false
var current_beam: Line2D = null
var laser_cooldown: float = 0.0
var laser_duration: float = 0.5  # How long laser stays active (reduced from 1.0)

func _ready():
	# Call parent _ready to set up player reference and other basics
	super._ready()
	
	# Set laser-specific defaults (heavily nerfed for balance)
	damage = 5  # Further reduced from 8
	fire_rate = 0.3  # Further reduced from 0.5 (fires every 3.3 seconds)
	range = 400.0  # Further reduced from 500.0

func _process(delta):
	# Override parent _process to handle laser-specific behavior
	if not can_fire or not player or not player.is_alive():
		stop_firing()
		return
	
	# Update timers
	fire_timer += delta
	laser_cooldown -= delta
	
	# Get effective fire rate from player stats
	var effective_fire_rate = fire_rate
	var player_stats = player.get_node("Components/PlayerStats")
	if player_stats:
		effective_fire_rate = player_stats.get_effective_fire_rate(fire_rate)
	
	# Check if we can fire (with cooldown)
	if fire_timer >= 1.0 / effective_fire_rate and laser_cooldown <= 0:
		# Find nearest enemy
		var nearest_enemy = find_nearest_enemy()
		if nearest_enemy and is_enemy_in_range(nearest_enemy):
			start_firing(nearest_enemy)
		else:
			stop_firing()
	
	# Update beam if firing
	if is_firing:
		update_beam()
		# Check if laser duration is over
		if fire_timer >= laser_duration:
			stop_firing()
			laser_cooldown = 1.0  # 1 second cooldown between lasers (increased from 0.5)

func fire_at_target(target: Enemy):
	# Override parent fire_at_target to prevent projectile creation
	# Laser handles its own firing in _process
	pass

# Use parent class methods for find_nearest_enemy and is_enemy_in_range

func start_firing(target: Enemy):
	if is_firing:
		return
	
	is_firing = true
	create_beam(target)

func stop_firing():
	if not is_firing:
		return
	
	is_firing = false
	if current_beam:
		current_beam.queue_free()
		current_beam = null

func create_beam(target: Enemy):
	# Create a laser beam visual
	current_beam = Line2D.new()
	current_beam.name = "LaserBeam"
	current_beam.width = beam_width
	current_beam.default_color = beam_color
	current_beam.add_point(Vector2.ZERO)
	
	# Add to scene
	get_tree().current_scene.add_child(current_beam)
	
	# Position beam
	update_beam()

func update_beam():
	if not is_firing or not current_beam or not player:
		return
	
	# Find nearest enemy
	var nearest_enemy = find_nearest_enemy()
	if not nearest_enemy or not is_enemy_in_range(nearest_enemy):
		stop_firing()
		return
	
	# Update beam position and direction
	var direction = (nearest_enemy.global_position - player.global_position).normalized()
	var beam_end = direction * range
	
	# Clear and update beam points
	current_beam.clear_points()
	current_beam.add_point(player.global_position)
	current_beam.add_point(player.global_position + beam_end)
	
	# Deal damage to enemies in the beam path
	deal_beam_damage(nearest_enemy)

func deal_beam_damage(target: Enemy):
	if not target or not target.is_alive():
		return
	
	# Get effective damage from player stats (heavily reduced for balance)
	var effective_damage = damage / 3  # One-third damage per tick
	var player_stats = player.get_node("Components/PlayerStats")
	if player_stats:
		effective_damage = player_stats.get_effective_damage(effective_damage)
	
	# Deal damage
	target.take_damage(effective_damage)
	
	# Show damage feedback
	show_damage_feedback(effective_damage, target.global_position)
	
	# Trigger camera shake
	trigger_hit_shake()
	
	# Reset fire timer for continuous damage
	fire_timer = 0.0

func show_damage_feedback(damage_amount: int, position: Vector2):
	"""Show damage number at the hit position"""
	var damage_feedback = get_tree().get_first_node_in_group("damage_feedback")
	if damage_feedback and damage_feedback.has_method("show_damage"):
		damage_feedback.show_damage(damage_amount, position)

func trigger_hit_shake():
	# Find the camera and trigger small shake for hit
	var camera = get_tree().get_first_node_in_group("camera")
	if camera and camera.has_method("shake"):
		camera.shake(3.0, 0.05)  # Small intensity, very short duration

# Use parent class upgrade methods
