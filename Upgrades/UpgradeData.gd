extends Resource
class_name UpgradeData

# Upgrade types
enum UpgradeType {
	WEAPON,      # New weapon
	WEAPON_UPGRADE,  # Upgrade existing weapon
	STAT_BOOST,  # Increase player stats
	PASSIVE      # Passive ability
}

# Upgrade categories
enum UpgradeCategory {
	WEAPONS,
	STATS,
	PASSIVES
}

# Upgrade data
@export var id: String
@export var name: String
@export var description: String
@export var icon_texture: Texture2D
@export var upgrade_type: UpgradeType
@export var category: UpgradeCategory

# Weapon-specific data
@export var weapon_scene: PackedScene
@export var weapon_damage: int = 10
@export var weapon_fire_rate: float = 1.0
@export var weapon_range: float = 200.0
@export var weapon_speed: float = 300.0

# Stat boost data
@export var stat_boost_type: String  # "damage", "speed", "health", "fire_rate", "range"
@export var stat_boost_amount: float = 1.0

# Passive data
@export var passive_effect: String  # "regeneration", "magnet", "armor", etc.
@export var passive_value: float = 1.0

# Upgrade requirements
@export var required_level: int = 1
@export var max_level: int = 1
@export var current_level: int = 0

# Rarity (affects how often it appears)
@export var rarity: int = 1  # 1 = common, 2 = uncommon, 3 = rare, 4 = epic, 5 = legendary

func get_display_name() -> String:
	if max_level > 1:
		return name + " (Lv." + str(current_level + 1) + ")"
	return name

func get_display_description() -> String:
	var desc = description
	
	# Add level-specific information
	if upgrade_type == UpgradeType.WEAPON_UPGRADE:
		desc += "\nCurrent: " + str(weapon_damage) + " damage"
		desc += "\nNext: " + str(weapon_damage + 5) + " damage"
	elif upgrade_type == UpgradeType.STAT_BOOST:
		desc += "\n+ " + str(stat_boost_amount) + " " + stat_boost_type
	
	return desc

func can_upgrade() -> bool:
	return current_level < max_level

func get_rarity_color() -> Color:
	match rarity:
		1: return Color.WHITE      # Common
		2: return Color.GREEN      # Uncommon
		3: return Color.BLUE       # Rare
		4: return Color.PURPLE     # Epic
		5: return Color.ORANGE     # Legendary
		_: return Color.WHITE


