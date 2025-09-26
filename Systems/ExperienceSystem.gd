extends Node
class_name ExperienceSystem

# Experience data
var current_xp: int = 0
var current_level: int = 1
var base_xp_requirement: int = 100  # Base XP needed for level 2
var xp_to_next_level: int = 100
var xp_multiplier: float = 1.3  # Each level requires 1.3x more XP (more reasonable scaling)

# References
var player: Player

# Signals
signal xp_gained(amount: int, total_xp: int)
signal level_up(new_level: int)
signal ready_for_upgrade

func _ready():
	# Get player reference
	player = get_parent().get_parent() as Player
	if not player:
		print("ExperienceSystem: Could not find player reference!")

func gain_xp(amount: int):
	if not player or not player.is_alive():
		return
	
	# Get XP multiplier from player stats
	var effective_xp = amount
	if player.get_node("Components/PlayerStats"):
		var player_stats = player.get_node("Components/PlayerStats")
		effective_xp = player_stats.get_xp_gain(amount)
	
	current_xp += effective_xp
	xp_gained.emit(effective_xp, current_xp)
	
	# Check for level up
	if current_xp >= xp_to_next_level:
		perform_level_up()

func perform_level_up():
	current_level += 1
	current_xp -= xp_to_next_level
	
	# Calculate next level requirement using exponential scaling
	# Level 2: 100 XP, Level 3: 130 XP, Level 4: 169 XP, etc.
	xp_to_next_level = int(base_xp_requirement * pow(xp_multiplier, current_level - 1))
	
	# Emit signals
	print("ExperienceSystem: Emitting level_up signal")
	level_up.emit(current_level)
	print("ExperienceSystem: Emitting ready_for_upgrade signal")
	ready_for_upgrade.emit()
	
	print("Level up! New level: ", current_level, " - Next level needs: ", xp_to_next_level, " XP")

func get_xp_progress() -> float:
	if xp_to_next_level == 0:
		return 1.0
	return float(current_xp) / float(xp_to_next_level)

func get_current_level() -> int:
	return current_level

func get_current_xp() -> int:
	return current_xp

func get_xp_to_next_level() -> int:
	return xp_to_next_level

func get_xp_requirements_info() -> String:
	"""Get a string showing XP requirements for next few levels"""
	var info = "Level " + str(current_level) + " - Next: " + str(xp_to_next_level) + " XP"
	
	# Show requirements for next 3 levels
	for i in range(1, 4):
		var level = current_level + i
		var required_xp = int(base_xp_requirement * pow(xp_multiplier, level - 1))
		info += "\nLevel " + str(level) + ": " + str(required_xp) + " XP"
	
	return info
