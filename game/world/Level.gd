class_name Level
extends Node3D

## M1 vertical slice: one Sumwood Grove room, waves of Nulllings, Kiko's
## katana + the Sum Volley math power, Sensei Ottoro's guidance, results.
## Later milestones swap the single room for LevelGenerator output and the
## hard-coded waves for MissionData resources.

const ROOM_PATH := "res://game/world/rooms/sumwood_clearing.txt"
const WAVES := {"beginner": [2, 3, 4], "novice": [3, 4, 5], "expert": [4, 5, 6]}
const COMBO_THRESHOLDS := [3, 6, 10]   # from v1 Constants
const MIN_SPAWN_DIST := 6.0

var room: RoomData
## Everything that should freeze on pause lives under `world`; the Level
## itself keeps processing so Esc can un-pause.
var world: Node3D
var player: Player
var camera: IsoCamera
var hud: HUD
var challenge: MathChallenge
var math := MathEngine.new()

var _realm: Dictionary
var _waves: Array = []
var _wave := -1
var _alive := 0
var _streak := 0
var _answers := 0
var _correct := 0
var _beads := 0
var _finished := false
var _lanterns: Array[OmniLight3D] = []
var _flicker_t := 0.0
var _pause_layer: CanvasLayer
var _result_layer: CanvasLayer
var _first_power_hint_shown := false

func _ready() -> void:
	TimeFx.reset()
	get_tree().paused = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	world = Node3D.new()
	world.name = "World"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	if GameState.game_mode != "story":
		GameState.start_mission(0, 0)
	_realm = Realms.get_realm(GameState.realm_index)
	room = RoomData.load_file(ROOM_PATH, 7)
	_build_world()
	_build_environment()
	_spawn_player()
	_build_ui()
	_waves = WAVES.get(GameState.mode, WAVES["novice"])
	_intro()

# ─── World ──────────────────────────────────────────────────────────────────

func _build_world() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "RoomMesh"
	mi.mesh = VoxelMesher.build_mesh(room.blocks)
	world.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "RoomCollision"
	body.collision_layer = 1
	world.add_child(body)
	VoxelMesher.build_collision(room.blocks, body)
	# Water and other "blocker" columns: invisible walls.
	for c in room.blockers:
		VoxelMesher._add_box(body, Vector3(c.x, 1, c.y), 3)
	for pos in room.lights:
		var l := OmniLight3D.new()
		l.light_color = Color("ffb35a")
		l.light_energy = 2.2
		l.omni_range = 7.0
		l.omni_attenuation = 1.2
		l.shadow_enabled = false
		world.add_child(l)
		l.position = pos
		_lanterns.append(l)

func _build_environment() -> void:
	var pal: Dictionary = _realm["palette"]
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = pal["sky"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("4a5a8a")
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	# The ortho camera sits ~30 units away, so depth fog must stay very light;
	# height fog does the work, sinking the void below the room into darkness.
	env.fog_light_color = pal["sky"]
	env.fog_density = 0.003
	env.fog_sky_affect = 0.0
	env.fog_height = 0.0
	env.fog_height_density = 0.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = pal["light"]
	sun.light_energy = 0.85
	sun.rotation_degrees = Vector3(-52, -25, 0)
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.85
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	world.add_child(sun)

	_add_fireflies()

func _add_fireflies() -> void:
	var p := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.07
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("fff09a")
	mat.emission_enabled = true
	mat.emission = Color("fff09a")
	mat.emission_energy_multiplier = 4.0
	mesh.material = mat
	p.mesh = mesh
	p.amount = 60
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	var size := room.world_size()
	p.emission_box_extents = Vector3(size.x * 0.5, 1.2, size.y * 0.5)
	p.position = Vector3(size.x * 0.5, 2.4, size.y * 0.5)
	p.gravity = Vector3.ZERO
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.4
	p.scale_amount_curve = _pulse_curve()
	world.add_child(p)

func _pulse_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 0))
	c.add_point(Vector2(0.2, 1))
	c.add_point(Vector2(0.5, 0.3))
	c.add_point(Vector2(0.8, 1))
	c.add_point(Vector2(1, 0))
	return c

func _spawn_player() -> void:
	player = Player.new()
	player.name = "Kiko"
	world.add_child(player)
	player.global_position = room.player_spawn + Vector3(0, 0.1, 0)
	player.set_meta("spawn", player.global_position)
	camera = IsoCamera.new()
	camera.target = player
	world.add_child(camera)
	camera.make_current()
	camera.snap()
	player.camera_yaw_deg = IsoCamera.YAW_DEG

