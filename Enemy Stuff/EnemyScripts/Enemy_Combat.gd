extends Node
class_name EnemyCombat

@export var damage: int = 10
@export var damage_per_second: float = 20.0  # Damage per second while touching
@export var damage_interval: float = 0.1  # How often to deal damage (10 times per second)

# Combat state
var is_touching_player: bool = false
var damage_timer: float = 0.0

# Hitbox detection
@onready var hitbox = $"../../Hitbox"  # Hitbox should be child of Enemy, not Components

# Signals
signal player_damaged(damage_amount: int)

func _ready():
	setup_hitbox()

func _process(delta):
	update_continuous_damage(delta)
	
	# Debug: Check for overlapping bodies every 60 frames
	if Engine.get_process_frames() % 60 == 0 and hitbox:
		var bodies = hitbox.get_overlapping_bodies()
		if bodies.size() > 0:
			print("EnemyCombat: Hitbox overlapping with ", bodies.size(), " bodies")
			for body in bodies:
				print("EnemyCombat: Overlapping with: ", body.name, " (", body.get_class(), ")")

func setup_hitbox():
	# Find hitbox in parent (Enemy node)
	var enemy = get_parent().get_parent()  # Components -> Enemy
	if enemy:
		hitbox = enemy.get_node("Hitbox")
		if hitbox:
			hitbox.body_entered.connect(_on_hitbox_body_entered)
			hitbox.body_exited.connect(_on_hitbox_body_exited)
			print("EnemyCombat: Hitbox setup complete - layer: ", hitbox.collision_layer, ", mask: ", hitbox.collision_mask, ", monitoring: ", hitbox.monitoring)
			
			# Test: Check what bodies are already in the hitbox
			var bodies = hitbox.get_overlapping_bodies()
			print("EnemyCombat: Hitbox already overlapping with ", bodies.size(), " bodies")
			for body in bodies:
				print("EnemyCombat: Already overlapping with: ", body.name, " (", body.get_class(), ")")
		else:
			print("EnemyCombat: ERROR - No hitbox found!")
	else:
		print("EnemyCombat: ERROR - No enemy found!")

func update_continuous_damage(delta):
	if is_touching_player:
		damage_timer += delta
		if damage_timer >= damage_interval:
			deal_damage_to_player()
			damage_timer = 0.0

func _on_hitbox_body_entered(body):
	print("EnemyCombat: Body entered hitbox - ", body.name, " (", body.get_class(), ")")
	print("EnemyCombat: Body is Player: ", body is Player)
	print("EnemyCombat: Body collision layer: ", body.collision_layer if body.has_method("get_collision_layer") else "no collision_layer method")
	
	# Check if it's the player's HurtBox
	if body.name == "HurtBox" and body.get_parent() is Player:
		print("EnemyCombat: Player HurtBox entered - starting continuous damage!")
		is_touching_player = true
		damage_timer = 0.0  # Start damage immediately
	elif body is Player:
		print("EnemyCombat: Player entered - starting continuous damage!")
		is_touching_player = true
		damage_timer = 0.0  # Start damage immediately
	else:
		print("EnemyCombat: Not a player or HurtBox - body class: ", body.get_class())

func _on_hitbox_body_exited(body):
	if body.name == "HurtBox" and body.get_parent() is Player:
		print("EnemyCombat: Player HurtBox exited - stopping continuous damage!")
		is_touching_player = false
	elif body is Player:
		print("EnemyCombat: Player exited - stopping continuous damage!")
		is_touching_player = false

func deal_damage_to_player():
	"""Deal continuous damage to the player"""
	var enemy = get_parent().get_parent()  # Components -> Enemy
	if not enemy:
		print("EnemyCombat: ERROR - No enemy found!")
		return
	
	# Find the player
	var players = get_tree().get_nodes_in_group("players")
	print("EnemyCombat: Found ", players.size(), " players in group")
	if players.size() > 0:
		var player = players[0] as Player
		print("EnemyCombat: Player found: ", player, " is_alive: ", player.is_alive() if player else "null")
		if player and player.is_alive():
			# Calculate damage amount based on damage per second and interval
			var damage_amount = int(damage_per_second * damage_interval)
			
			print("EnemyCombat: Dealing ", damage_amount, " continuous damage to player")
			
			# Damage the player
			player.take_damage(damage_amount)
			
			# Emit signal
			player_damaged.emit(damage_amount)
		else:
			print("EnemyCombat: Player is null or not alive")
	else:
		print("EnemyCombat: ERROR - No players found in group!")

func get_damage() -> int:
	return damage

func set_damage(new_damage: int):
	damage = new_damage
