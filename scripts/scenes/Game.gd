extends Node2D

enum Phase { PLAYING, FEEDBACK, GAMEOVER }

const ENEMY_SCENE := preload("res://scenes/objects/Enemy.tscn")
const BOSS_SCENE := preload("res://scenes/objects/Boss.tscn")
const BOSS_PROJECTILE_SCENE := preload("res://scenes/objects/BossProjectile.tscn")
const HEART_PICKUP_SCENE := preload("res://scenes/objects/HeartPickup.tscn")
const FX_SPARK_FRAMES := 6
const FX_SPARK_FPS := 20.0

@onready var _bg: ParallaxBg = $ParallaxBg
@onready var _ninja: Ninja = $Ninja
@onready var _equation_display: EquationDisplay = $EquationDisplay
@onready var _enemies_root: Node2D = $Enemies
@onready var _music: AudioStreamPlayer = $Music

@onready var _score_label: Label = $HUD/ScoreLabel
@onready var _hearts_root: Node2D = $HUD/Hearts
@onready var _streak_label: Label = $HUD/StreakLabel
@onready var _pause_button: Button = $HUD/PauseButton
@onready var _pause_menu: PauseMenu = $PauseMenu

var _math := MathEngine.new()
var _level_manager := LevelManager.new()
var _story_manager := StoryManager.new()
var _level_settings: Dictionary

var _current_level := 1
var _score := 0
var _lives := Constants.LIVES_MAX
var _correct_count := 0
var _questions_correct_this_level := 0
var _streak_count := 0
var _question_start_ms := 0
var _phase := Phase.PLAYING
var _current_equation: Dictionary

var _enemies: Array[Enemy] = []
var _hearts_label: Label

var _boss: Boss
var _boss_active: bool = false
var _boss_projectile_speed: float = Constants.BOSS_BASE_PROJECTILE_SPEED
var _boss_hits_since_heart: int = 0
var _boss_projectiles: Array[BossProjectile] = []
var _active_heart: HeartPickup

func _ready() -> void:
	_current_level = GameState.level
	_score = GameState.score
	_lives = GameState.lives if GameState.lives > 0 else LevelManager.get_max_lives(GameState.mode)
	_correct_count = GameState.correct_count
	_questions_correct_this_level = 0
	_streak_count = 0
	_phase = Phase.PLAYING

	_level_settings = _get_level_settings(_current_level, GameState.mode)

	if _level_settings.has("journey_group"):
		_bg.set_journey_group(_level_settings["journey_group"])

	_build_hud()

	_music.stream = load(_get_gameplay_music_path())
	_music.volume_db = linear_to_db(0.35)
	_music.finished.connect(_music.play)
	_music.play()

	_pause_button.pressed.connect(_on_pause_pressed)
	_pause_menu.exit_to_menu.connect(_on_exit_to_menu)

	if _level_settings.get("is_boss", false):
		_start_boss_fight()
	else:
		_create_enemies()
		_next_equation()

func _on_pause_pressed() -> void:
	Sfx.play("res://assets/audio/sfx-tap.wav")
	_pause_menu.open()

func _get_level_settings(level: int, mode: String) -> Dictionary:
	if GameState.game_mode == "story":
		return _story_manager.get_settings(level, mode)
	return _level_manager.get_settings(level, mode)

## Story Mode gets a distinct track per operator group, plus a distinct track
## per boss fight; Endless mode is unchanged. Audio has no placeholder
## fallback like sprites do (load() on a missing path returns null), so any
## missing track quietly falls back to the original bgm-gameplay.wav.
func _get_gameplay_music_path() -> String:
	if GameState.game_mode != "story":
		return "res://assets/audio/bgm-gameplay.wav"

	var group: int = _level_settings.get("journey_group", 0)
	var slug: String = (
		StoryManager.GROUP_SLUGS[group] if group < StoryManager.GROUP_SLUGS.size() else "final"
	)
	var preferred: String
	if _level_settings.get("is_boss", false):
		preferred = "res://assets/audio/bgm-boss-%s.wav" % slug
	else:
		preferred = "res://assets/audio/bgm-story-group%d.wav" % group

	return preferred if ResourceLoader.exists(preferred) else "res://assets/audio/bgm-gameplay.wav"

