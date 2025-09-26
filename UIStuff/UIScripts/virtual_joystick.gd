extends Control
class_name VirtualJoystick

# Visual components
@onready var background = $Background
@onready var knob = $Knob

# Joystick settings
@export var max_distance: float = 30.0  # How far knob can move from center
@export var dead_zone: float = 5.0      # Dead zone radius

# Current state
var center_position: Vector2
var is_active: bool = false
var current_input: Vector2 = Vector2.ZERO

# Signals
signal input_changed(input_vector: Vector2)

func _ready():
	# Initially hidden
	hide()
	
	# Set up initial positions
	setup_visuals()

func setup_visuals():
	# Center the knob on the background
	if background and knob:
		knob.position = background.size / 2 - knob.size / 2
		
	# Set transparency
	modulate = Color(1, 1, 1, 0.8)  # 80% transparent

func show_at_position(pos: Vector2):
	# Position the joystick at the touch point
	position = pos - background.size / 2
	center_position = background.size / 2
	
	# Reset knob to center
	knob.position = center_position - knob.size / 2
	current_input = Vector2.ZERO
	
	# Show and activate
	show()
	is_active = true

func update_drag(global_touch_pos: Vector2):
	if not is_active:
		return
	
	# Convert global touch position to local joystick space
	var local_touch = global_touch_pos - global_position
	
	# Calculate direction from center
	var direction = local_touch - center_position
	var distance = direction.length()
	
	# Apply dead zone
	if distance < dead_zone:
		current_input = Vector2.ZERO
		knob.position = center_position - knob.size / 2
	else:
		# Clamp to max distance
		if distance > max_distance:
			direction = direction.normalized() * max_distance
			distance = max_distance
		
		# Update knob position
		knob.position = center_position + direction - knob.size / 2
		
		# Calculate input strength (0 to 1)
		var strength = (distance - dead_zone) / (max_distance - dead_zone)
		current_input = direction.normalized() * strength
	
	# Emit the input
	input_changed.emit(current_input)

func hide_joystick():
	if is_active:
		is_active = false
		current_input = Vector2.ZERO
		hide()
		input_changed.emit(Vector2.ZERO)

func get_current_input() -> Vector2:
	return current_input
