class_name BlockTypes
extends RefCounted

## Block registry: maps a block id to atlas tiles (assets/textures/blocks.png,
## 8 columns x 16 px) and rendering flags. Tile indices match
## tools/gen_block_atlas.gd.

const ATLAS_PATH := "res://assets/textures/blocks.png"
const ATLAS_COLS := 8
const ATLAS_ROWS := 4

enum {
	AIR = 0,
	GRASS, DIRT, STONE, MOSSY_BRICK, LOG, LEAVES, BAMBOO, GRAVEL,
	WATER, LANTERN, PLANKS, ROOF, VOID_STONE, SNOW, STONE_BRICK, MOSS, BEAD, NULL_ROCK,
}

## id -> {top, side, bottom: atlas tile, emissive: bool, collide: bool}
const DEFS := {
	GRASS:       {"top": 0,  "side": 1,  "bottom": 2},
	DIRT:        {"top": 2,  "side": 2,  "bottom": 2},
	STONE:       {"top": 3,  "side": 3,  "bottom": 3},
	MOSSY_BRICK: {"top": 4,  "side": 4,  "bottom": 4},
	LOG:         {"top": 6,  "side": 5,  "bottom": 6},
	LEAVES:      {"top": 7,  "side": 7,  "bottom": 7},
	BAMBOO:      {"top": 8,  "side": 8,  "bottom": 8},
	GRAVEL:      {"top": 9,  "side": 9,  "bottom": 9},
	WATER:       {"top": 10, "side": 10, "bottom": 10, "collide": false},
	LANTERN:     {"top": 11, "side": 11, "bottom": 11, "emissive": true},
	PLANKS:      {"top": 12, "side": 12, "bottom": 12},
	ROOF:        {"top": 13, "side": 13, "bottom": 13},
	VOID_STONE:  {"top": 14, "side": 14, "bottom": 14},
	SNOW:        {"top": 15, "side": 15, "bottom": 15},
	STONE_BRICK: {"top": 16, "side": 16, "bottom": 16},
	MOSS:        {"top": 17, "side": 17, "bottom": 2},
	BEAD:        {"top": 18, "side": 18, "bottom": 18, "emissive": true},
	NULL_ROCK:   {"top": 19, "side": 19, "bottom": 19},
}

static func tile_for(id: int, face: String) -> int:
	return DEFS[id].get(face, DEFS[id]["side"])

static func is_emissive(id: int) -> bool:
	return DEFS.has(id) and DEFS[id].get("emissive", false)

static func collides(id: int) -> bool:
	return DEFS.has(id) and DEFS[id].get("collide", true)

## UV rect (0..1) of an atlas tile, inset half a texel to avoid bleeding.
static func tile_uv(tile: int) -> Rect2:
	var w := 1.0 / ATLAS_COLS
	var h := 1.0 / ATLAS_ROWS
	var inset_x := 0.5 / (ATLAS_COLS * 16.0)
	var inset_y := 0.5 / (ATLAS_ROWS * 16.0)
	var x := (tile % ATLAS_COLS) * w
	var y := (tile / ATLAS_COLS) * h
	return Rect2(x + inset_x, y + inset_y, w - 2 * inset_x, h - 2 * inset_y)

static var _material: StandardMaterial3D
static var _emissive_material: StandardMaterial3D
static var _cutout_material: ShaderMaterial

## Material for blocks above the floor: same look, plus the see-through
## hole around the player (voxel_cutout.gdshader). Level updates its
## player_pos / view_dir every frame.
static func cutout_material() -> ShaderMaterial:
	if _cutout_material == null:
		_cutout_material = ShaderMaterial.new()
		_cutout_material.shader = load("res://game/world/voxel_cutout.gdshader")
		_cutout_material.set_shader_parameter("atlas", load(ATLAS_PATH))
	return _cutout_material

static func material(emissive: bool = false) -> StandardMaterial3D:
	if _material == null:
		var tex: Texture2D = load(ATLAS_PATH)
		_material = StandardMaterial3D.new()
		_material.albedo_texture = tex
		_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		_material.vertex_color_use_as_albedo = true  # baked ambient occlusion
		_material.roughness = 1.0
		_emissive_material = _material.duplicate()
		_emissive_material.emission_enabled = true
		_emissive_material.emission_texture = tex
		_emissive_material.emission_energy_multiplier = 1.6
	return _emissive_material if emissive else _material
