# Example of how to customize upgrade buttons with your tile assets
# This shows different approaches you can use

extends Node

# Example 1: Using Control nodes for button backgrounds
func create_tile_button_background(container: Control, size: Vector2i, upgrade: UpgradeData):
	"""Create a button background using your tile assets"""
	# You can add specific tiles based on upgrade type
	match upgrade.upgrade_type:
		UpgradeData.UpgradeType.WEAPON:
			# Use weapon-themed tiles
			paint_weapon_button_tiles(container, size)
		UpgradeData.UpgradeType.STAT_BOOST:
			# Use stat-themed tiles
			paint_stat_button_tiles(container, size)
		UpgradeData.UpgradeType.PASSIVE:
			# Use passive-themed tiles
			paint_passive_button_tiles(container, size)

func paint_weapon_button_tiles(container: Control, size: Vector2i):
	"""Paint weapon-themed tiles for button background"""
	# Example: Use tiles 0-8 for weapon buttons
	# You would add your actual tile sprites here
	pass

func paint_stat_button_tiles(container: Control, size: Vector2i):
	"""Paint stat-themed tiles for button background"""
	# Example: Use tiles 9-17 for stat buttons
	pass

func paint_passive_button_tiles(container: Control, size: Vector2i):
	"""Paint passive-themed tiles for button background"""
	# Example: Use tiles 18-26 for passive buttons
	pass

# Example 2: Using TextureRect with your tile sprites
func create_sprite_button_background(upgrade: UpgradeData) -> TextureRect:
	"""Create a button background using individual tile sprites"""
	var background = TextureRect.new()
	
	# Choose sprite based on upgrade type
	match upgrade.upgrade_type:
		UpgradeData.UpgradeType.WEAPON:
			background.texture = load("res://Assets/UI/UI Elements/tile_0000.png")
		UpgradeData.UpgradeType.STAT_BOOST:
			background.texture = load("res://Assets/UI/UI Elements/tile_0009.png")
		UpgradeData.UpgradeType.PASSIVE:
			background.texture = load("res://Assets/UI/UI Elements/tile_0018.png")
	
	background.stretch_mode = TextureRect.STRETCH_TILE
	background.modulate = upgrade.get_rarity_color()
	return background

# Example 3: Using 9-slice technique with your tiles
func create_nine_slice_button(size: Vector2i, upgrade: UpgradeData) -> Control:
	"""Create a 9-slice button using your tile assets"""
	var button = Control.new()
	button.custom_minimum_size = Vector2(size)
	
	# Create corner tiles
	var corners = [
		{"pos": Vector2(0, 0), "tile": "tile_0000"},
		{"pos": Vector2(size.x - 16, 0), "tile": "tile_0001"},
		{"pos": Vector2(0, size.y - 16), "tile": "tile_0002"},
		{"pos": Vector2(size.x - 16, size.y - 16), "tile": "tile_0003"}
	]
	
	# Add corner tiles
	for corner in corners:
		var tile_rect = TextureRect.new()
		tile_rect.texture = load("res://Assets/UI/UI Elements/" + corner.tile + ".png")
		tile_rect.position = corner.pos
		tile_rect.size = Vector2(16, 16)
		button.add_child(tile_rect)
	
	# Add edge tiles (simplified)
	# You would add top, bottom, left, right edges here
	
	# Add center fill
	var center = ColorRect.new()
	center.position = Vector2(16, 16)
	center.size = Vector2(size.x - 32, size.y - 32)
	center.color = Color(0.2, 0.2, 0.3, 0.8)
	button.add_child(center)
	
	return button
