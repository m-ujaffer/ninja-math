class_name SettingsPanel
extends Node2D

signal back_pressed

@onready var _music_toggle: CheckButton = $MusicToggle
@onready var _music_slider: HSlider = $MusicSlider
@onready var _sfx_toggle: CheckButton = $SfxToggle
@onready var _sfx_slider: HSlider = $SfxSlider
@onready var _back_button: Button = $BackButton

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_music_toggle.button_pressed = GameState.music_enabled
	_music_slider.value = GameState.music_volume
	_sfx_toggle.button_pressed = GameState.sfx_enabled
	_sfx_slider.value = GameState.sfx_volume

	_music_toggle.toggled.connect(_on_music_toggled)
	_music_slider.value_changed.connect(_on_music_volume_changed)
	_sfx_toggle.toggled.connect(_on_sfx_toggled)
	_sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	_back_button.pressed.connect(_on_back_pressed)

func _on_music_toggled(enabled: bool) -> void:
	GameState.music_enabled = enabled
	GameState.save_settings()

func _on_music_volume_changed(value: float) -> void:
	GameState.music_volume = value
	GameState.save_settings()

func _on_sfx_toggled(enabled: bool) -> void:
	GameState.sfx_enabled = enabled
	GameState.save_settings()

func _on_sfx_volume_changed(value: float) -> void:
	GameState.sfx_volume = value
	GameState.save_settings()
	Sfx.play("res://assets/audio/sfx-tap.wav")

func _on_back_pressed() -> void:
	Sfx.play("res://assets/audio/sfx-tap.wav")
	back_pressed.emit()
