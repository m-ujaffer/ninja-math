class_name PauseMenu
extends CanvasLayer

signal exit_to_menu

@onready var _pause_panel: Node2D = $PausePanel
@onready var _settings_panel: SettingsPanel = $SettingsPanel
@onready var _settings_card: ColorRect = $SettingsCard
@onready var _resume_button: Button = $PausePanel/ResumeButton
@onready var _settings_button: Button = $PausePanel/SettingsButton
@onready var _exit_button: Button = $PausePanel/ExitButton

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_settings_panel.visible = false
	_settings_card.visible = false

	_resume_button.pressed.connect(_on_resume_pressed)
	_settings_button.pressed.connect(_on_settings_pressed)
	_exit_button.pressed.connect(_on_exit_pressed)
	_settings_panel.back_pressed.connect(_on_settings_back_pressed)

func open() -> void:
	visible = true
	_pause_panel.visible = true
	_settings_panel.visible = false
	_settings_card.visible = false
	get_tree().paused = true

func _on_resume_pressed() -> void:
	Sfx.play("res://assets/audio/sfx-tap.wav")
	_close()

func _on_settings_pressed() -> void:
	Sfx.play("res://assets/audio/sfx-tap.wav")
	_pause_panel.visible = false
	_settings_panel.visible = true
	_settings_card.visible = true

func _on_settings_back_pressed() -> void:
	_pause_panel.visible = true
	_settings_panel.visible = false
	_settings_card.visible = false

func _on_exit_pressed() -> void:
	Sfx.play("res://assets/audio/sfx-tap.wav")
	_close()
	exit_to_menu.emit()

func _close() -> void:
	visible = false
	get_tree().paused = false
