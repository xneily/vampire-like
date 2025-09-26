extends Node
class_name GameManager

# Game state
var is_game_running: bool = false
var game_time: float = 0.0

# References
var player: Player
var enemy_spawner: EnemySpawner
var experience_system: ExperienceSystem
var weapon_system: WeaponSystem

# Signals
signal game_started
signal game_over
signal game_paused
signal game_resumed

func _ready():
	# Find player
	player = get_tree().get_first_node_in_group("players")
	if not player:
		print("GameManager: Could not find player!")
		return
	
	# Get systems
	experience_system = player.get_node("Components/ExperienceSystem")
	weapon_system = player.get_node("Components/WeaponSystem")
	
	# Find enemy spawner
	enemy_spawner = get_tree().get_first_node_in_group("enemy_spawner")
	
	# Connect to player death
	if player.get_node("Components/PlayerStats"):
		var player_stats = player.get_node("Components/PlayerStats")
		player_stats.died.connect(_on_player_died)
	
	# Start the game
	start_game()

func _process(delta):
	if is_game_running:
		game_time += delta

func start_game():
	is_game_running = true
	game_started.emit()
	print("Game started!")

func pause_game():
	if is_game_running:
		get_tree().paused = true
		game_paused.emit()

func resume_game():
	if is_game_running:
		get_tree().paused = false
		game_resumed.emit()

func _on_player_died():
	end_game()

func end_game():
	is_game_running = false
	game_over.emit()
	print("Game over! Time survived: ", game_time, " seconds")

func get_game_time() -> float:
	return game_time

func is_game_active() -> bool:
	return is_game_running


