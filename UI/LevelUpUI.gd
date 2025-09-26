extends CanvasLayer
class_name LevelUpUI

# Level up UI - works exactly like LevelUpPanel did
var current_upgrades: Array[UpgradeData] = []
var selected_upgrade: UpgradeData = null

# UI References - using the same structure as LevelUpPanel
@onready var background: ColorRect
@onready var vbox_container: VBoxContainer
@onready var header_container: HBoxContainer
@onready var star_icon1: TextureRect
@onready var level_label: Label
@onready var star_icon2: TextureRect
@onready var description_label: Label
@onready var h_separator: HSeparator
@onready var upgrade_buttons: VBoxContainer

# References
var player: Player
var upgrade_database: UpgradeDatabase

# Signals
signal upgrade_selected(upgrade: UpgradeData)
signal level_up_completed

func _ready():
	# Initially hidden
	visible = false
	
	# Set process mode to always process (even when game is paused)
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Get references
	player = get_tree().get_first_node_in_group("players")
	upgrade_database = get_tree().get_first_node_in_group("upgrade_database")
	
	if upgrade_database:
		print("LevelUpUI: Found upgrade database")
	else:
		print("LevelUpUI: Could not find upgrade database!")
	
	# Connect to experience system
	if player and player.get_node("Components/ExperienceSystem"):
		var exp_system = player.get_node("Components/ExperienceSystem")
		exp_system.ready_for_upgrade.connect(_on_ready_for_upgrade)
	
	# Debug: Check what UI elements we found
	debug_ui_elements()

func debug_ui_elements():
	"""Debug function to check what UI elements are found"""
	print("LevelUpUI: Debugging UI elements...")
	print("LevelUpUI: background = ", background)
	print("LevelUpUI: vbox_container = ", vbox_container)
	print("LevelUpUI: upgrade_buttons = ", upgrade_buttons)
	print("LevelUpUI: level_label = ", level_label)
	print("LevelUpUI: description_label = ", description_label)
	
	# Try to find them manually
	var found_upgrade_buttons = find_child("UpgradeButtons", true, false)
	print("LevelUpUI: Found UpgradeButtons manually = ", found_upgrade_buttons)
	
	var found_level_label = find_child("LevelLabel", true, false)
	print("LevelUpUI: Found LevelLabel manually = ", found_level_label)
	
	var found_description_label = find_child("DescriptionLabel", true, false)
	print("LevelUpUI: Found DescriptionLabel manually = ", found_description_label)

func _input(event):
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		# Skip level up (select first upgrade)
		if current_upgrades.size() > 0:
			select_upgrade(current_upgrades[0])

func _on_ready_for_upgrade():
	"""Called when player levels up and needs to choose an upgrade"""
	print("LevelUpUI: Ready for upgrade signal received!")
	show_level_up_screen()

func show_level_up_screen():
	"""Show the level up screen with upgrade options"""
	print("LevelUpUI: Showing level up screen...")
	
	# Pause the game but keep UI responsive
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS  # Keep UI processing even when paused
	
	# Get random upgrades
	if not upgrade_database:
		print("LevelUpUI: ERROR - No upgrade database found!")
		return
	
	current_upgrades = upgrade_database.get_random_upgrades(3)
	print("LevelUpUI: Got ", current_upgrades.size(), " upgrades")
	for upgrade in current_upgrades:
		print("LevelUpUI: Upgrade: ", upgrade.id, " - ", upgrade.name)
	
	# Update UI elements
	update_level_display()
	create_upgrade_buttons()
	
	# Show the UI
	visible = true
	print("LevelUpUI: Level up screen is now visible")

func update_level_display():
	"""Update the level display"""
	if player and player.get_node("Components/ExperienceSystem"):
		var exp_system = player.get_node("Components/ExperienceSystem")
		
		# Find level label if not found
		if not level_label:
			level_label = find_child("LevelLabel", true, false)
		if level_label:
			level_label.text = "LEVEL UP!"
		
		# Find description label if not found
		if not description_label:
			description_label = find_child("DescriptionLabel", true, false)
		if description_label:
			description_label.text = "You reached level " + str(exp_system.get_current_level()) + "!"

func create_upgrade_buttons():
	"""Create buttons for each upgrade option"""
	print("LevelUpUI: Creating upgrade buttons...")
	
	# Find the upgrade buttons container if not found
	if not upgrade_buttons:
		upgrade_buttons = find_child("UpgradeButtons", true, false)
		if not upgrade_buttons:
			print("LevelUpUI: ERROR - No UpgradeButtons container found!")
			return
	
	# Clear existing buttons
	for child in upgrade_buttons.get_children():
		child.queue_free()
	
	# Create buttons for each upgrade
	for i in range(current_upgrades.size()):
		var upgrade = current_upgrades[i]
		print("LevelUpUI: Creating button for upgrade: ", upgrade.name)
		var button = create_upgrade_button(upgrade, i)
		upgrade_buttons.add_child(button)
	
	print("LevelUpUI: Created ", upgrade_buttons.get_child_count(), " buttons")