# ─── UI ─────────────────────────────────────────────────────────────────────

func _build_ui() -> void:
	hud = HUD.new()
	add_child(hud)
	var power: Dictionary = Realms.POWERS[_realm["power"]] if _realm["power"] != "" else Realms.POWERS["sum_volley"]
	hud.set_power_name(power["name"])
	player.health_changed.connect(hud.set_health)
	player.focus_changed.connect(hud.set_focus)
	player.died.connect(_on_player_died)
	player.hit_enemy.connect(func(_e, _d): camera.shake(0.12))
	hud.power_pressed.connect(_try_cast_power)
	hud.set_beads(0)
	challenge = MathChallenge.new()
	add_child(challenge)
	challenge.answered.connect(_on_answered)
	add_child(TouchControls.new())

# ─── Flow ───────────────────────────────────────────────────────────────────

func _intro() -> void:
	player.controls_locked = true
	hud.flash_center(_realm["name"].to_upper(), 2.2)
	await get_tree().create_timer(1.2).timeout
	hud.say("Sensei Ottoro", "Kiko! Null's shadows have crept into the Sumwood. Strike them with your katana - every hit fills your Focus.", 6.0)
	await get_tree().create_timer(2.0).timeout
	player.controls_locked = false
	_next_wave()

func _next_wave() -> void:
	_wave += 1
	if _wave >= _waves.size():
		_on_room_cleared()
		return
	hud.set_objective("Purify the clearing  -  wave %d / %d" % [_wave + 1, _waves.size()])
	hud.flash_center("WAVE %d" % (_wave + 1), 1.0, Color.WHITE)
	var count: int = _waves[_wave]
	var spawns := room.enemy_spawns.filter(func(p): return p.distance_to(player.global_position) > MIN_SPAWN_DIST)
	if spawns.is_empty():
		spawns = room.enemy_spawns.duplicate()
	spawns.shuffle()
	_alive = count
	for i in count:
		var e := Nullling.new()
		e.max_hp = 3 + _wave + (1 if GameState.mode == "expert" else 0)
		e.target = player
		world.add_child(e)
		var base: Vector3 = spawns[i % spawns.size()]
		e.global_position = base + Vector3(randf_range(-0.8, 0.8), 0.05, randf_range(-0.8, 0.8))
		e.died.connect(_on_enemy_died)
		await get_tree().create_timer(0.35).timeout

func _on_enemy_died(e: Nullling) -> void:
	camera.shake(0.25)
	for i in randi_range(1, 3):
		var b := BeadPickup.new()
		b.player = player
		world.add_child(b)
		b.global_position = e.global_position + Vector3(0, 0.6, 0)
		b.collected.connect(func():
			_beads += 1
			hud.set_beads(_beads))
	_alive -= 1
	if _alive <= 0 and not _finished:
		await get_tree().create_timer(1.0).timeout
		_next_wave()

