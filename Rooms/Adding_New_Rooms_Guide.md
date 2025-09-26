# Adding New Rooms to Procedural System

## How to Add New Room Types

### **1. Create Your Room Scene**
- Create a new `.tscn` file (e.g., `room_3.tscn`)
- Make sure it follows the same structure as existing rooms:
  - Has `Room` script attached
  - Has `DoorAreas` node with `DoorAreaN`, `DoorAreaE`, `DoorAreaS`, `DoorAreaW`
  - Has `TileMaps` node for the room layout
  - Has collision layers for walls

### **2. Add to RoomGenerator.gd**
In `load_room_templates()` function, add your new room:
```gdscript
room_templates = {
    "combat": preload("res://room.tscn"),
    "combat_2": preload("res://room_2.tscn"),
    "combat_3": preload("res://room_3.tscn"),  # Add this line
    "start": preload("res://room.tscn"),
    "boss": preload("res://room.tscn"),
    "shop": preload("res://room.tscn"),
    "treasure": preload("res://room.tscn")
}
```

### **3. Update Room Type Selection**
In `choose_combat_room_type()` function, add your new type:
```gdscript
func choose_combat_room_type() -> String:
    var combat_types = ["combat", "combat_2", "combat_3"]  # Add "combat_3"
    var chosen_type = combat_types[rng.randi() % combat_types.size()]
    return chosen_type
```

### **4. Update RoomLoader.gd**
In `get_room_template()` function, add your new room type:
```gdscript
func get_room_template(room_config: RoomConfig) -> PackedScene:
    if room_config.has_tag("combat_3"):
        var room_scene = preload("res://room_3.tscn")
        return room_scene
    elif room_config.has_tag("combat_2"):
        var room_scene = preload("res://room_2.tscn")
        return room_scene
    # ... etc
```

## **🎯 Current Room Types:**

- **`combat`** → Uses `room.tscn`
- **`combat_2`** → Uses `room_2.tscn` (your new room!)
- **`start`** → Uses `room.tscn` (starting room)
- **`boss`** → Uses `room.tscn` (boss room)
- **`shop`** → Uses `room.tscn` (shop room)
- **`treasure`** → Uses `room.tscn` (treasure room)

## **🎮 How It Works:**

1. **Room Generation** → `RoomGenerator` creates a procedural layout
2. **Room Selection** → Randomly chooses between available room types
3. **Room Loading** → `RoomLoader` instantiates the correct room scene
4. **Room Connection** → Doors connect adjacent rooms automatically

## **✨ Benefits:**

- **Procedural Variety** → Different room layouts appear randomly
- **Easy to Add** → Just follow the 4 steps above
- **Automatic Integration** → New rooms work with existing systems
- **Binding of Isaac Style** → Rooms connect with doors like in BoI

Your `room_2.tscn` is now integrated and will appear randomly in the procedural generation! 🎉


