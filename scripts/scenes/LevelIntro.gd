extends Node2D

const OP_SYMBOLS := {"add": "+", "subtract": "−", "multiply": "×", "divide": "÷"}

@onready var _title: Label = $Title
@onready var _name_label: Label = $LevelName
@onready var _ops_label: Label = $Ops

func _ready() -> void:
	var settings: Dictionary
	if GameState.game_mode == "story":
		settings = StoryManager.new().get_settings(GameState.level, GameState.mode)
	else:
		settings = LevelManager.new().get_settings(GameState.level, GameState.mode)

	_title.text = "Level %d" % GameState.level
	_name_label.text = settings["level_name"]

	var seen := {}
	var symbols: Array = []
	for op in settings["ops"]:
		if not seen.has(op):
			seen[op] = true
			symbols.append(OP_SYMBOLS[op])
	_ops_label.text = "   ".join(symbols)

	_title.modulate.a = 0.0
	_name_label.modulate.a = 0.0
	_ops_label.modulate.a = 0.0

	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(_title, "modulate:a", 1.0, 0.3)
	t.tween_property(_name_label, "modulate:a", 1.0, 0.3)
	t.tween_property(_ops_label, "modulate:a", 1.0, 0.3)

	await get_tree().create_timer(2.0).timeout

	var t2 := create_tween()
	t2.set_parallel(true)
	t2.tween_property(_title, "modulate:a", 0.0, 0.25)
	t2.tween_property(_name_label, "modulate:a", 0.0, 0.25)
	t2.tween_property(_ops_label, "modulate:a", 0.0, 0.25)
	await t2.finished

	get_tree().change_scene_to_file("res://scenes/Game.tscn")
