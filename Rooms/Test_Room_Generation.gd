# Test script to see your new room in action
extends Node

func _ready():
	print("=== Testing Room Generation with room_2 ===")
	
	# Get the room generator
	var room_generator = get_tree().get_first_node_in_group("room_generator")
	if not room_generator:
		print("ERROR: No RoomGenerator found!")
		return
	
	# Generate a test floor
	var floor_data = room_generator.generate_floor(12345)  # Fixed seed for testing
	print("Generated floor with ", floor_data.rooms.size(), " rooms")
	
	# Print room types
	for pos in floor_data.rooms.keys():
		var room = floor_data.rooms[pos]
		print("Room at ", pos, ": ", room.room_id, " - Tags: ", room.tags)
	
	# Count room types
	var room_type_count = {}
	for room in floor_data.rooms.values():
		for tag in room.tags:
			if tag.starts_with("combat"):
				room_type_count[tag] = room_type_count.get(tag, 0) + 1
	
	print("Room type distribution:")
	for type in room_type_count.keys():
		print("  ", type, ": ", room_type_count[type], " rooms")
	
	print("=== Test Complete ===")


