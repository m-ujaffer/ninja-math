class_name SaveData
extends RefCounted

## Versioned save format (user://save.json). Pure data + (de)serialisation so
## it is unit-testable without touching the filesystem; GameState does the IO.
##
## v1 = the 2D game's user://save.dat (Godot store_var Dictionary):
##      {best_score, mode, game_mode, music_enabled, sfx_enabled, music_volume, sfx_volume}
## v2 = this format.

const VERSION := 2

# Settings
var mode: String = "novice"            # Difficulty.MODES
var music_enabled: bool = true
var sfx_enabled: bool = true
var music_volume: float = 0.8
var sfx_volume: float = 1.0
var quality: String = "auto"           # "auto" | "low" | "medium" | "high"
var timer_enabled: bool = false        # expert opt-in fail timer on Math Challenges
var dyslexic_font: bool = false

# Progress
var realms_cleared: int = 0
var mission_stars: Dictionary = {}     # "realm:mission" -> 0..3
var beads: int = 0
var inventory: Array = []              # item ids
var equipped: Dictionary = {"weapon": "bamboo_katana", "armor": "apprentice_gi", "charm": ""}
var chaos_best_floor: int = 0
var chaos_best_score: int = 0
var legacy_best_score: int = 0         # carried over from the 2D game, shown on the Progress screen

var mastery := MasteryTracker.new()

func to_dict() -> Dictionary:
	return {
		"version": VERSION,
		"settings": {
			"mode": mode,
			"music_enabled": music_enabled,
			"sfx_enabled": sfx_enabled,
			"music_volume": music_volume,
			"sfx_volume": sfx_volume,
			"quality": quality,
			"timer_enabled": timer_enabled,
			"dyslexic_font": dyslexic_font,
		},
		"progress": {
			"realms_cleared": realms_cleared,
			"mission_stars": mission_stars.duplicate(),
			"beads": beads,
			"inventory": inventory.duplicate(),
			"equipped": equipped.duplicate(),
			"chaos_best_floor": chaos_best_floor,
			"chaos_best_score": chaos_best_score,
			"legacy_best_score": legacy_best_score,
		},
		"mastery": mastery.to_dict(),
	}

static func from_dict(data: Dictionary) -> SaveData:
	var s := SaveData.new()
	var st: Dictionary = data.get("settings", {})
	s.mode = str(st.get("mode", s.mode))
	if not s.mode in Difficulty.MODES:
		s.mode = "novice"
	s.music_enabled = bool(st.get("music_enabled", s.music_enabled))
	s.sfx_enabled = bool(st.get("sfx_enabled", s.sfx_enabled))
	s.music_volume = clampf(float(st.get("music_volume", s.music_volume)), 0.0, 1.0)
	s.sfx_volume = clampf(float(st.get("sfx_volume", s.sfx_volume)), 0.0, 1.0)
	s.quality = str(st.get("quality", s.quality))
	s.timer_enabled = bool(st.get("timer_enabled", s.timer_enabled))
	s.dyslexic_font = bool(st.get("dyslexic_font", s.dyslexic_font))

	var pr: Dictionary = data.get("progress", {})
	s.realms_cleared = clampi(int(pr.get("realms_cleared", 0)), 0, Realms.realm_count())
	var stars = pr.get("mission_stars", {})
	if stars is Dictionary:
		for k in stars:
			s.mission_stars[str(k)] = clampi(int(stars[k]), 0, 3)
	s.beads = max(0, int(pr.get("beads", 0)))
	var inv = pr.get("inventory", [])
	if inv is Array:
		s.inventory = inv.map(func(x): return str(x))
	var eq = pr.get("equipped", {})
	if eq is Dictionary:
		for slot in s.equipped:
			if eq.has(slot):
				s.equipped[slot] = str(eq[slot])
	s.chaos_best_floor = int(pr.get("chaos_best_floor", 0))
	s.chaos_best_score = int(pr.get("chaos_best_score", 0))
	s.legacy_best_score = int(pr.get("legacy_best_score", 0))

	var m = data.get("mastery", {})
	if m is Dictionary:
		s.mastery.from_dict(m)
	return s

## Migrates the 2D game's save.dat dictionary. Story progress isn't carried
## over (the campaign is new), but settings and the best score are.
static func from_legacy(v1: Dictionary) -> SaveData:
	var s := SaveData.new()
	var m := str(v1.get("mode", "novice"))
	s.mode = m if m in Difficulty.MODES else "novice"
	s.music_enabled = bool(v1.get("music_enabled", true))
	s.sfx_enabled = bool(v1.get("sfx_enabled", true))
	s.music_volume = clampf(float(v1.get("music_volume", 0.8)), 0.0, 1.0)
	s.sfx_volume = clampf(float(v1.get("sfx_volume", 1.0)), 0.0, 1.0)
	s.legacy_best_score = int(v1.get("best_score", 0))
	return s

static func mission_key(realm_index: int, mission_in_realm: int) -> String:
	return "%d:%d" % [realm_index, mission_in_realm]
