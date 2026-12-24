class_name Fx
extends RefCounted

## One-shot visual effects shared by player, enemies and powers.

static var _cube_mesh: BoxMesh

static func _particle_cube() -> BoxMesh:
	if _cube_mesh == null:
		_cube_mesh = BoxMesh.new()
		_cube_mesh.size = Vector3.ONE * 0.12
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cube_mesh.material = mat
	return _cube_mesh

## Burst of little voxel cubes — hits, deaths, pickups.
static func burst(parent: Node, pos: Vector3, color: Color, amount: int = 14, speed: float = 4.0, gravity: float = -9.0) -> void:
	var p := CPUParticles3D.new()
	p.mesh = _particle_cube()
	p.amount = amount
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color, 0.0))
	p.color_ramp = ramp
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)

## Floating damage / bonus number.
static func popup_text(parent: Node, pos: Vector3, text: String, color: Color = Color.WHITE, size: int = 48) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.outline_size = 12
	label.modulate = color
	label.outline_modulate = Color(0, 0, 0, 0.9)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.006
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	parent.add_child(label)
	label.global_position = pos + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
	var t := label.create_tween()
	t.set_parallel(true)
	t.tween_property(label, "global_position:y", pos.y + 1.2, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.4)
	t.chain().tween_callback(label.queue_free)

## Flat glowing arc that marks a sword swing.
static func slash_arc(parent: Node3D, radius: float, arc_deg: float, color: Color) -> void:
	var im := ImmediateMesh.new()
	var segments := 10
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segments:
		var a0 := deg_to_rad(-arc_deg * 0.5 + arc_deg * i / segments)
		var a1 := deg_to_rad(-arc_deg * 0.5 + arc_deg * (i + 1) / segments)
		var inner := radius * 0.45
		var p0 := Vector3(sin(a0) * inner, 0, -cos(a0) * inner)
		var p1 := Vector3(sin(a0) * radius, 0, -cos(a0) * radius)
		var p2 := Vector3(sin(a1) * radius, 0, -cos(a1) * radius)
		var p3 := Vector3(sin(a1) * inner, 0, -cos(a1) * inner)
		for v in [p0, p1, p2, p0, p2, p3]:
			im.surface_add_vertex(v)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.position = Vector3(0, 0.9, 0)
	var t := mi.create_tween()
	t.tween_property(mat, "albedo_color:a", 0.0, 0.18)
	t.tween_callback(mi.queue_free)

## Ground ring used to telegraph enemy attacks (red) or power AoEs.
static func ground_ring(radius: float, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.02
	mesh.radial_segments = 24
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 0.03
	return mi