func _on_exit_to_menu() -> void:
	_music.stop()
	GameState.score = _score
	GameState.lives = _lives
	GameState.correct_count = _correct_count
	GameState.level = _current_level
	get_tree().change_scene_to_file("res://scenes/Menu.tscn")

func _process(delta: float) -> void:
	if _phase == Phase.GAMEOVER or _boss_active:
		return
	_bg.scroll(_level_settings["scroll_speed"], delta)

# ─── Enemy setup ────────────────────────────────────────────────────────────

func _create_enemies() -> void:
	var kind_setting: String = _level_settings["enemy_type"]
	var lanes := [
		{"y": Constants.GAME_HEIGHT * 0.22, "bob": 1100.0, "missed": true},
		{"y": Constants.GAME_HEIGHT * 0.42, "bob": 1300.0, "missed": false},
		{"y": Constants.GAME_HEIGHT * 0.62, "bob": 1500.0, "missed": false},
	]
	for lane in lanes:
		var kind := kind_setting
		if kind_setting == "mix":
			kind = LevelManager.CHAOS_ENEMY_POOL.pick_random()
		var enemy := ENEMY_SCENE.instantiate() as Enemy
		_enemies_root.add_child(enemy)
		enemy.setup(kind, lane["y"], lane["bob"], lane["missed"], _level_settings["enemy_speed"])
		enemy.selected.connect(_on_enemy_selected)
		if lane["missed"]:
			enemy.missed.connect(_on_round_missed)
		_enemies.append(enemy)

# ─── Equation flow ──────────────────────────────────────────────────────────

func _next_equation() -> void:
	var min_num: int = _level_settings.get("min_num", 1)
	var max_num: int = _level_settings["max_num"]
	var mult_min_num: int = _level_settings.get("mult_min_num", 1)
	var mult_max_num: int = _level_settings.get("mult_max_num", max_num)
	var ops: Array = _level_settings["ops"]
	_current_equation = _math.generate(min_num, max_num, mult_min_num, mult_max_num, ops)
	_equation_display.show_equation(_current_equation["text"])
	_question_start_ms = Time.get_ticks_msec()

	var choices: Array = _current_equation["choices"]
	for i in range(_enemies.size()):
		_enemies[i].show_value(choices[i])
	for e in _enemies:
		e.enable_input()
	_phase = Phase.PLAYING

	_maybe_start_enemy_attacks()

## Expert mode, level 5+: randomly flags up to EXPERT_ATTACK_MAX_ATTACKERS
## enemies this round to fire a projectile at the ninja. Answering that
## enemy correctly before it lands deflects it (see Enemy.cancel_attack()).
## Attacks are held until every enemy has flown on-screen (they spawn past
## the right edge) plus a short read buffer, so the player always gets a
## fair look at all the choices before any projectile is telegraphed.
func _maybe_start_enemy_attacks() -> void:
	if GameState.mode != "expert" or _current_level < Constants.EXPERT_ATTACK_MIN_LEVEL:
		return
	var chaos_index := _current_level - Constants.EXPERT_ATTACK_MIN_LEVEL
	var chance: float = min(
		Constants.EXPERT_ATTACK_MAX_CHANCE,
		Constants.EXPERT_ATTACK_BASE_CHANCE + chaos_index * Constants.EXPERT_ATTACK_CHANCE_STEP
	)
	var target := Vector2(Constants.NINJA_X, Constants.GROUND_Y - 40.0)

	var all_visible_delay := 0.0
	for e in _enemies:
		all_visible_delay = max(all_visible_delay, (e.position.x - Constants.GAME_WIDTH) / e.speed)
	all_visible_delay = max(0.0, all_visible_delay) + Constants.EXPERT_ATTACK_READ_BUFFER_SEC

	var shuffled := _enemies.duplicate()
	shuffled.shuffle()
	var attackers := 0
	for e in shuffled:
		if attackers >= Constants.EXPERT_ATTACK_MAX_ATTACKERS:
			break
		if randf() < chance:
			attackers += 1
			get_tree().create_timer(all_visible_delay).timeout.connect(func():
				if not e.enabled or _phase != Phase.PLAYING:
					return
				if not e.attack_landed.is_connected(_on_enemy_attack_landed):
					e.attack_landed.connect(_on_enemy_attack_landed)
				e.start_attack(Constants.EXPERT_ATTACK_TELEGRAPH_SEC, Constants.EXPERT_ATTACK_TRAVEL_SEC, target)
			, CONNECT_ONE_SHOT)

