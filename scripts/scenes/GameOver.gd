extends Node2D

@onready var _score_label: Label = $ScoreLabel
@onready var _level_label: Label = $LevelLabel
@onready var _correct_label: Label = $CorrectLabel
@onready var _best_label: Label = $BestLabel
@onready var _play_again_button: Button = $PlayAgainButton

func _ready() -> void:
	var score := GameState.score
	var level := GameState.level
	var correct := GameState.correct_count

	var is_new_best := GameState.save_best_score_if_beaten(score)

	_score_label.text = "Score: %d" % score
	_level_label.text = "Level Reached: %d" % level
	_correct_label.text = "Correct answers: %d" % correct
	if is_new_best:
		_best_label.text = "New Best!"
		_best_label.add_theme_color_override("font_color", Color(1, 0.533, 1))
	else:
		_best_label.text = "Best Score: %d" % GameState.best_score

	_play_again_button.pressed.connect(_on_play_again_pressed)

	Sfx.play("res://assets/audio/sfx-game-over.wav")

func _on_play_again_pressed() -> void:
	Sfx.play("res://assets/audio/sfx-tap.wav")
	GameState.reset_for_new_game()
	get_tree().change_scene_to_file("res://scenes/LevelIntro.tscn")
