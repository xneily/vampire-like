extends CanvasLayer
class_name TouchInput

# Components
@onready var joystick = $VirtualJoystick
@onready var touch_area = $TouchArea

# Touch state
var current_touch_index: int = -1
var is_dragging: bool = false

# Reference to player's InputHandler (set from main scene)
var player_input_handler: InputHandler

func _ready():
	# Set up full-screen touch detection
	setup_touch_area()
	
	# Connect joystick signals
	if joystick:
		joystick.input_changed.connect(_on_joystick_input_changed)

func setup_touch_area():
	if touch_area:
		# Make touch area cover entire screen
		touch_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		
		# Connect touch events
		touch_area.gui_input.connect(_on_touch_area_input)

func set_player_input_handler(handler: InputHandler):
	player_input_handler = handler

func _on_touch_area_input(event: InputEvent):
	# Handle touch/mouse input
	if event is InputEventScreenTouch:
		handle_touch(event)
	elif event is InputEventScreenDrag:
		handle_drag(event)
	elif event is InputEventMouseButton:
		# For testing on desktop
		handle_mouse_button(event)
	elif event is InputEventMouseMotion and is_dragging:
		# For testing on desktop
		handle_mouse_motion(event)

func handle_touch(event: InputEventScreenTouch):
	if event.pressed and current_touch_index == -1:
		# Start new touch
		start_joystick(event.position, event.index)
	elif not event.pressed and event.index == current_touch_index:
		# End current touch
		end_joystick()

func handle_drag(event: InputEventScreenDrag):
	if event.index == current_touch_index:
		# Update joystick drag
		update_joystick(event.position)

func handle_mouse_button(event: InputEventMouseButton):
	# Desktop testing support
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and current_touch_index == -1:
			start_joystick(event.position, 0)
		elif not event.pressed and current_touch_index == 0:
			end_joystick()

func handle_mouse_motion(event: InputEventMouseMotion):
	# Desktop testing support
	if current_touch_index == 0:
		update_joystick(event.position)

func start_joystick(pos: Vector2, touch_index: int):
	current_touch_index = touch_index
	is_dragging = true
	
	if joystick:
		joystick.show_at_position(pos)

func update_joystick(pos: Vector2):
	if joystick and is_dragging:
		joystick.update_drag(pos)

func end_joystick():
	current_touch_index = -1
	is_dragging = false
	
	if joystick:
		joystick.hide_joystick()

func _on_joystick_input_changed(input_vector: Vector2):
	# Forward input to player's InputHandler
	if player_input_handler:
		if input_vector == Vector2.ZERO:
			player_input_handler.clear_joystick_input()
		else:
			player_input_handler.set_joystick_input(input_vector)
