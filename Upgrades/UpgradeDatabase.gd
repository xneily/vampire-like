extends Node
class_name UpgradeDatabase

# Singleton instance
static var instance: UpgradeDatabase

# All available upgrades
var all_upgrades: Array[UpgradeData] = []

func _ready():
	add_to_group("upgrade_database")
	instance = self
	initialize_upgrades()

func initialize_upgrades():
	"""Initialize all available upgrades"""
	
	# WEAPONS
	create_weapon_upgrade("basic_gun", "Basic Gun", "A simple automatic gun", UpgradeData.UpgradeType.WEAPON, 1)
	create_weapon_upgrade("shotgun", "Shotgun", "Fires multiple projectiles in a spread", UpgradeData.UpgradeType.WEAPON, 2)
	create_weapon_upgrade("laser", "Laser Beam", "A continuous laser beam", UpgradeData.UpgradeType.WEAPON, 3)
	create_weapon_upgrade("bomb", "Bomb Launcher", "Fires explosive projectiles", UpgradeData.UpgradeType.WEAPON, 2)
	create_weapon_upgrade("orbital", "Orbital Weapon", "Weapons that orbit around the player", UpgradeData.UpgradeType.WEAPON, 1)
	print("UpgradeDatabase: Created orbital weapon upgrade")
	
	# WEAPON UPGRADES
	create_weapon_stat_upgrade("damage_boost", "Damage Boost", "Increases weapon damage", UpgradeData.UpgradeType.WEAPON_UPGRADE, 1)
	create_weapon_stat_upgrade("fire_rate_boost", "Fire Rate Boost", "Increases weapon fire rate", UpgradeData.UpgradeType.WEAPON_UPGRADE, 1)
	create_weapon_stat_upgrade("range_boost", "Range Boost", "Increases weapon range", UpgradeData.UpgradeType.WEAPON_UPGRADE, 1)
	create_weapon_stat_upgrade("speed_boost", "Speed Boost", "Increases projectile speed", UpgradeData.UpgradeType.WEAPON_UPGRADE, 1)
	
	# STAT BOOSTS
	create_stat_upgrade("health_boost", "Health Boost", "Increases maximum health", "health", 20.0, 1)
	create_stat_upgrade("speed_boost", "Speed Boost", "Increases movement speed", "speed", 50.0, 1)
	create_stat_upgrade("regen", "Regeneration", "Slowly regenerates health over time", "regen", 1.0, 2)
	create_stat_upgrade("magnet", "Magnet", "Attracts XP and items from further away", "magnet", 50.0, 2)
	create_stat_upgrade("armor", "Armor", "Reduces incoming damage", "armor", 0.1, 3)
	
	# PASSIVES
	create_passive_upgrade("xp_boost", "XP Boost", "Gain more XP from enemies", "xp_multiplier", 1.5, 2)
	create_passive_upgrade("luck", "Luck", "Increases chance of better upgrades", "luck", 1.2, 3)
	create_passive_upgrade("crit_chance", "Critical Hit", "Chance to deal double damage", "crit_chance", 0.1, 2)

func create_weapon_upgrade(id: String, name: String, description: String, type: UpgradeData.UpgradeType, rarity: int):
	var upgrade = UpgradeData.new()
	upgrade.id = id
	upgrade.name = name
	upgrade.description = description
	upgrade.upgrade_type = type
	upgrade.category = UpgradeData.UpgradeCategory.WEAPONS
	upgrade.rarity = rarity
	upgrade.max_level = 1
	
	# Set weapon stats based on type
	match id:
		"basic_gun":
			upgrade.weapon_damage = 10
			upgrade.weapon_fire_rate = 2.0
			upgrade.weapon_range = 300.0
			upgrade.weapon_speed = 400.0
		"shotgun":
			upgrade.weapon_damage = 8
			upgrade.weapon_fire_rate = 1.5
			upgrade.weapon_range = 200.0
			upgrade.weapon_speed = 300.0
		"laser":
			upgrade.weapon_damage = 15
			upgrade.weapon_fire_rate = 0.5
			upgrade.weapon_range = 400.0
			upgrade.weapon_speed = 0.0  # Instant
		"bomb":
			upgrade.weapon_damage = 25
			upgrade.weapon_fire_rate = 0.8
			upgrade.weapon_range = 250.0
			upgrade.weapon_speed = 200.0
		"orbital":
			upgrade.weapon_damage = 12
			upgrade.weapon_fire_rate = 1.0
			upgrade.weapon_range = 150.0
			upgrade.weapon_speed = 0.0  # Stationary
	
	all_upgrades.append(upgrade)

