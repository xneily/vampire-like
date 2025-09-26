extends Area2D
class_name Gem

# Gem properties
@export var gem_value: int = 1
@export var gem_type: String = "xp"  # "xp", "health", "speed", etc.
@export var attraction_range: float = 100.0
@export var attraction_speed: float = 200.0

# Gem textures for different types
@export var xp_texture: Texture2D
@export var health_texture: Texture2D
@export var speed_texture: Texture2D
@export var damage_texture: Texture2D

# Visual
@onready var visual = $Visual
@onready var collision_shape = $CollisionShape2D

# State
var is_attracted: bool = false
var target_player: Player

# Animation
var bounce_tween: Tween
var original_scale: Vector2 = Vector2(1, 1)

# Signals
signal gem_collected(gem: Gem, value: int, type: String)

func _ready():
	# Add to gems group for easy management
	add_to_group("gems")
	
	# Set up collision layers for gem collection
	collision_layer = 16  # Gems on layer 16
	collision_mask = 4    # Detect layer 4 (player HurtBox)
	monitoring = true     # Gems monitor for player
	monitorable = true    # Gems can be detected by player
	
	# Set up collision detection - use area_entered for CharacterBody2D
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	print("Gem: Ready - collision layer: ", collision_layer, ", collision mask: ", collision_mask, ", monitoring: ", monitoring, ", monitorable: ", monitorable)
	
	# Set up visual based on type
	setup_visual()
	
	# Start bounce animation
	start_bounce_animation()

func setup(value: int, type: String):
	"""Setup gem with value and type (called by GemDropManager)"""
	gem_value = value
	gem_type = type
	setup_visual()

func setup_visual():
	"""Set up the gem's visual appearance based on type"""
	if not visual:
		return
	
	# Stop any existing bounce animation
	stop_bounce_animation()
	
	# Set texture and scale based on gem type
	match gem_type:
		"xp":
			if xp_texture:
				visual.texture = xp_texture
			visual.scale = Vector2(.5, .5)  # Small gem
			visual.modulate = Color.WHITE  # Use original texture colors
		"health":
			if health_texture:
				visual.texture = health_texture
			visual.scale = Vector2(.5, .5)  # Medium gem
			visual.modulate = Color.WHITE  # Use original texture colors
		"speed":
			if speed_texture:
				visual.texture = speed_texture
			visual.scale = Vector2(.5, .5)  # Small gem
			visual.modulate = Color.WHITE  # Use original texture colors
		"damage":
			if damage_texture:
				visual.texture = damage_texture
			visual.scale = Vector2(.5, .5)  # Medium gem
			visual.modulate = Color.WHITE  # Use original texture colors
		_:
			# Fallback to default texture if available
			if xp_texture:
				visual.texture = xp_texture
			visual.scale = Vector2(.5, .5)  # Default size
			visual.modulate = Color.WHITE
	
	# Restart bounce animation with new scale
	start_bounce_animation()

func _process(delta):
	# Check for player attraction
	if not is_attracted:
		check_for_player_attraction()
	
	# Move towards player if attracted
	if is_attracted and target_player:
		move_towards_player(delta)

func check_for_player_attraction():
	"""Check if player is within attraction range"""
	var players = get_tree().get_nodes_in_group("players")
	if players.size() > 0:
		var player = players[0] as Player
		if player and player.is_alive():
			# Get effective magnet range from player stats
			var effective_magnet_range = attraction_range
			if player.get_node("Components/PlayerStats"):
				var player_stats = player.get_node("Components/PlayerStats")
				effective_magnet_range = player_stats.magnet_range
			
			var distance = global_position.distance_to(player.global_position)
			if distance <= effective_magnet_range and not is_attracted:
				print("Gem: Player within magnet range (", distance, "), starting attraction")
				is_attracted = true
				target_player = player

func move_towards_player(delta: float):
	"""Move gem towards the player"""
	if not target_player or not target_player.is_alive():
		is_attracted = false
		return
	
	# Get effective attraction speed from player stats
	var effective_attraction_speed = attraction_speed
	if target_player.get_node("Components/PlayerStats"):
		var player_stats = target_player.get_node("Components/PlayerStats")
		# Increase attraction speed based on magnet level
		effective_attraction_speed = attraction_speed * (1.0 + player_stats.magnet_range * 0.1)
	
	var direction = (target_player.global_position - global_position).normalized()
	global_position += direction * effective_attraction_speed * delta

