extends Node
class_name EnemyMovement

@export var move_speed: float = 80.0

var current_velocity: Vector2 = Vector2.ZERO
var movement_direction: Vector2 = Vector2.ZERO

# Knockback system
var knockback_velocity: Vector2 = Vector2.ZERO
var knockback_damping: float = 0.85  # How quickly knockback fades (higher = more damping)

func _ready():
	pass

func set_direction(direction: Vector2):
	movement_direction = direction.normalized()
	update_velocity()

func set_target_position(target_pos: Vector2):
	var enemy = get_parent().get_parent()  # Components -> Enemy
	if enemy:
		var direction = (target_pos - enemy.global_position).normalized()
		set_direction(direction)

func stop():
	movement_direction = Vector2.ZERO
	current_velocity = Vector2.ZERO

func update_velocity():
	current_velocity = movement_direction * move_speed

func get_velocity() -> Vector2:
	return current_velocity + knockback_velocity

func apply_knockback(direction: Vector2, force: float):
	"""Apply knockback to the enemy"""
	var max_knockback = 100.0  # Maximum knockback velocity
	knockback_velocity = direction.normalized() * min(force, max_knockback)

func update_knockback(delta: float):
	"""Update knockback velocity with damping"""
	knockback_velocity *= knockback_damping
	
	# Stop very small knockback
	if knockback_velocity.length() < 1.0:
		knockback_velocity = Vector2.ZERO

func get_move_speed() -> float:
	return move_speed

func set_move_speed(speed: float):
	move_speed = speed
	update_velocity()
