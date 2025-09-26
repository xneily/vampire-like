extends CharacterBody2D
class_name Enemy

# Component references
@onready var health = $Components/Health
@onready var movement = $Components/Movement  
@onready var combat = $Components/Combat
@onready var ai = $Components/AI

# Core nodes
@onready var sprite = $Sprite2D
@onready var collision_shape = $CollisionShape2D

# Signals
signal enemy_died(enemy: Enemy)

func _ready():
	setup_components()

func _physics_process(delta):
	if not is_alive():
		return
		
	# Let AI component handle behavior
	if ai:
		ai.update_ai(delta)
	else:
		print("No AI component found!")
	
	# Update knockback
	if movement:
		movement.update_knockback(delta)
	
	# Apply movement
	if movement:
		velocity = movement.get_velocity()
	move_and_slide()

func setup_components():
	# Connect component signals
	if health:
		health.died.connect(_on_died)

func _on_died():
	# Stop all systems
	velocity = Vector2.ZERO
	
	# Visual feedback
	handle_death_visuals()
	
	# Drop gem when enemy dies
	drop_gem_on_death()
	
	# Emit signal
	enemy_died.emit(self)
	
	# Remove after brief delay
	await get_tree().create_timer(0.2).timeout
	queue_free()

func handle_death_visuals():
	# Simple fade out
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)

# Public interface methods
func take_damage(amount: int, knockback_direction: Vector2 = Vector2.ZERO, knockback_force: float = 0.0):
	if health:
		health.take_damage(amount, knockback_direction, knockback_force)

func is_alive() -> bool:
	return health.is_alive() if health else false

func get_player_reference() -> Player:
	return ai.get_player() if ai else null

func apply_knockback(direction: Vector2, force: float):
	"""Apply knockback to the enemy"""
	if movement:
		movement.apply_knockback(direction, force)

func drop_gem_on_death():
	"""Drop a gem when this enemy dies"""
	print("Enemy: drop_gem_on_death called for ", name, " at position ", global_position)
	
	var gem_drop_manager = get_tree().get_first_node_in_group("gem_drop_manager")
	if gem_drop_manager and gem_drop_manager.has_method("drop_gem_at_position"):
		# Use default enemy level of 1 for now
		var enemy_level = 1
		
		print("Enemy: Dropping gem for enemy at level ", enemy_level)
		gem_drop_manager.drop_gem_at_position(global_position, enemy_level)
	else:
		print("Enemy: ERROR - No gem drop manager found!")