func _on_enemy_attack_landed(_enemy: Enemy) -> void:
	if _phase == Phase.GAMEOVER:
		return
	Sfx.play("res://assets/audio/sfx-hurt.wav")
	_ninja.hurt()
	_lives -= 1
	_streak_count = 0
	_update_hearts()
	_update_streak_label()
	if _lives <= 0:
		_end_game()

func _on_enemy_selected(enemy: Enemy) -> void:
	if _phase != Phase.PLAYING:
		return
	_phase = Phase.FEEDBACK
	for e in _enemies:
		e.disable_input()

	Sfx.play("res://assets/audio/sfx-tap.wav", 0.6)

	if enemy.value == _current_equation["answer"]:
		_handle_correct(enemy)
	else:
		_handle_wrong(enemy)

func _handle_correct(enemy: Enemy) -> void:
	enemy.freeze()
	_correct_count += 1
	_questions_correct_this_level += 1
	_streak_count += 1

	var multiplier := _get_streak_multiplier(_streak_count)
	var elapsed_ms := Time.get_ticks_msec() - _question_start_ms
	var is_fast := elapsed_ms <= Constants.SPEED_BONUS_WINDOW_SEC * 1000.0

	_score += int(round(Constants.SCORE_PER_CORRECT * multiplier)) + (Constants.SPEED_BONUS_POINTS if is_fast else 0)
	_update_score_label()
	_update_streak_label()

	Sfx.play("res://assets/audio/sfx-correct.wav")

	_ninja.attack()
	var target := enemy.get_target_position()

	var shuriken := Sprite2D.new()
	shuriken.texture = load("res://assets/sprites/fx-shuriken.png")
	shuriken.scale = Vector2(0.6, 0.6)
	shuriken.z_index = 25
	shuriken.position = Vector2(Constants.NINJA_X, Constants.GROUND_Y - 16)
	add_child(shuriken)

	var spin_tween := create_tween()
	spin_tween.tween_property(shuriken, "rotation_degrees", 720.0, 0.5)

	var move_tween := create_tween()
	move_tween.tween_property(shuriken, "position", target, 0.5) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	move_tween.finished.connect(func():
		shuriken.queue_free()
		Sfx.play("res://assets/audio/sfx-attack.wav")

		var spark := AnimatedSprite2D.new()
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		SpriteSheetLoader.add_animation_from_sheet(
			frames, "spark", "res://assets/sprites/fx-impact-spark.png",
			FX_SPARK_FRAMES, FX_SPARK_FPS, false
		)
		spark.sprite_frames = frames
		spark.position = target
		spark.z_index = 26
		add_child(spark)
		spark.play("spark")
		spark.animation_finished.connect(spark.queue_free)

		enemy.flash_correct()
	)

	if is_fast:
		_show_fast_popup(target)

	get_tree().create_timer(Constants.ANSWER_DELAY_SEC).timeout.connect(func():
		if _questions_correct_this_level >= _level_settings["questions_to_pass"]:
			_next_level()
			return
		for e in _enemies:
			e.hide_enemy()
		_equation_display.hide_equation(_next_equation)
	)