func create_upgrade_button(upgrade: UpgradeData, index: int) -> Button:
	"""Create a simple button for an upgrade"""
	var button = Button.new()
	button.text = upgrade.get_display_name() + "\n" + upgrade.get_display_description()
	button.custom_minimum_size = Vector2(400, 80)
	button.pressed.connect(_on_upgrade_button_pressed.bind(upgrade))
	return button

func _on_upgrade_button_pressed(upgrade: UpgradeData):
	"""Handle upgrade button press"""
	print("LevelUpUI: Upgrade button pressed: ", upgrade.name)
	select_upgrade(upgrade)

func select_upgrade(upgrade: UpgradeData):
	"""Select an upgrade and apply it"""
	print("LevelUpUI: Selecting upgrade: ", upgrade.name)
	selected_upgrade = upgrade
	
	# Apply the upgrade based on type
	if player:
		apply_upgrade_to_player(upgrade)
		print("LevelUpUI: Applied upgrade to player")
	
	# Hide the UI and resume game
	visible = false
	get_tree().paused = false
	
	# Emit signals
	upgrade_selected.emit(upgrade)
	level_up_completed.emit()
	
	print("LevelUpUI: Level up completed!")

func apply_upgrade_to_player(upgrade: UpgradeData):
	"""Apply an upgrade to the player based on its type"""
	if not player:
		print("LevelUpUI: ERROR - No player found!")
		return
	
	print("LevelUpUI: Applying upgrade: ", upgrade.name, " (type: ", upgrade.upgrade_type, ")")
	print("LevelUpUI: Player found: ", player)
	print("LevelUpUI: Player name: ", player.name)
	
	# Debug: Check if required components exist
	var weapon_manager = player.get_node("Components/WeaponManager")
	var player_stats = player.get_node("Components/PlayerStats")
	print("LevelUpUI: WeaponManager found: ", weapon_manager)
	print("LevelUpUI: PlayerStats found: ", player_stats)
	
	match upgrade.upgrade_type:
		UpgradeData.UpgradeType.WEAPON:
			apply_weapon_upgrade(upgrade)
		UpgradeData.UpgradeType.WEAPON_UPGRADE:
			apply_weapon_stat_upgrade(upgrade)
		UpgradeData.UpgradeType.STAT_BOOST:
			apply_stat_boost(upgrade)
		UpgradeData.UpgradeType.PASSIVE:
			apply_passive_upgrade(upgrade)
		_:
			print("LevelUpUI: ERROR - Unknown upgrade type: ", upgrade.upgrade_type)

func apply_weapon_upgrade(upgrade: UpgradeData):
	"""Apply a weapon upgrade"""
	print("LevelUpUI: Adding weapon: ", upgrade.id)
	print("LevelUpUI: Upgrade data: ", upgrade)
	
	# Get the weapon manager
	var weapon_manager = player.get_node("Components/WeaponManager")
	if not weapon_manager:
		print("LevelUpUI: ERROR - No WeaponManager found on player!")
		return
	
	print("LevelUpUI: WeaponManager found, calling add_weapon...")
	# Add the weapon (WeaponManager.add_weapon expects weapon_id and weapon_data)
	var result = weapon_manager.add_weapon(upgrade.id, upgrade)
	print("LevelUpUI: add_weapon result: ", result)

func apply_weapon_stat_upgrade(upgrade: UpgradeData):
	"""Apply a weapon stat upgrade"""
	print("LevelUpUI: Upgrading weapon stat: ", upgrade.stat_boost_type, " by ", upgrade.stat_boost_amount)
	
	# Get the weapon manager
	var weapon_manager = player.get_node("Components/WeaponManager")
	if not weapon_manager:
		print("LevelUpUI: ERROR - No WeaponManager found on player!")
		return
	
	# Upgrade the weapon stat
	weapon_manager.upgrade_weapon_stat(upgrade.stat_boost_type, upgrade.stat_boost_amount)

func apply_stat_boost(upgrade: UpgradeData):
	"""Apply a stat boost"""
	print("LevelUpUI: Applying stat boost: ", upgrade.stat_boost_type, " by ", upgrade.stat_boost_amount)
	
	# Get the player stats
	var player_stats = player.get_node("Components/PlayerStats")
	if not player_stats:
		print("LevelUpUI: ERROR - No PlayerStats found on player!")
		return
	
	print("LevelUpUI: PlayerStats found, calling apply_stat_boost...")
	# Apply the stat boost
	player_stats.apply_stat_boost(upgrade.stat_boost_type, upgrade.stat_boost_amount)
	print("LevelUpUI: Stat boost applied successfully")

func apply_passive_upgrade(upgrade: UpgradeData):
	"""Apply a passive upgrade"""
	print("LevelUpUI: Applying passive upgrade: ", upgrade.passive_effect, " with value ", upgrade.passive_value)
	
	# Get the player stats
	var player_stats = player.get_node("Components/PlayerStats")
	if not player_stats:
		print("LevelUpUI: ERROR - No PlayerStats found on player!")
		return
	
	# Apply the passive effect
	player_stats.apply_stat_boost(upgrade.passive_effect, upgrade.passive_value)
