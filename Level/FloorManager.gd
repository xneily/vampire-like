extends Node
class_name FloorManager

# Simple floor management system
var current_floor: int = 1
var simple_room_system: SimpleRoomSystem

# Player reference
var player: Player = null

# Signals
signal floor_completed(floor_number: int)
signal room_cleared(room: Room)
signal room_changed(new_room: Room)

func _ready():
	print("FloorManager: _ready() called!")
	
	# Get player reference
	player = get_tree().get_first_node_in_group("players")
	if not player:
		print("FloorManager: Warning - No player found!")
	
	# Initialize simple room system
	simple_room_system = SimpleRoomSystem.new()
	simple_room_system.name = "SimpleRoomSystem"
	add_child(simple_room_system)
	
	print("FloorManager: Simple room system initialized")
	
	# Wait a frame for the system to be ready
	await get_tree().process_frame
	
	# Connect signals after the system is ready
	simple_room_system.room_changed.connect(_on_room_changed)
	simple_room_system.room_cleared.connect(_on_room_cleared)
	
	print("FloorManager: Signals connected")
	
	# Start the game
	start_game()

func start_game():
	"""Start the game with the simple room system"""
	print("FloorManager: Starting game with simple room system")
	simple_room_system.start_game()

func _on_room_changed(new_room: Room):
	"""Handle room change"""
	print("FloorManager: Room changed to: ", new_room.room_id)
	room_changed.emit(new_room)

func _on_room_cleared(room: Room):
	"""Handle room cleared"""
	print("FloorManager: Room cleared: ", room.room_id)
	room_cleared.emit(room)

func get_current_floor() -> int:
	"""Get current floor number"""
	return current_floor

func advance_floor():
	"""Advance to next floor"""
	current_floor += 1
	print("FloorManager: Advanced to floor: ", current_floor)
	
	# Restart the simple room system for next floor
	simple_room_system.start_game()

func get_room_count() -> int:
	"""Get number of rooms visited"""
	return simple_room_system.get_room_count()

func get_current_room() -> Room:
	"""Get current room"""
	return simple_room_system.get_current_room()
