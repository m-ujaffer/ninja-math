extends Node2D

@onready var _beginner_button: Button = $BeginnerCard/SelectButton
@onready var _novice_button: Button = $NoviceCard/SelectButton
@onready var _expert_button: Button = $ExpertCard/SelectButton
@onready var _back_button: Button = $BackButton

func _ready() -> void:
	_beginner_button.pressed.connect(_select_mode.bind("beginner"))
	_novice_button.pressed.connect(_select_mode.bind("novice"))
	_expert_button.pressed.connect(_select_mode.bind("expert"))
	_back_button.pressed.connect(_on_back_pressed)

func _select_mode(mode: String) -> void:
	Sfx.play("res://assets/audio/sfx-tap.wav")
	GameState.mode = mode
	GameState.reset_for_new_game()
	GameState.save_mode()
	get_tree().change_scene_to_file("res://scenes/LevelIntro.tscn")

func _on_back_pressed() -> void:
	Sfx.play("res://assets/audio/sfx-tap.wav")
	get_tree().change_scene_to_file("res://scenes/GameTypeSelect.tscn")
