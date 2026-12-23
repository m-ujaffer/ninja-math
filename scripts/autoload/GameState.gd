extends Node

# Replaces Phaser's scene.start(key, data) payload-passing — Godot scene
# changes don't carry arbitrary data, so run state lives here instead.

var score: int = 0
var lives: int = Constants.LIVES_MAX
var level: int = 1
var correct_count: int = 0
var best_score: int = 0

var mode: String = "novice"
var game_mode: String = "endless"  # "story" | "endless"

var music_enabled: bool = true
var sfx_enabled: bool = true
var music_volume: float = 0.8
var sfx_volume: float = 1.0

const SAVE_PATH := "user://save.dat"

func _ready() -> void:
	load_save()
	apply_audio_settings()

func reset_for_new_game() -> void:
	score = 0
	lives = LevelManager.get_max_lives(mode)
	level = 1
	correct_count = 0

func save_mode() -> void:
	_persist()

func save_best_score_if_beaten(final_score: int) -> bool:
	var is_new_best := final_score > best_score
	if is_new_best:
		best_score = final_score
		_persist()
	return is_new_best

func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var data = f.get_var()
	if data is Dictionary:
		best_score = data.get("best_score", 0)
		mode = data.get("mode", "novice")
		game_mode = data.get("game_mode", "endless")
		music_enabled = data.get("music_enabled", true)
		sfx_enabled = data.get("sfx_enabled", true)
		music_volume = data.get("music_volume", 0.8)
		sfx_volume = data.get("sfx_volume", 1.0)

func apply_audio_settings() -> void:
	var music_bus := AudioServer.get_bus_index("Music")
	var sfx_bus := AudioServer.get_bus_index("SFX")
	AudioServer.set_bus_mute(music_bus, not music_enabled)
	AudioServer.set_bus_mute(sfx_bus, not sfx_enabled)
	AudioServer.set_bus_volume_db(music_bus, linear_to_db(music_volume))
	AudioServer.set_bus_volume_db(sfx_bus, linear_to_db(sfx_volume))

func save_settings() -> void:
	_persist()
	apply_audio_settings()

func _persist() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_var({
		"best_score": best_score,
		"mode": mode,
		"game_mode": game_mode,
		"music_enabled": music_enabled,
		"sfx_enabled": sfx_enabled,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
	})
