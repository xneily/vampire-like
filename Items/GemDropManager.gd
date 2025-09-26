extends Node
class_name GemDropManager

# Drop rates and values (should add up to 1.0 for guaranteed drops)
@export var xp_gem_drop_chance: float = 0.7  # 70% chance (most common)
@export var health_gem_drop_chance: float = 0.15  # 15% chance
@export var speed_gem_drop_chance: float = 0.1  # 10% chance
@export var damage_gem_drop_chance: float = 0.05  # 5% chance (rarest)

# Gem values
@export var xp_gem_value: int = 25  # Increased from 5
@export var health_gem_value: int = 10
@export var speed_gem_value: int = 2  # Each gem gives 2 speed points (20 speed boost)
@export var damage_gem_value: int = 1  # Each gem gives 1 damage point (2 damage boost)

# Gem textures for different types
@export var xp_texture: Texture2D
@export var health_texture: Texture2D
@export var speed_texture: Texture2D
@export var damage_texture: Texture2D

# References
var gem_scene: PackedScene

# Signals
signal gem_dropped(gem: Gem)
signal gem_collected(gem: Gem, value: int, type: String)

func _ready():
	# Add to group for easy access
	add_to_group("gem_drop_manager")
	
	# Load gem scene
	gem_scene = preload("res://Items/Gem.tscn")
	if not gem_scene:
		print("GemDropManager: Failed to load gem scene!")

func drop_gem_at_position(position: Vector2, enemy_level: int = 1):
	"""Drop a random gem at the specified position - always drops a gem"""
	print("GemDropManager: drop_gem_at_position called at ", position, " with level ", enemy_level)
	
	if not gem_scene:
		print("GemDropManager: ERROR - No gem scene loaded!")
		return
	
	# Determine what type of gem to drop (always drops something)
	var gem_type = determine_gem_type()
	print("GemDropManager: Determined gem type: ", gem_type)
	
	# Create gem
	var gem = gem_scene.instantiate()
	if not gem:
		print("GemDropManager: ERROR - Failed to instantiate gem!")
		return
	
	# Set z-index to appear above room but below player
	if gem is CanvasItem:
		gem.z_index = 50  # Much higher to ensure visibility above everything
		print("GemDropManager: Set gem z_index to: ", gem.z_index)
	
	get_tree().current_scene.add_child(gem)
	print("GemDropManager: Added gem to scene")
	
	# Position gem
	gem.global_position = position
	print("GemDropManager: Positioned gem at: ", gem.global_position)
	
	# Setup gem based on type and enemy level
	var gem_value = get_gem_value(gem_type, enemy_level)
	gem.setup(gem_value, gem_type)
	print("GemDropManager: Setup gem with value: ", gem_value)
	
	# Set the appropriate texture based on gem type
	match gem_type:
		"xp":
			if xp_texture:
				gem.xp_texture = xp_texture
		"health":
			if health_texture:
				gem.health_texture = health_texture
		"speed":
			if speed_texture:
				gem.speed_texture = speed_texture
		"damage":
			if damage_texture:
				gem.damage_texture = damage_texture
	
	# Re-setup visual with the new texture
	gem.setup_visual()
	print("GemDropManager: Setup gem visual")
	
	# Connect gem collection signal
	gem.gem_collected.connect(_on_gem_collected)
	
	# Emit signal
	gem_dropped.emit(gem)
	
	print("GemDropManager: Successfully dropped ", gem_type, " gem with value ", gem_value, " at ", position)

func determine_gem_type() -> String:
	"""Determine what type of gem to drop - always drops a gem"""
	var roll = randf()
	var cumulative_chance = 0.0
	
	# Check each gem type in order of rarity
	cumulative_chance += xp_gem_drop_chance
	if roll <= cumulative_chance:
		return "xp"
	
	cumulative_chance += health_gem_drop_chance
	if roll <= cumulative_chance:
		return "health"
	
	cumulative_chance += speed_gem_drop_chance
	if roll <= cumulative_chance:
		return "speed"
	
	cumulative_chance += damage_gem_drop_chance
	if roll <= cumulative_chance:
		return "damage"
	
	# Always drop XP gem as fallback (most common)
	return "xp"

func get_gem_value(gem_type: String, enemy_level: int) -> int:
	"""Get the value for a gem type, scaled by enemy level"""
	var base_value = 0
	
	match gem_type:
		"xp":
			base_value = xp_gem_value
		"health":
			base_value = health_gem_value
		"speed":
			base_value = speed_gem_value
		"damage":
			base_value = damage_gem_value
	
	# Scale value by enemy level (higher level enemies drop better gems)
	return base_value * enemy_level

func _on_gem_collected(gem: Gem, value: int, type: String):
	"""Handle gem collection"""
	gem_collected.emit(gem, value, type)
	print("Gem collected: ", type, " value: ", value)

func set_drop_rates(xp_chance: float, health_chance: float, speed_chance: float, damage_chance: float):
	"""Set custom drop rates"""
	xp_gem_drop_chance = xp_chance
	health_gem_drop_chance = health_chance
	speed_gem_drop_chance = speed_chance
	damage_gem_drop_chance = damage_chance

func increase_drop_rates(multiplier: float):
	"""Increase all drop rates by a multiplier"""
	xp_gem_drop_chance = min(1.0, xp_gem_drop_chance * multiplier)
	health_gem_drop_chance = min(1.0, health_gem_drop_chance * multiplier)
	speed_gem_drop_chance = min(1.0, speed_gem_drop_chance * multiplier)
	damage_gem_drop_chance = min(1.0, damage_gem_drop_chance * multiplier)
