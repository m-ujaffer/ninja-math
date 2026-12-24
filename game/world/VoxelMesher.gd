class_name VoxelMesher
extends RefCounted

## Turns a block grid into a renderable ArrayMesh plus collision.
##
## - Hidden faces between solid blocks are culled.
## - Each face gets per-vertex ambient occlusion (darker in corners), which is
##   most of what makes voxel scenes read as "chunky and lit".
## - Emissive blocks (lanterns, beads) go in a second surface/material.
##
## Block positions are Vector3i; block (x, y, z) fills [x, x+1] etc. in world
## units, so y = 0 is the floor layer whose top face is at height 1.

const FACES := [
	# normal,              4 corners (counter-clockwise seen from outside),        atlas face
	{"n": Vector3i(0, 1, 0),  "v": [Vector3(0,1,0), Vector3(1,1,0), Vector3(1,1,1), Vector3(0,1,1)], "f": "top"},
	{"n": Vector3i(0, -1, 0), "v": [Vector3(0,0,1), Vector3(1,0,1), Vector3(1,0,0), Vector3(0,0,0)], "f": "bottom"},
	{"n": Vector3i(1, 0, 0),  "v": [Vector3(1,1,1), Vector3(1,1,0), Vector3(1,0,0), Vector3(1,0,1)], "f": "side"},
	{"n": Vector3i(-1, 0, 0), "v": [Vector3(0,1,0), Vector3(0,1,1), Vector3(0,0,1), Vector3(0,0,0)], "f": "side"},
	{"n": Vector3i(0, 0, 1),  "v": [Vector3(0,1,1), Vector3(1,1,1), Vector3(1,0,1), Vector3(0,0,1)], "f": "side"},
	{"n": Vector3i(0, 0, -1), "v": [Vector3(1,1,0), Vector3(0,1,0), Vector3(0,0,0), Vector3(1,0,0)], "f": "side"},
]

const AO_STRENGTH := [1.0, 0.78, 0.62, 0.48]

## blocks: Dictionary[Vector3i -> int block id]
static func build_mesh(blocks: Dictionary) -> ArrayMesh:
	# Three surfaces: floor layer (plain), raised blocks (x-ray cutout
	# shader so they never hide the player), and emissive blocks.
	var opaque := SurfaceTool.new()
	var raised := SurfaceTool.new()
	var glow := SurfaceTool.new()
	opaque.begin(Mesh.PRIMITIVE_TRIANGLES)
	raised.begin(Mesh.PRIMITIVE_TRIANGLES)
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_opaque := false
	var has_raised := false
	var has_glow := false

	for pos in blocks:
		var id: int = blocks[pos]
		if id == BlockTypes.AIR:
			continue
		var emissive := BlockTypes.is_emissive(id)
		var is_raised: bool = pos.y >= 1 and not emissive
		var st := glow if emissive else (raised if is_raised else opaque)
		for face in FACES:
			var n: Vector3i = face["n"]
			var neighbour: int = blocks.get(pos + n, BlockTypes.AIR)
			if _occludes(neighbour, id):
				continue
			_add_face(st, blocks, pos, face, BlockTypes.tile_for(id, face["f"]))
			if emissive:
				has_glow = true
			elif is_raised:
				has_raised = true
			else:
				has_opaque = true

	var mesh := ArrayMesh.new()
	if has_opaque:
		opaque.generate_tangents()
		opaque.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, BlockTypes.material(false))
	if has_raised:
		raised.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, BlockTypes.cutout_material())
	if has_glow:
		glow.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, BlockTypes.material(true))
	return mesh

## A face is hidden only behind a solid opaque block. Water next to water is
## culled too, so lakes are one surface.
static func _occludes(neighbour: int, self_id: int) -> bool:
	if neighbour == BlockTypes.AIR:
		return false
	if neighbour == BlockTypes.WATER:
		return self_id == BlockTypes.WATER
	if neighbour == BlockTypes.LEAVES:
		return self_id == BlockTypes.LEAVES
	return true

static func _add_face(st: SurfaceTool, blocks: Dictionary, pos: Vector3i, face: Dictionary, tile: int) -> void:
	var n: Vector3i = face["n"]
	var corners: Array = face["v"]
	var uv := BlockTypes.tile_uv(tile)
	# UVs for corners in the same order: top-left, top-right, bottom-right, bottom-left
	var uvs := [
		uv.position,
		uv.position + Vector2(uv.size.x, 0),
		uv.position + uv.size,
		uv.position + Vector2(0, uv.size.y),
	]
	var ao: Array = []
	for c in corners:
		ao.append(_corner_ao(blocks, pos, n, c))
	# Flip the quad's diagonal when it gives smoother AO (classic voxel trick).
	var order := [0, 1, 2, 0, 2, 3]
	if ao[0] + ao[2] < ao[1] + ao[3]:
		order = [1, 2, 3, 1, 3, 0]
	var base := Vector3(pos)
	for i in order:
		var shade: float = AO_STRENGTH[ao[i]]
		st.set_color(Color(shade, shade, shade))
		st.set_normal(Vector3(n))
		st.set_uv(uvs[i])
		st.add_vertex(base + corners[i])

## Counts occluders (0..3) around a vertex, sampled in the layer the face looks into.
static func _corner_ao(blocks: Dictionary, pos: Vector3i, n: Vector3i, corner: Vector3) -> int:
	var front := pos + n
	# Direction from block centre to this corner, on the two axes of the face plane.
	var d := Vector3i(
		1 if corner.x > 0.5 else -1,
		1 if corner.y > 0.5 else -1,
		1 if corner.z > 0.5 else -1)
	var axes: Array = []
	if n.x == 0: axes.append(Vector3i(d.x, 0, 0))
	if n.y == 0: axes.append(Vector3i(0, d.y, 0))
	if n.z == 0: axes.append(Vector3i(0, 0, d.z))
	var s1 := _solid(blocks, front + axes[0])
	var s2 := _solid(blocks, front + axes[1])
	if s1 and s2:
		return 3
	var c := _solid(blocks, front + axes[0] + axes[1])
	return int(s1) + int(s2) + int(c)

static func _solid(blocks: Dictionary, p: Vector3i) -> bool:
	var id: int = blocks.get(p, BlockTypes.AIR)
	return id != BlockTypes.AIR and id != BlockTypes.WATER and not BlockTypes.is_emissive(id)

## Collision: one box per column run is overkill for small rooms; instead
## merge each solid block's top-level column into a BoxShape stack. For the
## room sizes we use (≤ 40x40) per-column boxes are cheap and robust.
static func build_collision(blocks: Dictionary, body: StaticBody3D) -> void:
	# Column -> list of solid y values, merged into vertical runs.
	var columns := {}
	for pos in blocks:
		if not BlockTypes.collides(blocks[pos]):
			continue
		var key := Vector2i(pos.x, pos.z)
		if not columns.has(key):
			columns[key] = []
		columns[key].append(pos.y)
	for key in columns:
		var ys: Array = columns[key]
		ys.sort()
		var start: int = ys[0]
		var prev: int = ys[0]
		for i in range(1, ys.size() + 1):
			var y: int = ys[i] if i < ys.size() else 1 << 30
			if y != prev + 1:
				_add_box(body, Vector3(key.x, start, key.y), prev - start + 1)
				start = y
			prev = y

static func _add_box(body: StaticBody3D, origin: Vector3, height: int) -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(1, height, 1)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = origin + Vector3(0.5, height * 0.5, 0.5)
	body.add_child(cs)
