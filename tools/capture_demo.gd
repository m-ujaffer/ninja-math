extends SceneTree

## Dev tool: plays a scripted slice of the Sumwood level and saves full-
## viewport screenshots, for visual checks without a human at the keyboard.
##   godot --path . -s tools/capture_demo.gd -- <out_dir>
## (Needs a real display/GPU; not for --headless.)

var out_dir := "user://captures"
var lvl
var t := 0.0
var step := 0
var shots := 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	change_scene_to_file("res://game/world/Level.tscn")

func _shot(name: String) -> void:
	var img := root.get_texture().get_image()
	var path := "%s/%02d_%s.png" % [out_dir, shots, name]
	img.save_png(path)
	shots += 1
	print("capture: ", path)

func _nearest_enemy() -> Node3D:
	var best: Node3D = null
	for e in get_nodes_in_group("enemies"):
		if best == null or e.global_position.distance_to(lvl.player.global_position) < best.global_position.distance_to(lvl.player.global_position):
			best = e
	return best

func _process(delta: float) -> bool:
	t += delta
	if lvl == null:
		lvl = current_scene
		return false
	match step:
		0:
			if t > 1.0:
				_shot("intro")
				step += 1
		1:
			# Wait for wave 1 to arrive, then walk Kiko toward the nearest enemy.
			if t > 5.0 and get_nodes_in_group("enemies").size() > 0:
				var e := _nearest_enemy()
				var to: Vector3 = e.global_position - lvl.player.global_position
				lvl.player.global_position += to.normalized() * max(0.0, to.length() - 1.6)
				_shot("wave_arrives")
				step += 1
				t = 0.0
		2:
			# Swing the katana a few times.
			if fmod(t, 0.35) < delta:
				Input.action_press("attack")
			else:
				Input.action_release("attack")
			if t > 0.5 and step == 2 and not has_meta("swing_shot"):
				set_meta("swing_shot", true)
				_shot("katana_combo")
			if t > 2.0:
				Input.action_release("attack")
				lvl.player.add_focus(100)
				step += 1
				t = 0.0
		3:
			if t > 0.4:
				lvl._try_cast_power()
				step += 1
				t = 0.0
		4:
			if t > 0.5:
				_shot("math_challenge")
				var p: Dictionary = lvl.challenge._problem
				lvl.challenge._choose(p["choices"].find(p["answer"]))
				step += 1
				t = 0.0
		5:
			if t > 0.3 and not has_meta("correct_shot"):
				set_meta("correct_shot", true)
				_shot("answer_correct")
			if t > 1.25:
				_shot("sum_volley")
				step += 1
				t = 0.0
		6:
			if t > 0.6:
				_shot("after_volley")
				# Stand Kiko under a tree canopy to check the x-ray cutout.
				for pos in lvl.room.blocks:
					if lvl.room.blocks[pos] == BlockTypes.LOG and pos.y == 1 and pos.x > 4 and pos.x < 28 and pos.z > 4 and pos.z < 18:
						lvl.player.global_position = Vector3(pos.x + 1.5, 1.05, pos.z + 1.5)
						break
				step += 1
				t = 0.0
		7:
			if t > 0.8:
				_shot("xray_under_tree")
				return true
	return false
