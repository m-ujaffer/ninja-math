extends SceneTree

## Generates assets/textures/blocks.png: the 16 px voxel block atlas.
## Run:  godot --headless --path . -s tools/gen_block_atlas.gd
##
## This is a procedural *starting point* — an artist can repaint the PNG in
## Aseprite/Blockbench later without touching code, as long as tile slots
## stay where BlockTypes.gd expects them (8 columns, 16 px each).

const TILE := 16
const COLS := 8
const ROWS := 4
const OUT := "res://assets/textures/blocks.png"

var rng := RandomNumberGenerator.new()
var img: Image

func _init() -> void:
	rng.seed = 20261224
	img = Image.create(TILE * COLS, TILE * ROWS, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 0, 1))

	_noise_tile(0, Color("4a7a3a"), 0.08)                  # 0 grass top
	_grass_side(1)                                         # 1 grass side
	_noise_tile(2, Color("7a5536"), 0.10)                  # 2 dirt
	_noise_tile(3, Color("7c7f86"), 0.12)                  # 3 stone
	_bricks(4, Color("6d7268"), Color("3f443d"), true)     # 4 mossy stone brick
	_log_side(5)                                           # 5 log side
	_log_top(6)                                            # 6 log top
	_leaves(7)                                             # 7 leaves
	_bamboo(8)                                             # 8 bamboo
	_gravel(9)                                             # 9 path gravel
	_noise_tile(10, Color("2b5f8a"), 0.06)                 # 10 water
	_lantern(11)                                           # 11 paper lantern (emissive)
	_planks(12)                                            # 12 wood planks
	_roof(13)                                              # 13 red roof tile
	_noise_tile(14, Color("2a2333"), 0.08)                 # 14 void stone
	_noise_tile(15, Color("e8eef5"), 0.04)                 # 15 snow
	_bricks(16, Color("8a8f96"), Color("4a4e55"), false)   # 16 stone brick
	_moss(17)                                              # 17 moss floor (darker grass)
	_abacus_bead(18)                                       # 18 abacus bead block (emissive gold)
	_noise_tile(19, Color("1a1420"), 0.05)                 # 19 null corruption

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/textures"))
	var err := img.save_png(OUT)
	print("gen_block_atlas: wrote %s (%s)" % [OUT, error_string(err)])
	quit(0 if err == OK else 1)

# ─── helpers ────────────────────────────────────────────────────────────────

func _origin(idx: int) -> Vector2i:
	return Vector2i((idx % COLS) * TILE, (idx / COLS) * TILE)

func _px(idx: int, x: int, y: int, c: Color) -> void:
	var o := _origin(idx)
	img.set_pixel(o.x + x, o.y + y, c)

func _jitter(c: Color, amt: float) -> Color:
	var d := rng.randf_range(-amt, amt)
	return Color(clampf(c.r + d, 0, 1), clampf(c.g + d, 0, 1), clampf(c.b + d, 0, 1), c.a)

func _noise_tile(idx: int, base: Color, amt: float) -> void:
	for y in TILE:
		for x in TILE:
			_px(idx, x, y, _jitter(base, amt))

func _grass_side(idx: int) -> void:
	_noise_tile(idx, Color("7a5536"), 0.10)
	for x in TILE:
		var depth := 3 + rng.randi_range(0, 2)
		for y in depth:
			_px(idx, x, y, _jitter(Color("4a7a3a"), 0.08))

func _bricks(idx: int, face: Color, mortar: Color, mossy: bool) -> void:
	for y in TILE:
		for x in TILE:
			var row := y / 4
			var offset := 4 if row % 2 == 1 else 0
			var is_mortar := y % 4 == 3 or (x + offset) % 8 == 7
			var c := mortar if is_mortar else _jitter(face, 0.07)
			if mossy and not is_mortar and rng.randf() < 0.18:
				c = _jitter(Color("4c7a3a"), 0.06)
			_px(idx, x, y, c)

func _log_side(idx: int) -> void:
	for y in TILE:
		for x in TILE:
			var stripe := 0.06 if x % 4 == 0 else 0.0
			_px(idx, x, y, _jitter(Color("5b4027").darkened(stripe * 3), 0.05))

func _log_top(idx: int) -> void:
	for y in TILE:
		for x in TILE:
			var d := Vector2(x - 7.5, y - 7.5).length()
			var c := Color("5b4027") if d > 6.5 else (Color("a07a4f") if int(d) % 2 == 0 else Color("8a6640"))
			_px(idx, x, y, _jitter(c, 0.04))

func _leaves(idx: int) -> void:
	for y in TILE:
		for x in TILE:
			var c := Color("24522a") if rng.randf() < 0.7 else Color("163a1c")
			if rng.randf() < 0.08:
				c = Color("3f7a3a")
			_px(idx, x, y, _jitter(c, 0.05))

func _bamboo(idx: int) -> void:
	for y in TILE:
		for x in TILE:
			var c := Color("7fb24a")
			if x < 2 or x > 13:
				c = Color("4d7a2c")
			if y == 7 or y == 15:
				c = Color("a8cf6a")
			_px(idx, x, y, _jitter(c, 0.04))

func _gravel(idx: int) -> void:
	for y in TILE:
		for x in TILE:
			var c := Color("9a8f7c") if rng.randf() < 0.6 else Color("766c5d")
			_px(idx, x, y, _jitter(c, 0.06))

func _lantern(idx: int) -> void:
	for y in TILE:
		for x in TILE:
			var c := Color("ffcf6a")
			if y < 2 or y > 13:
				c = Color("3a2418")
			elif y % 4 == 1:
				c = Color("e08a3a")
			_px(idx, x, y, _jitter(c, 0.03))

func _planks(idx: int) -> void:
	for y in TILE:
		for x in TILE:
			var c := Color("9c7146")
			if y % 4 == 3:
				c = Color("5e4027")
			elif (x + (y / 4) * 5) % 16 == 0:
				c = Color("6e4c2e")
			_px(idx, x, y, _jitter(c, 0.04))

func _roof(idx: int) -> void:
	for y in TILE:
		for x in TILE:
			var c := Color("a83a2c")
			if y % 4 == 3:
				c = Color("6a2018")
			elif x % 4 == 0 and (y / 4) % 2 == 0:
				c = Color("7e281e")
			_px(idx, x, y, _jitter(c, 0.04))

func _moss(idx: int) -> void:
	for y in TILE:
		for x in TILE:
			var c := Color("3b6b30") if rng.randf() < 0.8 else Color("5a4a2e")
			_px(idx, x, y, _jitter(c, 0.06))

func _abacus_bead(idx: int) -> void:
	for y in TILE:
		for x in TILE:
			var d := Vector2(x - 7.5, y - 7.5).length()
			var c := Color("ffe08a") if d < 5 else (Color("c99a2e") if d < 7 else Color("5a3a18"))
			_px(idx, x, y, c)
