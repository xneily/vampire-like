extends Camera2D
class_name PlayerCamera

# Camera settings
@export var follow_speed: float = 5.0  # How fast the camera follows (higher = faster)
@export var look_ahead_distance: float = 50.0  # How far ahead to look
@export var look_ahead_speed: float = 2.0  # How fast to look ahead

# References
var player: Player
var target_position: Vector2
var look_ahead_offset: Vector2 = Vector2.ZERO

# Screen shake
var shake_intensity: float = 0.0
var shake_duration: float = 0.0
var shake_timer: float = 0.0


func _ready():
	# Add to camera group
	add_to_group("camera")
	
	# Find the player
	player = get_tree().get_first_node_in_group("players")
	if not player:
		print("PlayerCamera: Could not find player!")
	
	# Set initial position
	if player:
		global_position = player.global_position

func _process(delta):
	if not player or not player.is_alive():
		return
	
	# Debug controls
	handle_debug_input()
	
	# Update look ahead based on player movement
	update_look_ahead(delta)
	
	# Calculate target position
	target_position = player.global_position + look_ahead_offset
	
	# Apply screen shake
	apply_screen_shake(delta)
	
	# Smoothly follow the player
	global_position = global_position.lerp(target_position, follow_speed * delta)

func update_look_ahead(delta):
	if not player:
		return
	
	# Get player's movement direction from input handler
	var input_handler = player.get_node("Components/InputHandler")
	if input_handler:
		var input_vector = input_handler.get_movement_input()
		
		# Calculate look ahead offset
		var target_look_ahead = input_vector * look_ahead_distance
		look_ahead_offset = look_ahead_offset.lerp(target_look_ahead, look_ahead_speed * delta)

func apply_screen_shake(delta):
	if shake_timer > 0:
		shake_timer -= delta
		
		# Calculate shake offset
		var shake_offset = Vector2(
			randf_range(-shake_intensity, shake_intensity),
			randf_range(-shake_intensity, shake_intensity)
		)
		
		# Apply shake to camera position
		global_position += shake_offset
		
		# Reduce shake intensity over time
		shake_intensity = lerp(shake_intensity, 0.0, 5.0 * delta)
	else:
		shake_intensity = 0.0

func shake(intensity: float, duration: float):
	"""Trigger screen shake effect"""
	shake_intensity = intensity
	shake_duration = duration
	shake_timer = duration

func set_follow_speed(speed: float):
	follow_speed = speed

func set_look_ahead_distance(distance: float):
	look_ahead_distance = distance

func set_look_ahead_speed(speed: float):
	look_ahead_speed = speed


func handle_debug_input():
	"""Handle debug input for testing camera features"""
	if OS.is_debug_build():
		# Test screen shake
		if Input.is_action_just_pressed("ui_select"):
			shake(15.0, 0.5)
		
