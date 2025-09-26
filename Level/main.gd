extends Node2D
class_name Main

# Scene references
@onready var player = $player
@onready var touch_input = $TouchInput
@onready var floor_manager = $FloorManager

func _ready():
	print("Main: _ready() called!")
	setup_input_system()
	setup_game()
	setup_room_system()
	print("Main: All systems set up!")

func setup_input_system():
	# Connect the touch input system to the player's input handler
	if touch_input and player:
		var player_input_handler = player.input_handler
		if player_input_handler:
			touch_input.set_player_input_handler(player_input_handler)
		else:
			print("Warning: Player InputHandler not found!")

func setup_game():
	# Any other game initialization
	# Set up camera, UI, etc.
	pass

func setup_room_system():
	"""Initialize the procedural room system"""
	if floor_manager:
		print("Main: Setting up room system...")
		# The FloorManager will auto-generate a floor on ready
		# Connect to room change signals if needed
		floor_manager.room_changed.connect(_on_room_changed)
		
		# Scale the player down to match room size
		player.scale = Vector2(0.25, 0.25)  # Make player 1/4 size
		print("Main: Player scaled to: ", player.scale)
		
		print("Main: Room system setup complete - FloorManager will handle room generation")
	else:
		print("Main: ERROR - No FloorManager found!")
	
	# FloorManager will handle room loading through SimpleRoomSystem
	print("Main: FloorManager will handle room loading")
	
	# Make sure player is on top
	if player is CanvasItem:
		player.z_index = 10
		print("Main: Player z_index set to: ", player.z_index)
	else:
		print("Main: Player is not a CanvasItem!")
	
	# Check player collision settings
	if player.has_method("get_collision_layer"):
		print("Main: Player collision layer: ", player.collision_layer)
		print("Main: Player collision mask: ", player.collision_mask)
	
	# Set up separate collision layers for player movement vs hitbox
	if player is CharacterBody2D:
		# Player movement collision (for walls/obstacles)
		player.collision_layer = 1  # Player on layer 1
		player.collision_mask = 2   # Collide with layer 2 (walls/obstacles)
		print("Main: Set player movement collision - layer: 1, mask: 2")
		
		# Add gem detection to player collision mask
		player.collision_mask = player.collision_mask | 16  # Add layer 16 (gems) to collision mask
		print("Main: Updated player collision mask to include gems: ", player.collision_mask)
		
		# Note: Physics materials don't work with CharacterBody2D in Godot 4
		# Wall sliding is handled in the movement code instead
		print("Main: Wall sliding handled in movement code")
		
		# Check if HurtBox exists and is properly configured
		var hurtbox = player.get_node("HurtBox") if player.has_node("HurtBox") else null
		if hurtbox:
			print("Main: Found player HurtBox - layer: ", hurtbox.collision_layer, ", mask: ", hurtbox.collision_mask, ", monitorable: ", hurtbox.monitorable)
		else:
			print("Main: ERROR - No HurtBox found in player scene!")

# Game management methods
func pause_game():
	get_tree().paused = true

func resume_game():
	get_tree().paused = false

func restart_game():
	get_tree().reload_current_scene()



func _on_room_changed(new_room: Room, old_room: Room):
	"""Handle room change events"""
	print("Main: Room changed to: ", new_room.room_id)
	# Position player in the new room
	if player and new_room:
		# Player should already be positioned by RoomLoader
		pass
