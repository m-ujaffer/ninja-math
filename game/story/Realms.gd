class_name Realms
extends RefCounted

## Static story data: the five realms of The Shattered Abacus.
## Same 5-groups-by-operator structure as the 2D game's StoryManager
## (tag v1-2d): 4 missions per realm, the last being the Warden fight.

const MISSIONS_PER_REALM := 4

const REALMS := [
	{
		"slug": "sumwood",
		"name": "Sumwood Grove",
		"ops": ["add"],
		"warden": "Tallyroot",
		"warden_title": "Moss Golem",
		"power": "sum_volley",
		"palette": {"sky": Color("0e1420"), "fog": Color("1c2a30"), "light": Color("ffc880")},
	},
	{
		"slug": "hollow_peaks",
		"name": "Hollow Peaks",
		"ops": ["subtract"],
		"warden": "Minuso",
		"warden_title": "Frost Oni",
		"power": "shadow_cut",
		"palette": {"sky": Color("1a2433"), "fog": Color("8fa8c2"), "light": Color("cfe6ff")},
	},
	{
		"slug": "forge_of_many",
		"name": "Forge of Many",
		"ops": ["multiply"],
		"warden": "Duplex",
		"warden_title": "Twin-Headed Dragon",
		"power": "clone_swarm",
		"palette": {"sky": Color("2a1410"), "fog": Color("5a2a18"), "light": Color("ff8a3d")},
	},
	{
		"slug": "splitsky",
		"name": "Splitsky Spire",
		"ops": ["divide"],
		"warden": "Fractia",
		"warden_title": "Phoenix",
		"power": "split_strike",
		"palette": {"sky": Color("3a2240"), "fog": Color("e0a070"), "light": Color("ffd9a0")},
	},
	{
		"slug": "null_citadel",
		"name": "Null Citadel",
		"ops": ["add", "subtract", "multiply", "divide"],
		"warden": "Null",
		"warden_title": "Shadow Sorcerer",
		"power": "",
		"palette": {"sky": Color("0e0818"), "fog": Color("2a1440"), "light": Color("b07aff")},
	},
]

const POWERS := {
	"sum_volley": {"name": "Sum Volley", "op": "add", "desc": "Throw a shuriken for every point of the answer."},
	"shadow_cut": {"name": "Shadow Cut", "op": "subtract", "desc": "Slash away enemy armor."},
	"clone_swarm": {"name": "Clone Swarm", "op": "multiply", "desc": "Summon shadow clones to fight beside you."},
	"split_strike": {"name": "Split Strike", "op": "divide", "desc": "Lightning that splits across nearby enemies."},
}

static func realm_count() -> int:
	return REALMS.size()

static func total_missions() -> int:
	return REALMS.size() * MISSIONS_PER_REALM

static func get_realm(index: int) -> Dictionary:
	return REALMS[clampi(index, 0, REALMS.size() - 1)]

static func is_warden_mission(mission_in_realm: int) -> bool:
	return mission_in_realm == MISSIONS_PER_REALM - 1

## Absolute mission number (1-based) used as the Difficulty tier, so the
## answer band climbs steadily across the whole campaign.
static func tier_for(realm_index: int, mission_in_realm: int) -> int:
	return realm_index * MISSIONS_PER_REALM + mission_in_realm + 1

## Final realm mixes two random operators per mission (seeded so it's stable),
## and all four in the Null fight — matching the 2D game's Final Trials.
static func ops_for(realm_index: int, mission_in_realm: int) -> Array:
	var realm := get_realm(realm_index)
	if realm_index < REALMS.size() - 1 or is_warden_mission(mission_in_realm):
		return realm["ops"].duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = tier_for(realm_index, mission_in_realm)
	var pool: Array = ["add", "subtract", "multiply", "divide"]
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	return pool.slice(0, 2)

## Ottoro teaches each realm's power on arrival, so the player owns the power
## of every realm they have reached: all cleared realms plus the current one.
static func powers_unlocked(realms_cleared: int) -> Array:
	var out: Array = []
	for i in range(min(realms_cleared + 1, REALMS.size())):
		var p: String = REALMS[i]["power"]
		if p != "":
			out.append(p)
	return out