func _handle_wrong(enemy: Enemy) -> void:
	enemy.freeze()
	_lives -= 1
	_streak_count = 0
	_update_hearts()
	_update_streak_label()

	Sfx.play("res://assets/audio/sfx-wrong.wav")
	Sfx.play("res://assets/audio/sfx-hurt.wav", 1.0, 0.1)

	enemy.shake_wrong()
	_ninja.hurt()

	get_tree().create_timer(Constants.ANSWER_DELAY_SEC).timeout.connect(func():
		if _lives <= 0:
			_end_game()
			return
		for e in _enemies:
			e.hide_enemy()
		_equation_display.hide_equation(_next_equation)
	)

func _on_round_missed(_enemy: Enemy) -> void:
	if _phase != Phase.PLAYING:
		return
	_phase = Phase.FEEDBACK
	for e in _enemies:
		e.disable_input()

	Sfx.play("res://assets/audio/sfx-wrong.wav")
	Sfx.play("res://assets/audio/sfx-hurt.wav", 1.0, 0.1)
	_ninja.hurt()
	_lives -= 1
	_streak_count = 0
	_update_hearts()
	_update_streak_label()

	get_tree().create_timer(Constants.ANSWER_DELAY_SEC).timeout.connect(func():
		if _lives <= 0:
			_end_game()
			return
		for e in _enemies:
			e.hide_enemy()
		_equation_display.hide_equation(_next_equation)
	)

# ─── Boss fight (Story Mode) ────────────────────────────────────────────────

func _start_boss_fight() -> void:
	_boss_active = true
	_ninja.idle()

	_boss = BOSS_SCENE.instantiate()
	_boss.position = Vector2(Constants.GAME_WIDTH * 0.85, Constants.GAME_HEIGHT * 0.4)
	add_child(_boss)
	_boss.setup(_level_settings["boss_kind"], _level_settings["boss_hits_required"])

	_boss_projectile_speed = Constants.BOSS_BASE_PROJECTILE_SPEED
	_boss_hits_since_heart = 0

	_next_boss_wave()

func _next_boss_wave() -> void:
	var min_num: int = _level_settings.get("min_num", 1)
	var max_num: int = _level_settings["max_num"]
	var mult_min_num: int = _level_settings.get("mult_min_num", 1)
	var mult_max_num: int = _level_settings.get("mult_max_num", max_num)
	var ops: Array = _level_settings["ops"]
	_current_equation = _math.generate(min_num, max_num, mult_min_num, mult_max_num, ops)
	_equation_display.show_equation(_current_equation["text"])
	_question_start_ms = Time.get_ticks_msec()

	_boss.play_attack_flourish()

	var choices: Array = _current_equation["choices"]
	var target := Vector2(Constants.NINJA_X + 30.0, Constants.GROUND_Y - 40.0)
	var offsets := [-70.0, 0.0, 70.0]
	_boss_projectiles = []
	for i in range(choices.size()):
		var proj := BOSS_PROJECTILE_SCENE.instantiate() as BossProjectile
		add_child(proj)
		var from_pos: Vector2 = _boss.position + Vector2(0, offsets[i])
		proj.setup(choices[i], from_pos, target, _boss_projectile_speed, i == 0)
		proj.selected.connect(_on_boss_projectile_selected)
		if i == 0:
			proj.reached_target.connect(_on_boss_projectile_missed)
		_boss_projectiles.append(proj)

	_phase = Phase.PLAYING

func _clear_boss_wave(exclude: BossProjectile = null) -> void:
	for p in _boss_projectiles:
		if p != exclude and is_instance_valid(p):
			p.fade_out()
	_boss_projectiles = []

func _on_boss_projectile_selected(projectile: BossProjectile) -> void:
	if _phase != Phase.PLAYING:
		return
	_phase = Phase.FEEDBACK
	Sfx.play("res://assets/audio/sfx-tap.wav", 0.6)

	if projectile.value == _current_equation["answer"]:
		_handle_boss_correct(projectile)
	else:
		_handle_boss_wrong(projectile)

