extends Node

# Godot auto-imports resources at edit-time, so there's no manual
# load.spritesheet/load.audio phase to replicate from PreloadScene.ts.
# Kept as a thin pass-through scene for scene-flow parity.

func _ready() -> void:
	get_tree().change_scene_to_file.call_deferred("res://scenes/Menu.tscn")
