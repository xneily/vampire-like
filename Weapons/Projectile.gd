extends Area2D
class_name Projectile

# Projectile properties
var direction: Vector2
var speed: float
var damage: int
var lifetime: float = 5.0  # Auto-destroy after 5 seconds (reduced from 30)

# Visual
@onready var visual = $Sprite2D
@onready var collision_shape = $CollisionShape2D

# Signals
signal hit_enemy(enemy: Enemy, damage: int)

func _ready():
	# Add to projectiles group for easy management
	add_to_group("projectiles")
	
	# Set up collision detection
	body_entered.connect(_on_body_entered)
	
	# Set up cleanup timer
	setup_cleanup_timer()

func _physics_process(delta):
	# Move projectile
	global_position += direction * speed * delta
	
	# Spin the projectile to look like a throwing knife
	if visual:
		visual.rotation += 10.0 * delta  # Spin 10 radians per second
	
	# Add trail point
	var trail = get_node("Trail")
	if trail:
		trail.add_point(Vector2.ZERO)
		# Keep only last 20 points
		if trail.get_point_count() > 20:
			trail.remove_point(0)
	
	# Update lifetime
	lifetime -= delta
	if lifetime <= 0:
		queue_free()

func setup(dir: Vector2, spd: float, dmg: int):
	direction = dir.normalized()
	speed = spd
	damage = dmg
	
	# Rotate projectile to face direction
	if direction != Vector2.ZERO:
		rotation = direction.angle()  # Point in movement direction
	
	# Set projectile visual properties
	if visual:
		# Use the sprite as-is, no color changes
		visual.modulate = Color.WHITE
		# Set scale to make it visible
		visual.scale = Vector2(1, 1)
	
	# Create a simple trail effect
	create_trail()

func _on_body_entered(body):
	if body is Enemy and body.is_alive():
		# Calculate knockback direction (from projectile to enemy)
		var knockback_direction = (body.global_position - global_position).normalized()
		var knockback_force = 50.0  # Knockback strength (reduced from 200.0)
		
		# Hit an enemy
		hit_enemy.emit(body, damage)
		body.take_damage(damage, knockback_direction, knockback_force)
		
		# Show damage feedback
		show_damage_feedback(damage, body.global_position)
		
		# Trigger camera shake for hit
		trigger_hit_shake()
		
		queue_free()
	elif body is Player:
		# Don't hit player
		pass
	else:
		# Hit something else, destroy projectile
		queue_free()

func show_damage_feedback(damage_amount: int, position: Vector2):
	"""Show damage number at the hit position"""
	var damage_feedback = get_tree().get_first_node_in_group("damage_feedback")
	if damage_feedback and damage_feedback.has_method("show_damage"):
		damage_feedback.show_damage(damage_amount, position)

func create_trail():
	# Create a simple trail effect using a Line2D
	var trail = Line2D.new()
	trail.name = "Trail"
	trail.width = 2.0
	trail.default_color = Color(1, 1, 0, 0.5)
	add_child(trail)
	
	# Add initial point
	trail.add_point(Vector2.ZERO)

func trigger_hit_shake():
	# Find the camera and trigger small shake for hit
	var camera = get_tree().get_first_node_in_group("camera")
	if camera and camera.has_method("shake"):
		camera.shake(5.0, 0.1)  # Small intensity 5, short duration 0.1 seconds

func setup_cleanup_timer():
	"""Set up a timer to ensure projectile is cleaned up"""
	var timer = Timer.new()
	timer.wait_time = lifetime + 1.0  # Give a bit of extra time
	timer.one_shot = true
	timer.timeout.connect(_on_cleanup_timer_timeout)
	add_child(timer)
	timer.start()

func _on_cleanup_timer_timeout():
	"""Force cleanup if projectile hasn't been destroyed"""
	if is_instance_valid(self):
		print("Projectile: Force cleanup after ", lifetime + 1.0, " seconds")
		queue_free()
