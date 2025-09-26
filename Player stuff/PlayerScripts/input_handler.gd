extends Node
class_name InputHandler

# Input state
var movement_input: Vector2 = Vector2.ZERO
var is_touch_active: bool = false

# Touch/joystick input (will be set by TouchInput system later)
var joystick_input: Vector2 = Vector2.ZERO

# Reference to player for health checks
var player: Player

func _ready():
	# Get reference to parent player
	player = get_parent().get_parent() as Player  # Components -> Player
	if not player:
		print("InputHandler: Could not find player reference!")

func _input(event):
	# Handle any immediate input events if needed
	pass

func get_movement_input() -> Vector2:
	# Don't allow input if player is dead
	if player and not player.is_alive():
		return Vector2.ZERO
	
	# Priority: Touch input first, then keyboard fallback
	if is_touch_active:
		# Return the raw joystick input (includes magnitude for variable speed)
		return joystick_input
	else:
		# Keyboard input fallback (always full speed)
		return get_keyboard_input()

func get_keyboard_input() -> Vector2:
	# Get keyboard input vector
	var input_dir = Vector2.ZERO
	
	if Input.is_action_pressed("move_left"):
		input_dir.x -= 1
	if Input.is_action_pressed("move_right"):
		input_dir.x += 1
	if Input.is_action_pressed("move_up"):
		input_dir.y -= 1
	if Input.is_action_pressed("move_down"):
		input_dir.y += 1
	
	return input_dir.normalized()

# Methods for TouchInput system to call
func set_joystick_input(input_vector: Vector2):
	joystick_input = input_vector
	is_touch_active = true

func clear_joystick_input():
	joystick_input = Vector2.ZERO
	is_touch_active = false
