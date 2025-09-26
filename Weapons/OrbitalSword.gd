extends WeaponSystem
class_name OrbitalSword

# Orbital sword properties
@export var orbit_radius: float = 30.0  # Much closer to player
@export var orbit_speed: float = 0.5  # Rotations per second
@export var angle_offset: float = 0.0  # Starting angle offset for this sword

# State
var current_angle: float = 0.0
var damage_area: Area2D
var sword_sprite: Sprite2D
var enemies_in_range: Array[Enemy] = []  # Track enemies currently in range
var damage_timer: float = 0.0
var damage_interval: float = 0.1  # Damage every 0.1 seconds

# Hit effect
var hit_tween: Tween
var original_scale: Vector2 = Vector2(6, 6)

func _ready():
	print("OrbitalSword: _ready() called")
	
	# Call parent _ready to set up player reference and other basics
	super._ready()
	
	# Set orbital sword defaults
	damage = 15  # Base damage for orbital sword
	fire_rate = 0.0  # Not used for orbital weapons
	range = 0.0  # Not used for orbital weapons
	
	print("OrbitalSword: Set defaults - damage: ", damage, " orbit_radius: ", orbit_radius)
	
	# Get references to nodes
	sword_sprite = $SwordSprite
	damage_area = $DamageArea
	
	if not sword_sprite:
		print("OrbitalSword: ERROR - Could not find SwordSprite node!")
		return
	
	if not damage_area:
		print("OrbitalSword: ERROR - Could not find DamageArea node!")
		return
	
	# Set up collision detection
	setup_collision_detection()

func _process(delta):
	# Override parent _process to handle orbital behavior
	if not player or not player.is_alive():
		return
	
	# Update orbit position
	update_orbit_position(delta)
	
	# Update damage dealing
	update_damage_dealing(delta)

func fire_at_target(target: Enemy):
	# Not used for orbital weapons
	pass

func setup_collision_detection():
	"""Set up collision detection for the damage area"""
	if not damage_area:
		print("OrbitalSword: Could not find DamageArea node!")
		return
	
	# Set collision layers and masks
	damage_area.collision_layer = 0  # Doesn't collide with anything
	damage_area.collision_mask = 8   # Detects enemies (layer 8)
	
	# Enable monitoring
	damage_area.monitoring = true
	damage_area.monitorable = false
	
	# Connect signals
	damage_area.body_entered.connect(_on_damage_area_body_entered)
	damage_area.body_exited.connect(_on_damage_area_body_exited)
	
	# Force update the collision detection
	damage_area.force_update_transform()
	
	print("OrbitalSword: Collision layer: ", damage_area.collision_layer, " mask: ", damage_area.collision_mask, " monitoring: ", damage_area.monitoring)
	print("OrbitalSword: Collision detection set up")
	
	# Debug: Check if collision shape exists
	var collision_shape = damage_area.get_node("CollisionShape2D")
	if collision_shape:
		print("OrbitalSword: Collision shape found, radius: ", collision_shape.shape.radius if collision_shape.shape is CircleShape2D else "not circle")
	else:
		print("OrbitalSword: ERROR - No CollisionShape2D found in DamageArea!")

func update_orbit_position(delta: float):
	"""Update the sword's orbital position around the player"""
	if not player:
		print("OrbitalSword: Missing player")
		return
	
	# Update angle
	current_angle += orbit_speed * 1.0 * PI * delta
	
	# Calculate position with angle offset
	var total_angle = current_angle + angle_offset
	var offset = Vector2(cos(total_angle), sin(total_angle)) * orbit_radius
	self.global_position = player.global_position + offset
	
	# Debug: Print the actual distance
	var actual_distance = self.global_position.distance_to(player.global_position)
	if Engine.get_process_frames() % 60 == 0:  # Every 60 frames
		print("OrbitalSword: Orbit radius: ", orbit_radius, " Actual distance: ", actual_distance)
	
	# Calculate rotation for the sword to face the direction of movement
	var next_angle = total_angle + orbit_speed * 2.0 * PI * delta * 10
	var next_offset = Vector2(cos(next_angle), sin(next_angle)) * orbit_radius
	var direction = (next_offset - offset).normalized()
	self.rotation = direction.angle()
	
	# Debug: Print position every 300 frames (about once per 5 seconds)
	if Engine.get_process_frames() % 300 == 0:
		print("OrbitalSword: Position: ", self.global_position, " Angle offset: ", angle_offset)
		debug_check_nearby_enemies()

func update_damage_dealing(delta: float):
	"""Handle damage dealing to enemies in collision area"""
	# Clean up dead enemies from range list
	cleanup_dead_enemies()
	
	# Update damage timer
	damage_timer += delta
	
	# Deal damage at intervals
	if damage_timer >= damage_interval:
		damage_timer = 0.0
		deal_damage_to_colliding_enemies()

