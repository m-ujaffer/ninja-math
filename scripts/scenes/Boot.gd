extends Node

func _ready() -> void:
	# Deferred: calling this synchronously from the first scene's _ready()
	# races the engine still adding this node to the tree.
	get_tree().change_scene_to_file.call_deferred("res://scenes/Preload.tscn")
