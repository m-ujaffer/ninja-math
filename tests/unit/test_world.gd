extends GutTest

const MINI := """# name: Test Room
WWWW
W.PW
WE.W
WWWW
"""

func test_parse_markers_and_meta() -> void:
	var r := RoomData.parse(MINI)
	assert_eq(r.name, "Test Room")
	assert_eq(r.width, 4)
	assert_eq(r.depth, 4)
	assert_eq(r.player_spawn, Vector3(2.5, RoomData.FLOOR_Y, 1.5))
	assert_eq(r.enemy_spawns.size(), 1)

func test_near_side_walls_are_low() -> void:
	var r := RoomData.parse(MINI)
	# Far (north/west) walls are full height; near (south/east) edge is a 1-block lip.
	assert_eq(r.blocks.get(Vector3i(1, 3, 0)), BlockTypes.MOSSY_BRICK, "north wall tall")
	assert_false(r.blocks.has(Vector3i(1, 2, 3)), "south wall low")
	assert_false(r.blocks.has(Vector3i(3, 2, 1)), "east wall low")

func test_sumwood_room_loads() -> void:
	var r := RoomData.load_file("res://game/world/rooms/sumwood_clearing.txt")
	assert_not_null(r)
	assert_ne(r.player_spawn, Vector3.ZERO, "has a player spawn")
	assert_true(r.enemy_spawns.size() >= 6, "enough enemy spawns")
	assert_true(r.lights.size() >= 3, "has lanterns")

func test_mesher_culls_hidden_faces() -> void:
	# Two adjacent stone blocks: 12 faces minus the 2 shared = 10 quads = 60 verts.
	var blocks := {Vector3i(0, 0, 0): BlockTypes.STONE, Vector3i(1, 0, 0): BlockTypes.STONE}
	var mesh := VoxelMesher.build_mesh(blocks)
	var verts := 0
	for i in mesh.get_surface_count():
		verts += mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX].size()
	assert_eq(verts, 60)

func test_collision_merges_columns() -> void:
	var blocks := {}
	for y in 3:
		blocks[Vector3i(0, y, 0)] = BlockTypes.STONE
	blocks[Vector3i(0, 5, 0)] = BlockTypes.STONE
	var body := StaticBody3D.new()
	VoxelMesher.build_collision(blocks, body)
	assert_eq(body.get_child_count(), 2, "one box per vertical run")
	assert_eq((body.get_child(0).shape as BoxShape3D).size.y, 3.0)
	body.free()
