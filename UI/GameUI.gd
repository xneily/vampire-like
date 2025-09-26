extends CanvasLayer
class_name GameUI

# UI References
@onready var health_bar = $HealthBar
@onready var level_label = $LevelLabel
@onready var xp_bar = $XPBar
@onready var wave_label = $WaveLabel
@onready var enemy_count_label = $EnemyCountLabel

# References
var player: Player
var experience_system: ExperienceSystem
var enemy_spawner: EnemySpawner
var room_enemy_spawner: RoomEnemySpawner

func _ready():
	# Find player and systems
	player = get_tree().get_first_node_in_group("players")
	if player:
		experience_system = player.get_node("Components/ExperienceSystem")
		if experience_system:
			experience_system.xp_gained.connect(_on_xp_gained)
			experience_system.level_up.connect(_on_level_up)
	
	enemy_spawner = get_tree().get_first_node_in_group("enemy_spawner")
	if enemy_spawner:
		enemy_spawner.wave_completed.connect(_on_wave_completed)
	
	# Get room enemy spawner for stage system
	room_enemy_spawner = get_tree().get_first_node_in_group("room_enemy_spawner")
	if room_enemy_spawner:
		print("GameUI: Found room enemy spawner, connecting signals...")
		room_enemy_spawner.stage_completed.connect(_on_stage_completed)
		room_enemy_spawner.enemy_count_updated.connect(_on_enemy_count_updated)
		print("GameUI: Connected to room enemy spawner signals")
	else:
		print("GameUI: No room enemy spawner found initially, will retry...")
		# Retry finding the spawner after a short delay
		await get_tree().create_timer(0.1).timeout
		room_enemy_spawner = get_tree().get_first_node_in_group("room_enemy_spawner")
		if room_enemy_spawner:
			print("GameUI: Found room enemy spawner on retry, connecting signals...")
			room_enemy_spawner.stage_completed.connect(_on_stage_completed)
			room_enemy_spawner.enemy_count_updated.connect(_on_enemy_count_updated)
			print("GameUI: Connected to room enemy spawner signals on retry")
		else:
			print("GameUI: ERROR - Still no room enemy spawner found after retry!")
	
	# Connect to player health
	if player and player.get_node("Components/PlayerStats"):
		var player_stats = player.get_node("Components/PlayerStats")
		player_stats.health_changed.connect(_on_health_changed)
	
	# Initialize UI
	update_ui()
	
	# Test: Force set enemy count label to show it's working
	if enemy_count_label:
		enemy_count_label.text = "Enemies: 0/0 (Testing)"
		enemy_count_label.visible = true
		print("GameUI: Set test text on enemy count label")
	else:
		print("GameUI: ERROR - EnemyCountLabel not found in scene!")
	
	# Start periodic UI updates to catch any missed signals
	start_ui_update_timer()

func _on_health_changed(current: int, maximum: int):
	if health_bar:
		health_bar.value = float(current) / float(maximum) * 100.0

func _on_xp_gained(amount: int, total_xp: int):
	update_xp_bar()

func _on_level_up(new_level: int):
	update_level_display()
	update_xp_bar()

func _on_wave_completed(wave_number: int):
	if wave_label:
		wave_label.text = "Wave: " + str(wave_number)

func _on_stage_completed(stage: int):
	"""Handle stage completion from room system"""
	if wave_label:
		wave_label.text = "Stage: " + str(stage)

func _on_enemy_count_updated(killed: int, total: int):
	"""Update enemy count display"""
	print("GameUI: Received enemy_count_updated signal: ", killed, "/", total)
	if enemy_count_label:
		enemy_count_label.text = "Enemies: " + str(killed) + "/" + str(total)
		print("GameUI: Updated enemy count label to: ", enemy_count_label.text)
		# Make sure the label is visible
		enemy_count_label.visible = true
	else:
		print("GameUI: ERROR - No enemy_count_label found!")
		# Try to find it again
		enemy_count_label = $EnemyCountLabel
		if enemy_count_label:
			print("GameUI: Found enemy_count_label on retry")
			enemy_count_label.text = "Enemies: " + str(killed) + "/" + str(total)
			enemy_count_label.visible = true
		else:
			print("GameUI: Still no enemy_count_label found!")
	print("GameUI: Enemy count updated: ", killed, "/", total)

func update_ui():
	update_health_bar()
	update_level_display()
	update_xp_bar()
	update_wave_display()

func update_health_bar():
	if health_bar and player and player.get_node("Components/PlayerStats"):
		var player_stats = player.get_node("Components/PlayerStats")
		var current = player_stats.get_current_health()
		var maximum = player_stats.get_max_health()
		health_bar.value = float(current) / float(maximum) * 100.0

func update_level_display():
	if level_label and experience_system:
		level_label.text = "Level: " + str(experience_system.get_current_level())

func update_xp_bar():
	if xp_bar and experience_system:
		xp_bar.value = experience_system.get_xp_progress() * 100.0

func update_wave_display():
	# Prioritize stage system over wave system
	if wave_label and room_enemy_spawner:
		wave_label.text = "Stage: " + str(room_enemy_spawner.current_stage)
	elif wave_label and enemy_spawner:
		wave_label.text = "Wave: " + str(enemy_spawner.current_wave)

func start_ui_update_timer():
	"""Start a timer to periodically update UI as fallback"""
	var timer = Timer.new()
	timer.wait_time = 0.5  # Update every 0.5 seconds
	timer.timeout.connect(_on_ui_update_timer)
	add_child(timer)
	timer.start()

func _on_ui_update_timer():
	"""Periodic UI update as fallback"""
	print("GameUI: Periodic UI update - room_enemy_spawner: ", room_enemy_spawner, ", enemy_count_label: ", enemy_count_label)
	if room_enemy_spawner and enemy_count_label:
		var killed = room_enemy_spawner.enemies_killed
		var total = room_enemy_spawner.total_enemies_to_spawn
		print("GameUI: Periodic update - killed: ", killed, ", total: ", total)
		if total > 0:  # Only update if we have a valid total
			enemy_count_label.text = "Enemies: " + str(killed) + "/" + str(total)
			enemy_count_label.visible = true
			print("GameUI: Updated enemy count via periodic timer: ", enemy_count_label.text)
		else:
			print("GameUI: Total is 0, not updating UI")
	else:
		print("GameUI: Missing room_enemy_spawner or enemy_count_label")
