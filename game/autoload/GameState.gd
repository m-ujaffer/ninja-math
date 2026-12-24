extends Node

## Global run state + persistence. Scene changes don't carry data in Godot,
## so the current mission / run lives here (same pattern as the 2D game).

signal settings_changed

const SAVE_PATH := "user://save.json"
const LEGACY_SAVE_PATH := "user://save.dat"

var save := SaveData.new()

# Current run (not persisted)
var realm_index: int = 0
var mission_in_realm: int = 0
var game_mode: String = "story"  # "story" | "chaos"
var chaos_floor: int = 1
var run_score: int = 0
var run_beads: int = 0

func _ready() -> void:
	load_save()
	apply_audio_settings()

# ─── Convenience accessors ──────────────────────────────────────────────────

var mode: String:
	get: return save.mode

var mastery: MasteryTracker:
	get: return save.mastery

func current_tier() -> int:
	if game_mode == "chaos":
		return chaos_floor
	return Realms.tier_for(realm_index, mission_in_realm)

func current_ops() -> Array:
	if game_mode == "chaos":
		return ["add", "subtract", "multiply", "divide"]
	return Realms.ops_for(realm_index, mission_in_realm)

func problem_settings() -> Dictionary:
	return Difficulty.get_problem_settings(current_tier(), save.mode, current_ops())

func unlocked_powers() -> Array:
	if game_mode == "chaos":
		return Realms.powers_unlocked(Realms.realm_count())
	return Realms.powers_unlocked(max(save.realms_cleared, realm_index))

# ─── Run lifecycle ──────────────────────────────────────────────────────────

func start_mission(p_realm: int, p_mission: int) -> void:
	game_mode = "story"
	realm_index = p_realm
	mission_in_realm = p_mission
	run_score = 0
	run_beads = 0

func complete_mission(stars: int) -> void:
	var key := SaveData.mission_key(realm_index, mission_in_realm)
	save.mission_stars[key] = max(save.mission_stars.get(key, 0), clampi(stars, 0, 3))
	save.beads += run_beads
	if Realms.is_warden_mission(mission_in_realm) and realm_index >= save.realms_cleared:
		save.realms_cleared = realm_index + 1
	persist()

func record_answer(problem: Dictionary, was_correct: bool) -> void:
	if problem.has("fact_key"):
		save.mastery.record(problem["fact_key"], was_correct)

# ─── Persistence ────────────────────────────────────────────────────────────

func load_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var text := FileAccess.get_file_as_string(SAVE_PATH)
		var data = JSON.parse_string(text)
		if data is Dictionary:
			save = SaveData.from_dict(data)
			return
		push_warning("GameState: save.json unreadable, keeping a backup and starting fresh")
		DirAccess.copy_absolute(
			ProjectSettings.globalize_path(SAVE_PATH),
			ProjectSettings.globalize_path(SAVE_PATH + ".bak")
		)
	elif FileAccess.file_exists(LEGACY_SAVE_PATH):
		var f := FileAccess.open(LEGACY_SAVE_PATH, FileAccess.READ)
		var legacy = f.get_var()
		f.close()
		if legacy is Dictionary:
			save = SaveData.from_legacy(legacy)
			persist()
			return
	save = SaveData.new()

func persist() -> void:
	# Write to a temp file then rename, so a crash mid-write can't corrupt the save.
	var tmp := SAVE_PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("GameState: cannot write save (%s)" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(save.to_dict(), "\t"))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(SAVE_PATH))

func save_settings() -> void:
	persist()
	apply_audio_settings()
	settings_changed.emit()

func apply_audio_settings() -> void:
	var music_bus := AudioServer.get_bus_index("Music")
	var sfx_bus := AudioServer.get_bus_index("SFX")
	if music_bus >= 0:
		AudioServer.set_bus_mute(music_bus, not save.music_enabled)
		AudioServer.set_bus_volume_db(music_bus, linear_to_db(save.music_volume))
	if sfx_bus >= 0:
		AudioServer.set_bus_mute(sfx_bus, not save.sfx_enabled)
		AudioServer.set_bus_volume_db(sfx_bus, linear_to_db(save.sfx_volume))
