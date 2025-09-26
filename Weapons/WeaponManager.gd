extends Node
class_name WeaponManager

# Weapon management
var active_weapons: Array[WeaponSystem] = []
var weapon_scenes: Dictionary = {}

# Orbital sword management
var orbital_sword_count: int = 0
var max_orbital_swords: int = 3

# References
var player: Player

# Signals
signal weapon_added(weapon: WeaponSystem)
signal weapon_removed(weapon: WeaponSystem)
signal weapon_upgraded(weapon: WeaponSystem, stat: String, amount: float)

func _ready():
	# Add to weapon manager group
	add_to_group("weapon_manager")
	print("WeaponManager: Added to weapon_manager group")
	
	# Get player reference
	player = get_parent().get_parent() as Player
	if not player:
		print("WeaponManager: Could not find player reference!")
	
	# Load weapon scenes
	load_weapon_scenes()
	
	# Add the initial weapon system to our management
	add_initial_weapon()

func load_weapon_scenes():
	"""Load all weapon scene resources"""
	# Basic weapons
	weapon_scenes["basic_gun"] = preload("res://Weapons/Projectile.tscn")
	weapon_scenes["shotgun"] = preload("res://Weapons/Projectile.tscn")  # Will use same scene for now
	weapon_scenes["laser"] = preload("res://Weapons/Projectile.tscn")
	weapon_scenes["bomb"] = preload("res://Weapons/Projectile.tscn")
	weapon_scenes["orbital"] = preload("res://Weapons/OrbitalSword.tscn")
	print("WeaponManager: Loaded orbital sword scene: ", weapon_scenes["orbital"])

func add_initial_weapon():
	"""Add the initial weapon system to our management"""
	var initial_weapon = player.get_node("Components/WeaponSystem")
	if initial_weapon:
		active_weapons.append(initial_weapon)
		print("WeaponManager: Added initial weapon to management")
	else:
		print("WeaponManager: WARNING - No initial weapon system found!")
		# Try alternative path
		initial_weapon = player.get_node("WeaponSystem")
		if initial_weapon:
			active_weapons.append(initial_weapon)
			print("WeaponManager: Added initial weapon via alternative path")

func add_weapon(weapon_id: String, weapon_data: UpgradeData) -> WeaponSystem:
	"""Add a new weapon to the player"""
	if not weapon_scenes.has(weapon_id):
		print("WeaponManager: Unknown weapon ID: ", weapon_id)
		return null
	
	# Check for orbital sword limit
	if weapon_id == "orbital" and orbital_sword_count >= max_orbital_swords:
		print("WeaponManager: Maximum orbital swords reached (", max_orbital_swords, ")")
		return null
	
	# Create appropriate weapon system based on type
	var weapon_system: WeaponSystem
	match weapon_id:
		"shotgun":
			weapon_system = ShotgunWeapon.new()
			# Set shotgun-specific properties
			weapon_system.pellet_count = 5
			weapon_system.spread_angle = 30.0
		"laser":
			weapon_system = LaserWeapon.new()
			# Laser doesn't need projectile scene
		"orbital":
			# Instantiate from scene instead of creating new()
			weapon_system = weapon_scenes[weapon_id].instantiate()
			if not weapon_system is OrbitalSword:
				print("WeaponManager: ERROR - orbital scene did not instantiate as OrbitalSword!")
				return null
			print("WeaponManager: Successfully instantiated OrbitalSword from scene")
			# Set orbital sword-specific properties
			weapon_system.orbit_radius = 30.0  # Close to player
			weapon_system.orbit_speed = 0.5  # Slower rotation
			
			# Set angle offset based on sword count (90 degrees apart)
			var angle_offset = (orbital_sword_count * PI / 2.0)  # 0, 90, 180, 270 degrees
			weapon_system.angle_offset = angle_offset
			
			orbital_sword_count += 1
			print("WeaponManager: Added orbital sword (", orbital_sword_count, "/", max_orbital_swords, ") with angle offset: ", rad_to_deg(angle_offset), " degrees")
		_:
			weapon_system = WeaponSystem.new()
	
	weapon_system.name = weapon_id
	
	# Set weapon properties
	weapon_system.damage = weapon_data.weapon_damage
	weapon_system.fire_rate = weapon_data.weapon_fire_rate
	weapon_system.range = weapon_data.weapon_range
	
	# Set projectile scene (except for laser)
	if weapon_id != "laser":
		weapon_system.projectile_speed = weapon_data.weapon_speed
		weapon_system.projectile_scene = weapon_scenes[weapon_id]
	
	# Add to player
	player.add_child(weapon_system)
	active_weapons.append(weapon_system)
	
	# Only print position if the weapon has a global_position property
	if "global_position" in weapon_system:
		print("WeaponManager: Added weapon to player: ", weapon_system.name, " at position: ", weapon_system.global_position)
	else:
		print("WeaponManager: Added weapon to player: ", weapon_system.name)
	
	# Emit signal
	weapon_added.emit(weapon_system)
	
	print("WeaponManager: Added ", weapon_id, " - Total weapons: ", active_weapons.size())
	
	return weapon_system

func upgrade_weapon_stat(stat: String, amount: float):
	"""Upgrade a specific stat for all active weapons"""
	print("WeaponManager: Upgrading ", stat, " by ", amount, " for ", active_weapons.size(), " weapons")
	for weapon in active_weapons:
		print("WeaponManager: Upgrading weapon ", weapon.name, " - ", stat, ": ", amount)
		match stat:
			"damage":
				weapon.damage += int(amount)
				weapon_upgraded.emit(weapon, stat, amount)
				print("WeaponManager: New damage: ", weapon.damage)
			"fire_rate":
				weapon.fire_rate += amount
				weapon_upgraded.emit(weapon, stat, amount)
				print("WeaponManager: New fire rate: ", weapon.fire_rate)
			"range":
				weapon.range += amount
				weapon_upgraded.emit(weapon, stat, amount)
				print("WeaponManager: New range: ", weapon.range)
			"speed":
				weapon.projectile_speed += amount
				weapon_upgraded.emit(weapon, stat, amount)
				print("WeaponManager: New speed: ", weapon.projectile_speed)

func get_weapon_count() -> int:
	return active_weapons.size()

func get_weapon_by_id(weapon_id: String) -> WeaponSystem:
	for weapon in active_weapons:
		if weapon.name == weapon_id:
			return weapon
	return null

func get_orbital_sword_count() -> int:
	"""Get current number of orbital swords"""
	print("WeaponManager: get_orbital_sword_count called, returning: ", orbital_sword_count)
	return orbital_sword_count

func remove_weapon(weapon: WeaponSystem):
	"""Remove a weapon from the player"""
	if weapon in active_weapons:
		active_weapons.erase(weapon)
		weapon.queue_free()
		weapon_removed.emit(weapon)

func clear_all_weapons():
	"""Remove all weapons"""
	for weapon in active_weapons:
		weapon.queue_free()
	active_weapons.clear()
