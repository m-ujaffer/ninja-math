extends Node2D

@onready var _banner: Label = $Banner
@onready var _score_bonus_label: Label = $ScoreBonusLabel
@onready var _total_label: Label = $TotalLabel
@onready var _stars_root: Node2D = $Stars
@onready var _bonus_life_label: Label = $BonusLifeLabel
@onready var _next_button: Button = $NextButton

const STAR_SPACING := 56.0

var _next_level := 1
var _final_score := 0
var _next_lives := Constants.LIVES_MAX
var _correct := 0

func _ready() -> void:
	var level := GameState.level
	var score := GameState.score
	var lives_remaining := GameState.lives
	var correct := GameState.correct_count

	var bonus := Constants.LEVEL_COMPLETE_BONUS_BASE * level
	var full_health := lives_remaining >= LevelManager.get_max_lives(GameState.mode)
	_next_lives = lives_remaining + 1 if full_health else lives_remaining
	_final_score = score + bonus
	_next_level = level + 1
	_correct = correct

	_banner.text = "Level %d Complete!" % level
	_banner.position.y = -40
	var t := create_tween()
	t.tween_property(_banner, "position:y", Constants.GAME_HEIGHT * 0.18, 0.5) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

	_score_bonus_label.text = "Score: %d  +  Bonus: %d" % [score, bonus]
	_total_label.text = "Total: %d" % _final_score

	var life_ratio := float(lives_remaining) / float(LevelManager.get_max_lives(GameState.mode))
	var stars: int = 3 if life_ratio >= 1.0 else (2 if life_ratio >= 0.5 else 1)
	for i in range(3):
		var star := Sprite2D.new()
		star.texture = load("res://assets/sprites/star-filled.png" if i < stars else "res://assets/sprites/star-empty.png")
		star.position = Vector2((i - 1) * STAR_SPACING, 0)
		_stars_root.add_child(star)

	_bonus_life_label.visible = full_health

	_next_button.pressed.connect(_on_next_pressed)

	Sfx.play("res://assets/audio/sfx-level-complete.wav")

func _on_next_pressed() -> void:
	Sfx.play("res://assets/audio/sfx-tap.wav")
	GameState.level = _next_level
	GameState.score = _final_score
	GameState.lives = _next_lives
	GameState.correct_count = _correct
	get_tree().change_scene_to_file("res://scenes/LevelIntro.tscn")
