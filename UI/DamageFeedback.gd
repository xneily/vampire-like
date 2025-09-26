extends Node2D
class_name DamageFeedback

# Damage text properties
@export var font_size: int = 18
@export var text_color: Color = Color.WHITE
@export var outline_color: Color = Color.BLACK
@export var outline_width: int = 2
@export var float_speed: float = 50.0
@export var fade_time: float = 1.0
@export var float_distance: float = 30.0

# Preloaded font
var font: Font

func _ready():
	# Add to group for easy access
	add_to_group("damage_feedback")
	
	# Load a default font
	font = ThemeDB.fallback_font
	if not font:
		# Create a simple font if none available
		font = FontFile.new()

func show_damage(amount: int, position: Vector2, is_crit: bool = false):
	"""Show damage number at the specified position"""
	var damage_text = Label.new()
	damage_text.text = str(amount)
	damage_text.position = position
	
	# Set z-index to appear above everything
	damage_text.z_index = 200  # Much higher to ensure visibility above everything
	
	# Set font properties
	damage_text.add_theme_font_size_override("font_size", font_size)
	damage_text.add_theme_color_override("font_color", text_color)
	damage_text.add_theme_color_override("font_outline_color", outline_color)
	damage_text.add_theme_constant_override("outline_size", outline_width)
	
	# Make it bold for crits
	if is_crit:
		damage_text.add_theme_font_size_override("font_size", font_size + 8)
		damage_text.add_theme_color_override("font_color", Color.YELLOW)
		damage_text.text = str(amount) + "!"
	
	# Add to scene
	get_tree().current_scene.add_child(damage_text)
	
	# Animate the damage text
	animate_damage_text(damage_text)

func animate_damage_text(damage_text: Label):
	"""Animate the damage text floating up and fading out"""
	var tween = create_tween()
	tween.set_parallel(true)  # Allow multiple animations at once
	
	# Float upward
	var start_pos = damage_text.position
	var end_pos = start_pos + Vector2(0, -float_distance)
	tween.tween_property(damage_text, "position", end_pos, fade_time)
	
	# Fade out
	tween.tween_property(damage_text, "modulate:a", 0.0, fade_time)
	
	# Scale up slightly for effect
	var start_scale = Vector2.ONE
	var end_scale = Vector2.ONE * 1.2
	tween.tween_property(damage_text, "scale", end_scale, fade_time * 0.3)
	tween.tween_property(damage_text, "scale", start_scale, fade_time * 0.7).set_delay(fade_time * 0.3)
	
	# Remove after animation
	tween.tween_callback(damage_text.queue_free).set_delay(fade_time)

func show_heal(amount: int, position: Vector2):
	"""Show healing number at the specified position"""
	var heal_text = Label.new()
	heal_text.text = "+" + str(amount)
	heal_text.position = position
	
	# Set z-index to appear above everything
	heal_text.z_index = 200  # Much higher to ensure visibility above everything
	
	# Set font properties (green for healing)
	heal_text.add_theme_font_size_override("font_size", font_size)
	heal_text.add_theme_color_override("font_color", Color.GREEN)
	heal_text.add_theme_color_override("font_outline_color", outline_color)
	heal_text.add_theme_constant_override("outline_size", outline_width)
	
	# Add to scene
	get_tree().current_scene.add_child(heal_text)
	
	# Animate the heal text
	animate_damage_text(heal_text)

func show_xp(amount: int, position: Vector2):
	"""Show XP gain at the specified position"""
	var xp_text = Label.new()
	xp_text.text = "+" + str(amount) + " XP"
	xp_text.position = position
	
	# Set z-index to appear above everything
	xp_text.z_index = 200  # Much higher to ensure visibility above everything
	
	# Set font properties (blue for XP)
	xp_text.add_theme_font_size_override("font_size", font_size - 4)
	xp_text.add_theme_color_override("font_color", Color.CYAN)
	xp_text.add_theme_color_override("font_outline_color", outline_color)
	xp_text.add_theme_constant_override("outline_size", outline_width)
	
	# Add to scene
	get_tree().current_scene.add_child(xp_text)
	
	# Animate the XP text
	animate_damage_text(xp_text)

func show_gem_collected(gem_type: String, value: int, position: Vector2):
	"""Show gem collection feedback"""
	var gem_text = Label.new()
	gem_text.text = "+" + str(value) + " " + gem_type.to_upper()
	gem_text.position = position
	
	# Set z-index to appear above everything
	gem_text.z_index = 200  # Much higher to ensure visibility above everything
	
	# Color based on gem type
	match gem_type:
		"xp":
			gem_text.add_theme_color_override("font_color", Color.CYAN)
		"health":
			gem_text.add_theme_color_override("font_color", Color.GREEN)
		"speed":
			gem_text.add_theme_color_override("font_color", Color.YELLOW)
		"damage":
			gem_text.add_theme_color_override("font_color", Color.RED)
		_:
			gem_text.add_theme_color_override("font_color", Color.WHITE)
	
	# Set font properties
	gem_text.add_theme_font_size_override("font_size", font_size - 4)
	gem_text.add_theme_color_override("font_outline_color", outline_color)
	gem_text.add_theme_constant_override("outline_size", outline_width)
	
	# Add to scene
	get_tree().current_scene.add_child(gem_text)
	
	# Animate the gem text
	animate_damage_text(gem_text)