func _process(delta: float) -> void:
	var cut := BlockTypes.cutout_material()
	cut.set_shader_parameter("player_pos", player.global_position)
	cut.set_shader_parameter("view_dir", -camera.global_transform.basis.z)
	_flicker_t += delta
	for i in _lanterns.size():
		var l := _lanterns[i]
		l.light_energy = 2.2 + sin(_flicker_t * 9.0 + i * 1.7) * 0.15 + sin(_flicker_t * 23.0 + i) * 0.1
	if not _first_power_hint_shown and player.focus >= Player.MAX_FOCUS:
		_first_power_hint_shown = true
		hud.say("Sensei Ottoro", "Your Focus is full! Press Q (or tap the golden button) to cast Sum Volley. Solve the sum and throw that many shurikens!", 6.0)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("power_1"):
		_try_cast_power()
	elif event.is_action_pressed("pause") and not challenge.is_open and not _finished:
		_toggle_pause()
	elif _finished and _result_layer and (event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")):
		_restart()

# ─── Math power ─────────────────────────────────────────────────────────────

func _try_cast_power() -> void:
	if challenge.is_open or _finished or get_tree().paused or player.hp <= 0:
		return
	if not player.spend_focus(Player.MAX_FOCUS):
		return
	player.controls_locked = true
	hud.hide_banner()
	var problem := math.generate(GameState.problem_settings(), GameState.mastery)
	var power: Dictionary = Realms.POWERS[_realm["power"]] if _realm["power"] != "" else Realms.POWERS["sum_volley"]
	challenge.open(problem, power["name"].to_upper(), UiStyle.GOLD)

func _on_answered(correct: bool, elapsed: float, problem: Dictionary) -> void:
	player.controls_locked = false
	_answers += 1
	GameState.record_answer(problem, correct)
	if correct:
		_correct += 1
		_streak += 1
		var mult := _streak_mult(_streak)
		var fast := elapsed <= Difficulty.get_speed_bonus_window(GameState.mode)
		if fast:
			mult *= 1.25
			Fx.popup_text(world, player.global_position + Vector3(0, 2.8, 0), "FAST!", Color("7ae0ff"), 40)
		SumVolley.cast(player, int(problem["result"]), mult)
		camera.shake(0.35)
		hud.set_streak(_streak, _streak_mult(_streak))
	else:
		_streak = 0
		hud.set_streak(0, 1.0)
		player.add_focus(Player.MAX_FOCUS * 0.5)
		Fx.burst(world, player.global_position + Vector3(0, 1.2, 0), Color("8a8a9a"), 10, 2.0, -2.0)
		hud.say("Sensei Ottoro", "So close! %s. Your Focus is half refilled - try again!" % problem["text"].replace("?", str(problem["answer"])), 4.0)

func _streak_mult(streak: int) -> float:
	if streak >= COMBO_THRESHOLDS[2]:
		return 3.0
	if streak >= COMBO_THRESHOLDS[1]:
		return 2.0
	if streak >= COMBO_THRESHOLDS[0]:
		return 1.5
	return 1.0

# ─── End states ─────────────────────────────────────────────────────────────

func _on_room_cleared() -> void:
	_finished = true
	hud.set_objective("")
	player.celebrate()
	Sfx.play("res://assets/audio/sfx-level-complete.wav")
	hud.flash_center("CLEARING PURIFIED!", 2.0)
	var accuracy := float(_correct) / _answers if _answers > 0 else 1.0
	var stars := 1 + int(accuracy >= 0.75) + int(player.hp >= player.max_hp * 0.5)
	GameState.run_beads = _beads
	GameState.complete_mission(stars)
	await get_tree().create_timer(2.2).timeout
	_show_result("Clearing Purified!", [
		"Stars: %s" % "*".repeat(stars) + "-".repeat(3 - stars),
		"Math powers: %d / %d correct" % [_correct, _answers],
		"Beads collected: %d" % _beads,
	], "Play again")

func _on_player_died() -> void:
	if _finished:
		return
	_finished = true
	camera.shake(0.5)
	await get_tree().create_timer(1.4).timeout
	_show_result("Kiko needs a rest!", [
		"Ottoro: Even the greatest ninja falls sometimes.",
		"Math powers: %d / %d correct" % [_correct, _answers],
	], "Try again")

func _show_result(title: String, lines: Array, button_text: String) -> void:
	_result_layer = CanvasLayer.new()
	_result_layer.layer = 20
	_result_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_result_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result_layer.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.box(Color(0.1, 0.08, 0.14, 0.95), UiStyle.GOLD, 6, 32))
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	panel.add_child(vb)
	vb.add_child(UiStyle.label(title, 36, UiStyle.GOLD, 10))
	for l in lines:
		vb.add_child(UiStyle.label(l, 16, Color.WHITE, 6))
	var b := Button.new()
	b.text = button_text
	b.custom_minimum_size = Vector2(320, 70)
	UiStyle.style_button(b, UiStyle.STONE_LIGHT, Color("15121b"), 22)
	b.pressed.connect(_restart)
	vb.add_child(b)
	b.grab_focus()

func _toggle_pause() -> void:
	if _pause_layer:
		_pause_layer.queue_free()
		_pause_layer = null
		get_tree().paused = false
		return
	get_tree().paused = true
	_pause_layer = CanvasLayer.new()
	_pause_layer.layer = 15
	_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_layer.add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	center.add_child(vb)
	vb.add_child(UiStyle.label("PAUSED", 40, UiStyle.GOLD, 10))
	for pair in [["Resume", _toggle_pause], ["Restart room", _restart]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(300, 64)
		UiStyle.style_button(b, UiStyle.STONE_LIGHT, Color("15121b"), 20)
		b.pressed.connect(pair[1])
		vb.add_child(b)

func _restart() -> void:
	TimeFx.reset()
	get_tree().paused = false
	get_tree().reload_current_scene()
