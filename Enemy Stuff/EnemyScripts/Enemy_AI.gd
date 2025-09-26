extends Node
class_name EnemyAI

# AI behavior type
enum AIType {
	CHASER,    # Follows player directly
	PATROL,    # Patrols area, chases when player is near
	TURRET,    # Stays still, shoots at player
	CUSTOM     # Override update_ai for custom behavior
}

@export var ai_type: AIType = AIType.CHASER
@export var detection_range: float = 200.0
@export var chase_range: float = 300.0

# References
var player: Player
var movement_component: EnemyMovement

# AI state
var current_state: String = "seeking"
var last_player_position: Vector2

func _ready():
	find_player()
	get_movement_component()

func find_player():
	# Try multiple methods to find the player
	var main_scene = get_tree().current_scene
	if main_scene:
		# Method 1: Look for node named "Player"
		player = main_scene.get_node("Player") as Player
		
		# Method 2: If that fails, search recursively
		if not player:
			player = search_for_player(main_scene) as Player
	
	print("Player search result: ", player != null)
	if player:
		print("Found player at: ", player.global_position)
	else:
		print("ERROR: Could not find player!")

func search_for_player(node: Node) -> Node:
	# Look for any node that is a Player class
	if node is Player:
		return node
	
	# Check children recursively
	for child in node.get_children():
		var result = search_for_player(child)
		if result:
			return result
	
	return null

func get_movement_component():
	movement_component = get_parent().get_child(1) as EnemyMovement  # Movement should be second component

func update_ai(delta):
	if not player or not player.is_alive() or not movement_component:
		movement_component.stop() if movement_component else null
		return
	
	match ai_type:
		AIType.CHASER:
			update_chaser_ai(delta)
		AIType.PATROL:
			update_patrol_ai(delta)
		AIType.TURRET:
			update_turret_ai(delta)
		AIType.CUSTOM:
			update_custom_ai(delta)

func update_chaser_ai(delta):
	# Simple chase behavior
	var distance = get_distance_to_player()
	
	if distance <= chase_range:
		# Chase the player
		movement_component.set_target_position(player.global_position)
		current_state = "chasing"
		
		# Debug: Show when enemy is very close
		if distance <= 50:
			print("EnemyAI: Very close to player - distance: ", distance)
	else:
		# Too far, stop moving
		movement_component.stop()
		current_state = "seeking"

func update_patrol_ai(delta):
	# TODO: Implement patrol behavior
	# For now, just act like chaser
	update_chaser_ai(delta)

func update_turret_ai(delta):
	# Turret doesn't move, just tracks player
	movement_component.stop()
	
	# TODO: Add shooting logic here later
	current_state = "aiming"

func update_custom_ai(delta):
	# Override this method in child classes for custom behavior
	pass

# Utility methods
func get_distance_to_player() -> float:
	if not player:
		return 999999.0
	
	var enemy = get_parent().get_parent()  # Components -> Enemy
	if enemy:
		var distance = enemy.global_position.distance_to(player.global_position)
		return distance
	return 999999.0

func get_direction_to_player() -> Vector2:
	if not player:
		return Vector2.ZERO
	
	var enemy = get_parent().get_parent()  # Components -> Enemy
	if enemy:
		return (player.global_position - enemy.global_position).normalized()
	return Vector2.ZERO

func is_player_in_range(range: float) -> bool:
	return get_distance_to_player() <= range

func get_player() -> Player:
	return player

func get_current_state() -> String:
	return current_state