func deal_damage_to_colliding_enemies():
	"""Deal damage to enemies currently in the collision area"""
	if not player:
		print("OrbitalSword: Cannot deal damage - missing player")
		return
	
	# Get effective damage from player stats
	var effective_damage = damage
	var player_stats = player.get_node("Components/PlayerStats")
	if player_stats:
		effective_damage = player_stats.get_effective_damage(damage)
		# Debug: Print damage calculation every 300 frames (about every 5 seconds)
		if Engine.get_process_frames() % 300 == 0:
			print("OrbitalSword: Base damage: ", damage, " -> Effective damage: ", effective_damage, " (with player stats)")
	else:
		if Engine.get_process_frames() % 300 == 0:
			print("OrbitalSword: No player stats found, using base damage: ", damage)
	
	# Deal damage to all enemies currently in range
	for enemy in enemies_in_range:
		if enemy and is_instance_valid(enemy) and enemy.is_alive():
			# Calculate knockback direction (from sword to enemy)
			var knockback_direction = (enemy.global_position - self.global_position).normalized()
			var knockback_force = 30.0  # Light knockback for orbital weapons
			
			# Deal damage as integer
			var damage_amount = int(effective_damage)
			enemy.take_damage(damage_amount, knockback_direction, knockback_force)
			
			# Debug: Print damage occasionally
			if Engine.get_process_frames() % 60 == 0:  # Every 60 frames (about once per second)
				print("OrbitalSword: Dealing ", damage_amount, " damage to ", enemy.name)
			
			# Show damage feedback
			show_damage_feedback(damage_amount, enemy.global_position)
			trigger_hit_shake()
			trigger_hit_effect()

func cleanup_dead_enemies():
	"""Remove dead or invalid enemies from the range list"""
	var enemies_to_remove = []
	for enemy in enemies_in_range:
		if not enemy or not is_instance_valid(enemy) or not enemy.is_alive():
			enemies_to_remove.append(enemy)
	
	for enemy in enemies_to_remove:
		enemies_in_range.erase(enemy)
	
	if enemies_to_remove.size() > 0:
		print("OrbitalSword: Cleaned up ", enemies_to_remove.size(), " dead enemies. Remaining: ", enemies_in_range.size())

func debug_check_nearby_enemies():
	"""Debug function to check for enemies near the sword"""
	if not sword_sprite:
		return
	
	var space_state = get_tree().current_scene.get_world_2d().direct_space_state
	var query = PhysicsShapeQueryParameters2D.new()
	var circle_shape = CircleShape2D.new()
	circle_shape.radius = 60.0  # Check in a 60 pixel radius
	query.shape = circle_shape
	query.transform = Transform2D(0, self.global_position)
	query.collision_mask = 8  # Enemy layer
	
	var results = space_state.intersect_shape(query)
	print("OrbitalSword: DEBUG - Found ", results.size(), " enemies within 60 pixels")
	
	for result in results:
		var body = result.collider
		if body is Enemy:
			print("OrbitalSword: DEBUG - Enemy found: ", body.name, " at distance: ", self.global_position.distance_to(body.global_position))

func _on_damage_area_body_entered(body):
	"""Called when a body enters the damage area"""
	print("OrbitalSword: Body entered damage area: ", body.name, " (", body.get_class(), ")")
	print("OrbitalSword: Body is Enemy: ", body is Enemy, " is_alive: ", body.is_alive() if body.has_method("is_alive") else "no is_alive method")
	if body is Enemy and body.is_alive():
		print("OrbitalSword: Enemy entered damage area: ", body.name)
		if not enemies_in_range.has(body):
			enemies_in_range.append(body)
			print("OrbitalSword: Added enemy to range list. Total enemies: ", enemies_in_range.size())
	else:
		print("OrbitalSword: Non-enemy body entered: ", body.name, " is Enemy: ", body is Enemy)

func _on_damage_area_body_exited(body):
	"""Called when a body exits the damage area"""
	print("OrbitalSword: Body exited damage area: ", body.name, " (", body.get_class(), ")")
	if body is Enemy:
		print("OrbitalSword: Enemy exited damage area: ", body.name)
		enemies_in_range.erase(body)
		print("OrbitalSword: Removed enemy from range list. Total enemies: ", enemies_in_range.size())

func show_damage_feedback(damage_amount: int, position: Vector2):
	"""Show damage feedback"""
	var damage_feedback = get_tree().get_first_node_in_group("damage_feedback")
	if damage_feedback and damage_feedback.has_method("show_damage"):
		damage_feedback.show_damage(damage_amount, position, false)

func trigger_hit_shake():
	"""Trigger camera shake on hit"""
	var camera = get_tree().get_first_node_in_group("camera")
	if camera and camera.has_method("shake"):
		camera.shake(0.1, 5.0)

func trigger_hit_effect():
	"""Trigger visual effect when sword hits an enemy"""
	if not sword_sprite:
		return
	
	# Kill any existing tween
	if hit_tween:
		hit_tween.kill()
	
	# Create new tween
	hit_tween = create_tween()
	hit_tween.set_parallel(true)  # Allow multiple properties to animate simultaneously
	
	# Scale effect: grow then shrink back
	hit_tween.tween_property(sword_sprite, "scale", original_scale * 1.3, 0.1)
	hit_tween.tween_property(sword_sprite, "scale", original_scale, 0.2).set_delay(0.1)
	
	# Color flash effect: flash white then back to normal
	hit_tween.tween_property(sword_sprite, "modulate", Color.WHITE, 0.05)
	hit_tween.tween_property(sword_sprite, "modulate", Color(1.2, 1.2, 1.0, 1.0), 0.1).set_delay(0.05)
	hit_tween.tween_property(sword_sprite, "modulate", Color.WHITE, 0.15).set_delay(0.15)
	
	print("OrbitalSword: Hit effect triggered")