func _handle_boss_correct(projectile: BossProjectile) -> void:
	projectile.flash_correct()
	_clear_boss_wave(projectile)

	_correct_count += 1
	_streak_count += 1
	var multiplier := _get_streak_multiplier(_streak_count)
	var elapsed_ms := Time.get_ticks_msec() - _question_start_ms
	var is_fast := elapsed_ms <= Constants.SPEED_BONUS_WINDOW_SEC * 1000.0
	_score += int(round(Constants.SCORE_PER_CORRECT * multiplier)) + (Constants.SPEED_BONUS_POINTS if is_fast else 0)
	_update_score_label()
	_update_streak_label()

	Sfx.play("res://assets/audio/sfx-correct.wav")
	_ninja.attack()

	_boss_projectile_speed += Constants.BOSS_PROJECTILE_SPEED_STEP
	_boss_hits_since_heart += 1

	var defeated := _boss.register_hit()

	if defeated:
		get_tree().create_timer(Constants.ANSWER_DELAY_SEC).timeout.connect(_on_boss_fight_won)
		return

	if _boss_hits_since_heart >= Constants.BOSS_HEART_DROP_INTERVAL:
		_boss_hits_since_heart = 0
		_spawn_heart_pickup()

	get_tree().create_timer(Constants.ANSWER_DELAY_SEC).timeout.connect(func():
		_equation_display.hide_equation(_next_boss_wave)
	)

func _handle_boss_wrong(projectile: BossProjectile) -> void:
	projectile.shake_wrong()
	_clear_boss_wave(projectile)

	_lives -= 1
	_streak_count = 0
	_update_hearts()
	_update_streak_label()

	Sfx.play("res://assets/audio/sfx-wrong.wav")
	Sfx.play("res://assets/audio/sfx-hurt.wav", 1.0, 0.1)
	_ninja.hurt()

	get_tree().create_timer(Constants.ANSWER_DELAY_SEC).timeout.connect(func():
		if _lives <= 0:
			_end_game()
			return
		_equation_display.hide_equation(_next_boss_wave)
	)

func _on_boss_projectile_missed(_projectile: BossProjectile) -> void:
	if _phase != Phase.PLAYING:
		return
	_phase = Phase.FEEDBACK
	_clear_boss_wave()

	_lives -= 1
	_streak_count = 0
	_update_hearts()
	_update_streak_label()

	Sfx.play("res://assets/audio/sfx-wrong.wav")
	Sfx.play("res://assets/audio/sfx-hurt.wav", 1.0, 0.1)
	_ninja.hurt()

	get_tree().create_timer(Constants.ANSWER_DELAY_SEC).timeout.connect(func():
		if _lives <= 0:
			_end_game()
			return
		_equation_display.hide_equation(_next_boss_wave)
	)

func _spawn_heart_pickup() -> void:
	# Only one heart on screen at a time — refresh rather than accumulate,
	# so a long boss fight doesn't clutter the screen with uncollected hearts.
	if _active_heart and is_instance_valid(_active_heart):
		_active_heart.expire()
	var heart := HEART_PICKUP_SCENE.instantiate() as HeartPickup
	add_child(heart)
	heart.position = Vector2(
		randf_range(Constants.GAME_WIDTH * 0.3, Constants.GAME_WIDTH * 0.7), Constants.GAME_HEIGHT * 0.3
	)
	heart.collected.connect(_on_heart_collected)
	_active_heart = heart

func _on_heart_collected(_heart: HeartPickup) -> void:
	Sfx.play("res://assets/audio/sfx-correct.wav", 0.7)
	_active_heart = null
	var max_lives := LevelManager.get_max_lives(GameState.mode)
	if _lives < max_lives:
		_lives += 1
		_update_hearts()

