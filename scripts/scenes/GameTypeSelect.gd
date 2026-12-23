extends Node2D

@onready var _story_button: Button = $StoryCard/SelectButton
@onready var _endless_button: Button = $EndlessCard/SelectButton
@onready var _back_button: Button = $BackButton

func _ready() -> void:
	_story_button.pressed.connect(_select_game_mode.bind("story"))
	_endless_button.pressed.connect(_select_game_mode.bind("endless"))
	_back_button.pressed.connect(_on_back_pressed)

func _select_game_mode(game_mode: String) -> void:
	Sfx.play("res://assets/audio/sfx-tap.wav")
	GameState.game_mode = game_mode
	get_tree().change_scene_to_file("res://scenes/ModeSelect.tscn")

func _on_back_pressed() -> void:
	Sfx.play("res://assets/audio/sfx-tap.wav")
	get_tree().change_scene_to_file("res://scenes/Menu.tscn")
