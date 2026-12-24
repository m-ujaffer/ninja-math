class_name RoomData
extends RefCounted

## Parses an ASCII room layout (game/world/rooms/*.txt) into voxel blocks and
## gameplay markers. One character = one 1x1 column. Lines starting with
## "#" are comments; "key: value" comment lines set metadata.
##
## Legend
##   .  grass floor          ,  gravel path         m  moss floor
##   W  mossy brick wall (3) S  stone brick wall (2) R  rock (1-2)
##   T  tree                 B  bamboo (4-6)         ~  water (blocks movement)
##   L  lantern post (light) P  player spawn         E  enemy spawn
##   C  chest                D  exit door marker     (space) nothing
##
## Floor top is at y = 1 (block layer y = 0), so actors stand at y = 1.

const FLOOR_Y := 1.0

var name: String = ""
var meta: Dictionary = {}
var width: int = 0
var depth: int = 0
var blocks: Dictionary = {}        # Vector3i -> block id
var blockers: Array[Vector2i] = [] # columns that block movement but have no solid block (water)
var player_spawn := Vector3.ZERO
var enemy_spawns: Array[Vector3] = []
var lights: Array[Vector3] = []
var chests: Array[Vector3] = []
var exits: Array[Vector3] = []
var _rows: Array[String] = []

static func load_file(path: String, seed_value: int = 1) -> RoomData:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("RoomData: cannot read %s" % path)
		return null
	return parse(text, seed_value)

static func parse(text: String, seed_value: int = 1) -> RoomData:
	var room := RoomData.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var rows: Array[String] = []
	for line in text.split("\n"):
		if line.begins_with("#"):
			var kv := line.substr(1).strip_edges()
			var idx := kv.find(":")
			if idx > 0:
				room.meta[kv.substr(0, idx).strip_edges()] = kv.substr(idx + 1).strip_edges()
			continue
		if line.strip_edges().is_empty() and rows.is_empty():
			continue
		rows.append(line.trim_suffix("\r"))
	while not rows.is_empty() and rows[-1].strip_edges().is_empty():
		rows.pop_back()
	room.name = room.meta.get("name", "Room")
	room.depth = rows.size()
	room._rows = rows
	for z in rows.size():
		var row := rows[z]
		room.width = max(room.width, row.length())
		for x in row.length():
			room._place(row[x], x, z, rng)
	return room

func _floor(x: int, z: int, top: int = BlockTypes.GRASS) -> void:
	blocks[Vector3i(x, 0, z)] = top
	blocks[Vector3i(x, -1, z)] = BlockTypes.DIRT

func _column(x: int, z: int, id: int, from_y: int, height: int) -> void:
	for y in range(from_y, from_y + height):
		blocks[Vector3i(x, y, z)] = id

func _center(x: int, z: int) -> Vector3:
	return Vector3(x + 0.5, FLOOR_Y, z + 0.5)

func _place(ch: String, x: int, z: int, rng: RandomNumberGenerator) -> void:
	match ch:
		" ":
			return
		".", "P", "E", "C", "D":
			# Sprinkle a little moss so big floors don't look flat.
			_floor(x, z, BlockTypes.MOSS if rng.randf() < 0.12 else BlockTypes.GRASS)
			match ch:
				"P": player_spawn = _center(x, z)
				"E": enemy_spawns.append(_center(x, z))
				"C": chests.append(_center(x, z))
				"D": exits.append(_center(x, z))
		",":
			_floor(x, z, BlockTypes.GRAVEL)
		"m":
			_floor(x, z, BlockTypes.MOSS)
		"W":
			_floor(x, z)
			_column(x, z, BlockTypes.MOSSY_BRICK, 1, 1 if _faces_camera(x, z) else 3)
		"S":
			_floor(x, z)
			_column(x, z, BlockTypes.STONE_BRICK, 1, 1 if _faces_camera(x, z) else 2)
		"R":
			_floor(x, z)
			_column(x, z, BlockTypes.STONE, 1, rng.randi_range(1, 2))
		"B":
			_floor(x, z)
			_column(x, z, BlockTypes.BAMBOO, 1, rng.randi_range(4, 6))
		"~":
			blocks[Vector3i(x, -1, z)] = BlockTypes.DIRT
			blocks[Vector3i(x, 0, z)] = BlockTypes.WATER
			blockers.append(Vector2i(x, z))
		"L":
			_floor(x, z, BlockTypes.GRAVEL)
			_column(x, z, BlockTypes.PLANKS, 1, 2)
			blocks[Vector3i(x, 3, z)] = BlockTypes.LANTERN
			lights.append(Vector3(x + 0.5, 3.5, z + 0.5))
		"T":
			_floor(x, z)
			var h := rng.randi_range(3, 4)
			_column(x, z, BlockTypes.LOG, 1, h)
			_canopy(x, h + 1, z, rng)
		_:
			push_warning("RoomData: unknown tile '%s' at %d,%d" % [ch, x, z])
			_floor(x, z)

## The iso camera looks from the +X/+Z side, so walls on that outer edge
## would hide the player. Like most iso dungeon crawlers, those near-side
## walls are drawn as a low 1-block lip instead.
func _faces_camera(x: int, z: int) -> bool:
	return _is_outside(x + 1, z) or _is_outside(x, z + 1) or _is_outside(x + 1, z + 1)

func _is_outside(x: int, z: int) -> bool:
	if z < 0 or z >= _rows.size():
		return true
	var row := _rows[z]
	return x < 0 or x >= row.length() or row[x] == " "

## A rough leafy blob around the trunk top. Leaves overhanging other tiles
## don't collide with actors (they're above head height).
func _canopy(cx: int, top: int, cz: int, rng: RandomNumberGenerator) -> void:
	for dy in range(-1, 2):
		var r := 2 if dy < 1 else 1
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if abs(dx) == r and abs(dz) == r and rng.randf() < 0.7:
					continue
				var p := Vector3i(cx + dx, top + dy, cz + dz)
				if not blocks.has(p):
					blocks[p] = BlockTypes.LEAVES

func world_size() -> Vector2:
	return Vector2(width, depth)
