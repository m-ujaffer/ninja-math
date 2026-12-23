extends Node2D

@onready var _panel: SettingsPanel = $SettingsPanel

func _ready() -> void:
	_panel.back_pressed.connect(_on_back_pressed)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Menu.tscn")
