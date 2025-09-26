extends Node
class_name PlayerStats

# Base stats
@export var base_health: int = 100
@export var base_speed: float = 200.0
@export var base_damage_multiplier: float = 1.0
@export var base_fire_rate_multiplier: float = 1.0
@export var base_range_multiplier: float = 1.0

# Current stats (with upgrades)
var current_health: int
var current_speed: float
var current_damage_multiplier: float
var current_fire_rate_multiplier: float
var current_range_multiplier: float

# Health state tracking
var is_dead: bool = false

# Passive effects
var regeneration_rate: float = 0.0  # Health per second
var magnet_range: float = 0.0  # XP attraction range
var armor: float = 0.0  # Damage reduction (0.0 to 1.0)
var xp_multiplier: float = 1.0  # XP gain multiplier
var luck: float = 1.0  # Better upgrade chances
var crit_chance: float = 0.0  # Critical hit chance

# Temporary boosts
var temp_speed_boost: float = 0.0
var temp_damage_boost: float = 0.0
var temp_speed_timer: float = 0.0
var temp_damage_timer: float = 0.0

# References
var player: Player

# Signals
signal stats_changed
signal health_changed(current: int, maximum: int)
signal damage_taken(damage_amount: int)
signal died
signal health_full

func _ready():
	# Get player reference
	player = get_parent().get_parent() as Player
	if not player:
		print("PlayerStats: Could not find player reference!")
	
	# Initialize stats
	reset_stats()

func reset_stats():
	"""Reset all stats to base values"""
	current_health = base_health
	current_speed = base_speed
	current_damage_multiplier = base_damage_multiplier
	current_fire_rate_multiplier = base_fire_rate_multiplier
	current_range_multiplier = base_range_multiplier
	
	# Reset passives
	regeneration_rate = 0.0
	magnet_range = 0.0
	armor = 0.0
	xp_multiplier = 1.0
	luck = 1.0
	crit_chance = 0.0
	
	stats_changed.emit()

func _process(delta):
	# Handle regeneration
	if regeneration_rate > 0.0 and player and player.is_alive():
		regenerate_health(delta)
	
	# Handle magnet effect
	if magnet_range > 0.0 and player and player.is_alive():
		attract_xp_and_items()
	
	# Handle temporary boosts
	update_temporary_boosts(delta)

func regenerate_health(delta: float):
	"""Regenerate health over time"""
	if player and player.get_node("Components/Health"):
		var health_component = player.get_node("Components/Health")
		if health_component.get_current_health() < health_component.get_max_health():
			health_component.heal(int(regeneration_rate * delta))

func apply_stat_boost(stat_type: String, amount: float, duration: float = 0.0):
	"""Apply a stat boost (permanent if duration = 0, temporary if duration > 0)"""
	if duration > 0.0:
		# Apply temporary boost
		match stat_type:
			"speed":
				temp_speed_boost += amount
				temp_speed_timer = duration
			"damage":
				temp_damage_boost += amount
				temp_damage_timer = duration
	else:
		# Apply permanent boost
		match stat_type:
			"health":
				current_health += int(amount)
				# Also update the health component
				if player and player.get_node("Components/Health"):
					var health_component = player.get_node("Components/Health")
					health_component.set_max_health(current_health)
					health_component.heal(int(amount))
			"speed":
				current_speed += amount
			"damage":
				current_damage_multiplier += amount
			"fire_rate":
				current_fire_rate_multiplier += amount
			"range":
				current_range_multiplier += amount
			"regen":
				regeneration_rate += amount
			"magnet":
				magnet_range += amount
			"armor":
				armor = min(0.9, armor + amount)  # Cap at 90% damage reduction
			"xp_multiplier":
				xp_multiplier += amount
			"luck":
				luck += amount
			"crit_chance":
				crit_chance = min(1.0, crit_chance + amount)  # Cap at 100%
			_:
				print("PlayerStats: WARNING - Unknown stat type: ", stat_type)
	
	stats_changed.emit()

func update_temporary_boosts(delta: float):
	"""Update temporary boost timers and remove expired boosts"""
	# Update speed boost timer
	if temp_speed_timer > 0.0:
		temp_speed_timer -= delta
		if temp_speed_timer <= 0.0:
			temp_speed_boost = 0.0
			temp_speed_timer = 0.0
	
	# Update damage boost timer
	if temp_damage_timer > 0.0:
		temp_damage_timer -= delta
		if temp_damage_timer <= 0.0:
			temp_damage_boost = 0.0
			temp_damage_timer = 0.0

