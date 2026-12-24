extends Node

## Owns Engine.time_scale so slow-motion (Math Challenge) and hit-stop
## don't fight each other: the effective scale is the minimum of all active
## effects. Runs on real time (unaffected by its own scaling or pause).

const MATH_SLOWMO := 0.15

var _slowmo_sources := {}     # source name -> scale
var _hitstop_until_ms := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func set_slowmo(source: String, scale: float) -> void:
	_slowmo_sources[source] = scale
	_apply()

func clear_slowmo(source: String) -> void:
	_slowmo_sources.erase(source)
	_apply()

## Freezes the action for a few real-time milliseconds on big hits.
func hitstop(duration_sec: float = 0.06) -> void:
	_hitstop_until_ms = max(_hitstop_until_ms, Time.get_ticks_msec() + int(duration_sec * 1000.0))
	_apply()

func reset() -> void:
	_slowmo_sources.clear()
	_hitstop_until_ms = 0
	_apply()

func _process(_delta: float) -> void:
	if _hitstop_until_ms > 0 and Time.get_ticks_msec() >= _hitstop_until_ms:
		_hitstop_until_ms = 0
		_apply()

func _apply() -> void:
	var s := 1.0
	for v in _slowmo_sources.values():
		s = min(s, v)
	if _hitstop_until_ms > 0:
		s = min(s, 0.03)
	Engine.time_scale = s