func create_weapon_stat_upgrade(id: String, name: String, description: String, type: UpgradeData.UpgradeType, rarity: int):
	var upgrade = UpgradeData.new()
	upgrade.id = id
	upgrade.name = name
	upgrade.description = description
	upgrade.upgrade_type = type
	upgrade.category = UpgradeData.UpgradeCategory.WEAPONS
	upgrade.rarity = rarity
	upgrade.max_level = 5  # Can be upgraded multiple times
	
	# Set stat boost type
	match id:
		"damage_boost":
			upgrade.stat_boost_type = "damage"
			upgrade.stat_boost_amount = 5.0
		"fire_rate_boost":
			upgrade.stat_boost_type = "fire_rate"
			upgrade.stat_boost_amount = 0.2
		"range_boost":
			upgrade.stat_boost_type = "range"
			upgrade.stat_boost_amount = 50.0
		"speed_boost":
			upgrade.stat_boost_type = "speed"
			upgrade.stat_boost_amount = 50.0
	
	all_upgrades.append(upgrade)

func create_stat_upgrade(id: String, name: String, description: String, stat_type: String, amount: float, rarity: int):
	var upgrade = UpgradeData.new()
	upgrade.id = id
	upgrade.name = name
	upgrade.description = description
	upgrade.upgrade_type = UpgradeData.UpgradeType.STAT_BOOST
	upgrade.category = UpgradeData.UpgradeCategory.STATS
	upgrade.rarity = rarity
	upgrade.max_level = 1
	upgrade.stat_boost_type = stat_type
	upgrade.stat_boost_amount = amount
	
	all_upgrades.append(upgrade)

func create_passive_upgrade(id: String, name: String, description: String, effect: String, value: float, rarity: int):
	var upgrade = UpgradeData.new()
	upgrade.id = id
	upgrade.name = name
	upgrade.description = description
	upgrade.upgrade_type = UpgradeData.UpgradeType.PASSIVE
	upgrade.category = UpgradeData.UpgradeCategory.PASSIVES
	upgrade.rarity = rarity
	upgrade.max_level = 1
	upgrade.passive_effect = effect
	upgrade.passive_value = value
	
	all_upgrades.append(upgrade)

func get_upgrades_by_category(category: UpgradeData.UpgradeCategory) -> Array[UpgradeData]:
	var result: Array[UpgradeData] = []
	for upgrade in all_upgrades:
		if upgrade.category == category:
			result.append(upgrade)
	return result

func get_upgrade_by_id(id: String) -> UpgradeData:
	for upgrade in all_upgrades:
		if upgrade.id == id:
			return upgrade
	return null

func get_random_upgrades(count: int, exclude: Array[String] = []) -> Array[UpgradeData]:
	"""Get random upgrades for level up selection"""
	var available_upgrades: Array[UpgradeData] = []
	
	# Get weapon manager to check orbital sword count
	var weapon_manager = get_tree().get_first_node_in_group("weapon_manager")
	var orbital_sword_count = 0
	if weapon_manager and weapon_manager.has_method("get_orbital_sword_count"):
		orbital_sword_count = weapon_manager.get_orbital_sword_count()
		print("UpgradeDatabase: Found orbital sword count: ", orbital_sword_count)
	else:
		print("UpgradeDatabase: Could not find weapon manager or method")
		# For now, assume 0 orbital swords if we can't find the manager
		orbital_sword_count = 0
	
	# Filter out excluded upgrades and check orbital sword limit
	for upgrade in all_upgrades:
		if not upgrade.id in exclude:
			# Temporarily disable orbital sword limit check for debugging
			# if upgrade.id == "orbital" and orbital_sword_count >= 3:
			#	print("UpgradeDatabase: Skipping orbital sword - max reached")
			#	continue  # Skip orbital sword if max reached
			available_upgrades.append(upgrade)
			print("UpgradeDatabase: Added upgrade to available list: ", upgrade.id)
	
	# Sort by rarity (higher rarity = less likely to appear)
	available_upgrades.sort_custom(func(a, b): return a.rarity < b.rarity)
	
	# Select random upgrades (weighted by rarity)
	var selected: Array[UpgradeData] = []
	for i in range(min(count, available_upgrades.size())):
		var upgrade = select_weighted_upgrade(available_upgrades)
		selected.append(upgrade)
		available_upgrades.erase(upgrade)  # Remove to avoid duplicates
		print("UpgradeDatabase: Selected upgrade: ", upgrade.id, " (rarity: ", upgrade.rarity, ")")
	
	print("UpgradeDatabase: Final selected upgrades: ", selected.map(func(u): return u.id))
	return selected

func select_weighted_upgrade(upgrades: Array[UpgradeData]) -> UpgradeData:
	"""Select an upgrade based on rarity weights"""
	var weights: Array[float] = []
	for upgrade in upgrades:
		# Lower rarity = higher weight (more common)
		var weight = 1.0 / float(upgrade.rarity)
		weights.append(weight)
	
	# Select based on weights
	var total_weight = 0.0
	for weight in weights:
		total_weight += weight
	
	var random_value = randf() * total_weight
	var current_weight = 0.0
	
	for i in range(upgrades.size()):
		current_weight += weights[i]
		if random_value <= current_weight:
			return upgrades[i]
	
	# Fallback
	return upgrades[0]
