class_name VoxelModel
extends Node3D

## Builds blocky characters out of boxes, Blockbench-style: each limb is a
## pivot Node3D (rotate it to animate) holding one or more coloured boxes.
## Keeps characters fully in-code until real Blockbench models arrive; the
## pivot names (head, arm_l, arm_r, leg_l, leg_r, body) are the contract the
## actor scripts animate, so a .glb with the same bone names can replace it.

static var _materials := {}

var parts := {}  # pivot name -> Node3D

static func mat(color: Color, emissive: bool = false) -> StandardMaterial3D:
	var key := "%s|%s" % [color.to_html(), emissive]
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.9
		if emissive:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = 2.5
		_materials[key] = m
	return _materials[key]

## Adds a pivot at `pivot_pos` (relative to parent pivot or model root).
func pivot(name: String, pivot_pos: Vector3, parent_name: String = "") -> Node3D:
	var p := Node3D.new()
	p.name = name
	p.position = pivot_pos
	(parts[parent_name] if parent_name != "" else self).add_child(p)
	parts[name] = p
	return p

## Adds a box to a pivot. `offset` is the box centre relative to the pivot.
func box(pivot_name: String, size: Vector3, offset: Vector3, color: Color, emissive: bool = false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(color, emissive)
	mi.position = offset
	(parts[pivot_name] if pivot_name != "" else self).add_child(mi)
	return mi

## Briefly overlays every box with a flat colour (hurt / hit flash).
func flash(color: Color, duration: float = 0.12) -> void:
	var overlay := StandardMaterial3D.new()
	overlay.albedo_color = color
	overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var meshes: Array = find_children("*", "MeshInstance3D", true, false)
	for m in meshes:
		m.material_overlay = overlay
	get_tree().create_timer(duration, false).timeout.connect(func():
		for m in meshes:
			if is_instance_valid(m):
				m.material_overlay = null)
