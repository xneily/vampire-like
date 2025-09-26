extends Area2D
class_name HurtBox

# Damage settings
@export var damage_per_second: float = 20.0
@export var damage_interval: float = 0.1  # How often to deal damage

# State
var enemies_touching: Array[Enemy] = []
var damage_timer: float = 0.0

# References
var player: Player

func _ready():
	# Get player reference
	player = get_parent() as Player
	if not player:
		print("HurtBox: ERROR - No player found!")
		return
	
	# Connect signals
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	print("HurtBox: Setup complete - layer: ", collision_layer, ", mask: ", collision_mask, ", monitorable: ", monitorable)

func _process(delta):
	# Deal damage to all touching enemies
	if enemies_touching.size() > 0:
		damage_timer += delta
		if damage_timer >= damage_interval:
			deal_damage_to_player()
			damage_timer = 0.0

func _on_body_entered(body):
	print("HurtBox: Body entered - ", body.name, " (", body.get_class(), ")")
	if body is Enemy and body.is_alive():
		print("HurtBox: Enemy entered - adding to damage list")
		if not enemies_touching.has(body):
			enemies_touching.append(body)
		print("HurtBox: Enemies touching: ", enemies_touching.size())

func _on_body_exited(body):
	print("HurtBox: Body exited - ", body.name, " (", body.get_class(), ")")
	if body is Enemy:
		print("HurtBox: Enemy exited - removing from damage list")
		enemies_touching.erase(body)
		print("HurtBox: Enemies touching: ", enemies_touching.size())

func deal_damage_to_player():
	"""Deal damage to the player"""
	if not player or not player.is_alive():
		return
	
	# Calculate damage amount
	var damage_amount = int(damage_per_second * damage_interval)
	
	print("HurtBox: Dealing ", damage_amount, " damage to player")
	
	# Damage the player
	player.take_damage(damage_amount)