func get_effective_damage(base_damage: int) -> int:
	"""Calculate effective damage with multipliers and crit chance"""
	var damage = int(base_damage * (current_damage_multiplier + temp_damage_boost))
	
	# Check for critical hit
	if randf() < crit_chance:
		damage = int(damage * 2.0)  # Double damage on crit
	
	return damage

func get_effective_fire_rate(base_fire_rate: float) -> float:
	"""Calculate effective fire rate with multipliers"""
	return base_fire_rate * current_fire_rate_multiplier

func get_effective_range(base_range: float) -> float:
	"""Calculate effective range with multipliers"""
	return base_range * current_range_multiplier

func get_effective_speed() -> float:
	"""Get current movement speed"""
	return current_speed + temp_speed_boost

func calculate_damage_taken(amount: int) -> int:
	"""Calculate damage taken with armor"""
	var damage_taken = int(amount * (1.0 - armor))
	return damage_taken

func get_xp_gain(base_xp: int) -> int:
	"""Calculate XP gain with multiplier"""
	return int(base_xp * xp_multiplier)

func attract_xp_and_items():
	"""Attract XP and items within magnet range"""
	# For now, just a placeholder - could attract XP orbs, items, etc.
	# This would be implemented when we add XP orbs or item drops
	pass

# Health methods (consolidated from Health component)
func take_damage(amount: int) -> bool:
	"""Take damage with armor reduction"""
	# Can't take damage if dead
	if is_dead:
		return false
	
	# Apply armor reduction
	var effective_damage = int(amount * (1.0 - armor))
	
	# Apply damage
	current_health = max(0, current_health - effective_damage)
	
	# Emit signals
	damage_taken.emit(effective_damage)
	health_changed.emit(current_health, base_health)
	
	# Show damage feedback
	show_damage_feedback(effective_damage, player.global_position)
	
	# Trigger camera shake
	trigger_camera_shake()
	
	# Flash red for damage feedback
	flash_red()
	
	# Check for death
	if current_health <= 0:
		die()
	
	return true

func heal(amount: int) -> bool:
	"""Heal the player"""
	# Can't heal if dead
	if is_dead:
		return false
	
	# Apply healing
	current_health = min(base_health, current_health + amount)
	health_changed.emit(current_health, base_health)
	
	# Show healing feedback
	show_healing_feedback(amount, player.global_position)
	
	# Check if at full health
	if current_health >= base_health:
		health_full.emit()
	
	return true

func die():
	"""Handle player death"""
	if is_dead:
		print("Already dead, ignoring die() call")
		return
	
	print("PlayerStats: Setting is_dead = true")
	is_dead = true
	current_health = 0
	died.emit()
	print("Player died! is_dead = ", is_dead)

func is_alive() -> bool:
	"""Check if player is alive"""
	return not is_dead

func get_current_health() -> int:
	"""Get current health"""
	return current_health

func get_max_health() -> int:
	"""Get maximum health"""
	return base_health

func set_max_health(new_max: int):
	"""Set maximum health"""
	base_health = new_max
	# Adjust current health if it exceeds new max
	if current_health > base_health:
		current_health = base_health
	health_changed.emit(current_health, base_health)

func get_health_percentage() -> float:
	"""Get health as percentage"""
	if base_health == 0:
		return 0.0
	return float(current_health) / float(base_health)

func is_at_full_health() -> bool:
	"""Check if at full health"""
	return current_health >= base_health

func trigger_camera_shake():
	"""Trigger camera shake when taking damage"""
	var camera = get_tree().get_first_node_in_group("camera")
	if camera and camera.has_method("shake"):
		camera.shake(3.0, 0.15)  # Reduced intensity 3, shorter duration 0.15 seconds

func flash_red():
	"""Flash the player red when taking damage"""
	if player:
		# Flash red briefly
		player.modulate = Color.RED
		await get_tree().create_timer(0.1).timeout
		if player and is_instance_valid(player):
			player.modulate = Color.WHITE

func show_damage_feedback(amount: int, position: Vector2):
	"""Show damage feedback"""
	var damage_feedback = get_tree().get_first_node_in_group("damage_feedback")
	if damage_feedback and damage_feedback.has_method("show_damage"):
		damage_feedback.show_damage(amount, position)

func show_healing_feedback(amount: int, position: Vector2):
	"""Show healing feedback"""
	var damage_feedback = get_tree().get_first_node_in_group("damage_feedback")
	if damage_feedback and damage_feedback.has_method("show_heal"):
		damage_feedback.show_heal(amount, position)
