extends Node
class_name EnemyHealth

@export var max_health: int = 30
var current_health: int
var is_dead: bool = false

# Signals
signal health_changed(current: int, maximum: int)
signal damage_taken(damage_amount: int)
signal died

func _ready():
	current_health = max_health
	health_changed.emit(current_health, max_health)

func take_damage(amount: int, knockback_direction: Vector2 = Vector2.ZERO, knockback_force: float = 0.0) -> bool:
	if is_dead:
		return false
	
	current_health = max(0, current_health - amount)
	
	# Visual feedback
	show_damage_feedback()
	
	# Apply knockback if specified
	if knockback_direction != Vector2.ZERO and knockback_force > 0.0:
		apply_knockback(knockback_direction, knockback_force)
	
	# Emit signals
	damage_taken.emit(amount)
	health_changed.emit(current_health, max_health)
	
	# Check for death
	if current_health <= 0:
		die()
	
	return true

func die():
	if is_dead:
		return
	
	is_dead = true
	died.emit()

func is_alive() -> bool:
	return not is_dead

func get_current_health() -> int:
	return current_health

func get_max_health() -> int:
	return max_health

func apply_knockback(direction: Vector2, force: float):
	"""Apply knockback to the enemy"""
	var enemy = get_parent().get_parent()  # Components -> Enemy
	if enemy and enemy.has_method("apply_knockback"):
		enemy.apply_knockback(direction, force)

func show_damage_feedback():
	# Flash red briefly
	var enemy = get_parent().get_parent()  # Components -> Enemy
	if enemy:
		enemy.modulate = Color.RED
		await get_tree().create_timer(0.1).timeout
		if enemy and is_instance_valid(enemy):
			enemy.modulate = Color.WHITE
