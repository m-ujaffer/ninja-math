extends Node2D

@onready var _best_score_label: Label = $BestScore
@onready var _play_button: Button = $PlayButton
@onready var _settings_button: Button = $SettingsButton
@onready var _music: AudioStreamPlayer = $Music

func _ready() -> void:
	if GameState.best_score > 0:
		_best_score_label.text = "Best Score: %d" % GameState.best_score
		_best_score_label.visible = true

	_play_button.pressed.connect(_on_play_pressed)
	_settings_button.pressed.connect(_on_settings_pressed)

	_music.stream = load("res://assets/audio/bgm-menu.wav")
	_music.volume_db = linear_to_db(0.4)
	_music.finished.connect(_music.play)
	_music.play()

func _on_play_pressed() -> void:
	_music.stop()
	Sfx.play("res://assets/audio/sfx-tap.wav")
	get_tree().change_scene_to_file("res://scenes/GameTypeSelect.tscn")

func _on_settings_pressed() -> void:
	Sfx.play("res://assets/audio/sfx-tap.wav")
	get_tree().change_scene_to_file("res://scenes/Settings.tscn")
