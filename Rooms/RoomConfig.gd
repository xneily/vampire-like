extends Resource
class_name RoomConfig

# Room identification
@export var room_id: String = ""
@export var grid_position: Vector2i = Vector2i.ZERO

# Room properties
@export var tags: Array[String] = []
@export var difficulty: int = 1
@export var room_type: String = "combat"

# Door configuration
@export var has_north: bool = false
@export var has_east: bool = false
@export var has_south: bool = false
@export var has_west: bool = false

# Room template
@export var template_scene: String = ""

func _init(id: String = "", pos: Vector2i = Vector2i.ZERO):
	room_id = id
	grid_position = pos
	tags = []
	difficulty = 1
	room_type = "combat"
	has_north = false
	has_east = false
	has_south = false
	has_west = false
	template_scene = ""

func add_tag(tag: String):
	"""Add a tag to the room"""
	if not has_tag(tag):
		tags.append(tag)

func remove_tag(tag: String):
	"""Remove a tag from the room"""
	tags.erase(tag)

func has_tag(tag: String) -> bool:
	"""Check if room has a specific tag"""
	return tag in tags

func set_door(direction: String, has_door: bool):
	"""Set door state for a specific direction"""
	match direction:
		"north":
			has_north = has_door
		"east":
			has_east = has_door
		"south":
			has_south = has_door
		"west":
			has_west = has_door

func get_door_count() -> int:
	"""Get total number of doors in this room"""
	var count = 0
	if has_north: count += 1
	if has_east: count += 1
	if has_south: count += 1
	if has_west: count += 1
	return count

func is_dead_end() -> bool:
	"""Check if this room is a dead end (only one door)"""
	return get_door_count() == 1

func is_corridor() -> bool:
	"""Check if this room is a corridor (exactly two doors)"""
	return get_door_count() == 2

func is_junction() -> bool:
	"""Check if this room is a junction (3 or more doors)"""
	return get_door_count() >= 3

func get_connected_directions() -> Array[String]:
	"""Get array of directions that have doors"""
	var directions = []
	if has_north: directions.append("north")
	if has_east: directions.append("east")
	if has_south: directions.append("south")
	if has_west: directions.append("west")
	return directions

func get_opposite_direction(direction: String) -> String:
	"""Get the opposite direction"""
	match direction:
		"north": return "south"
		"south": return "north"
		"east": return "west"
		"west": return "east"
		_: return ""

func get_debug_string() -> String:
	"""Convert room config to string for debugging"""
	var door_str = ""
	if has_north: door_str += "N"
	if has_east: door_str += "E"
	if has_south: door_str += "S"
	if has_west: door_str += "W"
	
	return "RoomConfig(id=%s, pos=%s, tags=%s, doors=[%s])" % [room_id, grid_position, tags, door_str]