func _on_area_entered(area):
	print("Gem: Area entered - ", area.name, " (", area.get_class(), ")")
	# Check if it's the player's HurtBox
	if area.name == "HurtBox" and area.get_parent() is Player:
		var player = area.get_parent() as Player
		if player and player.is_alive():
			print("Gem: Player HurtBox detected, collecting gem!")
			collect_gem(player)
		else:
			print("Gem: Player is dead")
	else:
		print("Gem: Not a player HurtBox")

func _on_body_entered(body):
	print("Gem: Body entered - ", body.name, " (", body.get_class(), ")")
	if body is Player and body.is_alive():
		print("Gem: Player detected, collecting gem!")
		# Player collected the gem
		collect_gem(body)
	else:
		print("Gem: Not a player or player is dead")

func collect_gem(player: Player):
	"""Handle gem collection"""
	print("Gem collected: ", gem_type, " value: ", gem_value)
	
	# Stop bounce animation
	stop_bounce_animation()
	
	# Show collection animation
	play_collection_animation()
	
	# Show collection feedback
	show_collection_feedback()
	
	# Emit signal
	gem_collected.emit(self, gem_value, gem_type)
	
	# Apply gem effect
	apply_gem_effect(player)
	
	# Remove gem after animation
	await get_tree().create_timer(0.2).timeout
	queue_free()

func show_collection_feedback():
	"""Show visual feedback for gem collection"""
	# Don't show collection feedback for health gems since PlayerStats already shows healing
	if gem_type == "health":
		return
		
	var damage_feedback = get_tree().get_first_node_in_group("damage_feedback")
	if damage_feedback and damage_feedback.has_method("show_gem_collected"):
		damage_feedback.show_gem_collected(gem_type, gem_value, global_position)


func apply_gem_effect(player: Player):
	"""Apply the gem's effect to the player"""
	match gem_type:
		"xp":
			# Give XP
			if player.get_node("Components/ExperienceSystem"):
				var exp_system = player.get_node("Components/ExperienceSystem")
				exp_system.gain_xp(gem_value)
		"health":
			# Heal player using PlayerStats
			if player.get_node("Components/PlayerStats"):
				var player_stats = player.get_node("Components/PlayerStats")
				player_stats.heal(gem_value)
				# Note: Healing feedback is already shown by PlayerStats.heal()
		"speed":
			# Apply temporary speed boost
			apply_speed_boost(player)
		"damage":
			# Apply temporary damage boost
			apply_damage_boost(player)

func start_bounce_animation():
	"""Start a continuous bounce animation for the gem"""
	if not visual:
		return
	
	# Store original scale
	original_scale = visual.scale
	
	# Create tween for bounce effect
	bounce_tween = create_tween()
	bounce_tween.set_loops()  # Loop forever
	bounce_tween.tween_property(visual, "scale", original_scale * 1.2, 0.6)
	bounce_tween.tween_property(visual, "scale", original_scale, 0.6)

func stop_bounce_animation():
	"""Stop the bounce animation"""
	if bounce_tween:
		bounce_tween.kill()
		bounce_tween = null
		if visual:
			visual.scale = original_scale

func play_collection_animation():
	"""Play a special animation when the gem is collected"""
	if not visual:
		return
	
	# Create collection tween
	var collection_tween = create_tween()
	collection_tween.parallel().tween_property(visual, "scale", original_scale * 1.5, 0.1)
	collection_tween.parallel().tween_property(visual, "modulate", Color.TRANSPARENT, 0.2)
	collection_tween.parallel().tween_property(self, "global_position", global_position + Vector2(0, -20), 0.2)

func apply_speed_boost(player: Player):
	"""Apply temporary speed boost to player"""
	var player_stats = player.get_node("Components/PlayerStats")
	if not player_stats:
		return
	
	# Apply speed boost (gem_value is the boost amount)
	var speed_boost = gem_value * 10  # Each gem gives 10 speed points
	player_stats.apply_stat_boost("speed", speed_boost, 5.0)  # 5 second duration
	
	print("Speed boost applied: +", speed_boost, " speed for 5 seconds")

func apply_damage_boost(player: Player):
	"""Apply temporary damage boost to player"""
	var player_stats = player.get_node("Components/PlayerStats")
	if not player_stats:
		return
	
	# Apply damage boost (gem_value is the boost amount)
	var damage_boost = gem_value * 2  # Each gem gives 2 damage points
	player_stats.apply_stat_boost("damage", damage_boost, 5.0)  # 5 second duration
	
	print("Damage boost applied: +", damage_boost, " damage for 5 seconds")