func _on_boss_fight_won() -> void:
	_boss_active = false
	_ninja.run()
	_next_level()

func _next_level() -> void:
	_phase = Phase.FEEDBACK
	for e in _enemies:
		e.hide_enemy()
	_music.stop()
	get_tree().create_timer(0.3).timeout.connect(func():
		GameState.level = _current_level
		GameState.score = _score
		GameState.lives = _lives
		GameState.correct_count = _correct_count
		get_tree().change_scene_to_file("res://scenes/LevelComplete.tscn")
	)

func _end_game() -> void:
	_phase = Phase.GAMEOVER
	_music.stop()
	get_tree().create_timer(0.3).timeout.connect(func():
		GameState.score = _score
		GameState.correct_count = _correct_count
		GameState.level = _current_level
		get_tree().change_scene_to_file("res://scenes/GameOver.tscn")
	)

# ─── Combo / speed bonus ────────────────────────────────────────────────────

func _get_streak_multiplier(streak: int) -> float:
	if streak >= Constants.COMBO_THRESHOLDS[2]:
		return 3.0
	if streak >= Constants.COMBO_THRESHOLDS[1]:
		return 2.0
	if streak >= Constants.COMBO_THRESHOLDS[0]:
		return 1.5
	return 1.0

func _show_fast_popup(pos: Vector2) -> void:
	var popup := Label.new()
	popup.text = "+5 FAST!"
	popup.add_theme_font_size_override("font_size", 18)
	popup.add_theme_color_override("font_color", Color(1, 0.933, 0.267))
	popup.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	popup.add_theme_constant_override("outline_size", 3)
	popup.z_index = 35
	popup.position = pos + Vector2(-40, -30)
	add_child(popup)

	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(popup, "position:y", pos.y - 70.0, 0.8)
	t.tween_property(popup, "modulate:a", 0.0, 0.8)
	t.chain().tween_callback(popup.queue_free)

# ─── HUD ─────────────────────────────────────────────────────────────────────

func _build_hud() -> void:
	_update_score_label()

	var heart := Sprite2D.new()
	heart.texture = load("res://assets/sprites/heart.png")
	heart.scale = Vector2(0.5, 0.5)
	heart.position = Vector2(818, 24)
	heart.z_index = 31
	_hearts_root.add_child(heart)

	_hearts_label = Label.new()
	_hearts_label.offset_left = 838
	_hearts_label.offset_top = 6
	_hearts_label.offset_right = 936
	_hearts_label.offset_bottom = 42
	_hearts_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hearts_label.add_theme_font_size_override("font_size", 18)
	_hearts_label.add_theme_color_override("font_color", Color(1, 0.8, 0, 1))
	_hearts_label.z_index = 31
	_hearts_root.add_child(_hearts_label)

	_update_hearts()

	_streak_label.text = ""

func _update_score_label() -> void:
	_score_label.text = "Score: %d" % _score

func _update_hearts() -> void:
	_hearts_label.text = "×%d" % max(_lives, 0)

func _update_streak_label() -> void:
	if _streak_count < Constants.COMBO_THRESHOLDS[0]:
		_streak_label.text = ""
		return
	var multiplier := _get_streak_multiplier(_streak_count)
	var is_max := _streak_count >= Constants.COMBO_THRESHOLDS[2]
	var color: Color
	if is_max:
		color = Color(1, 0.267, 0.133)
	elif _streak_count >= Constants.COMBO_THRESHOLDS[1]:
		color = Color(1, 0.533, 0.133)
	else:
		color = Color(1, 0.933, 0.267)
	_streak_label.add_theme_color_override("font_color", color)
	var mult_str := _fmt_mult(multiplier)
	if is_max:
		_streak_label.text = "COMBO! ×%s" % mult_str
	else:
		_streak_label.text = "Streak %d ×%s" % [_streak_count, mult_str]

func _fmt_mult(m: float) -> String:
	if m == int(m):
		return str(int(m))
	return String.num(m, 1)
