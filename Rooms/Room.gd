extends Node2D
class_name Room

@export var room_id: String = ""
@export var tags: Array[String] = []
@export var difficulty: int = 1
@export var grid_size: Vector2i = Vector2i(1, 1)

@export var has_n: bool = false
@export var has_e: bool = false
@export var has_s: bool = false
@export var has_w: bool = false

# Spawn positions
@onready var player_spawn: Marker2D = $Markers/PlayerSpawn

func _ready():
	update_door_visibility()

func update_door_visibility():
	if has_node("Doors/DoorN"):
		$"Doors/DoorN".visible = has_n
	if has_node("Doors/DoorE"):
		$"Doors/DoorE".visible = has_e
	if has_node("Doors/DoorS"):
		$"Doors/DoorS".visible = has_s
	if has_node("Doors/DoorW"):
		$"Doors/DoorW".visible = has_w

	if has_node("DoorAreas/DoorAreaN"):
		$"DoorAreas/DoorAreaN".monitoring = has_n
	if has_node("DoorAreas/DoorAreaE"):
		$"DoorAreas/DoorAreaE".monitoring = has_e
	if has_node("DoorAreas/DoorAreaS"):
		$"DoorAreas/DoorAreaS".monitoring = has_s
	if has_node("DoorAreas/DoorAreaW"):
		$"DoorAreas/DoorAreaW".monitoring = has_w

func set_doors(n: bool, e: bool, s: bool, w: bool):
	has_n = n
	has_e = e
	has_s = s
	has_w = w
	update_door_visibility()

func has_tag(tag: String) -> bool:
	"""Check if room has a specific tag"""
	return tag in tags

func add_tag(tag: String):
	"""Add a tag to the room"""
	if not has_tag(tag):
		tags.append(tag)

func remove_tag(tag: String):
	"""Remove a tag from the room"""
	tags.erase(tag)

func get_player_spawn_position() -> Vector2:
	"""Get the player spawn position for this room"""
	if player_spawn:
		return player_spawn.global_position
	else:
		# Fallback to room center if no spawn marker
		return global_position
