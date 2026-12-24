class_name HUD
extends CanvasLayer

## In-game overlay: hearts, Focus bar + power button, beads, streak,
## wave/objective text and a speech banner for Sensei Ottoro.

signal power_pressed

var _hearts: HeartsBar
var _focus_bar: ProgressBar
var _focus_fill: StyleBoxFlat
var _power_btn: Button
var _beads: Label
var _streak: Label
var _objective: Label
var _banner: PanelContainer
var _banner_label: Label
var _center: Label
var _power_name := "Sum Volley"
var _ready_pulse := 0.0

func _ready() -> void:
	layer = 5
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_hearts = HeartsBar.new()
	_hearts.position = Vector2(24, 20)
	root.add_child(_hearts)

	# Focus bar, bottom centre.
	var bottom := VBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.offset_top = -120
	bottom.offset_bottom = -20
	bottom.offset_left = -220
	bottom.offset_right = 220
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	_power_btn = Button.new()
	_power_btn.focus_mode = Control.FOCUS_NONE
	_power_btn.custom_minimum_size = Vector2(440, 54)
	UiStyle.style_button(_power_btn, UiStyle.STONE, Color("15121b"), 16)
	_power_btn.pressed.connect(func(): power_pressed.emit())
	bottom.add_child(_power_btn)
	_focus_bar = ProgressBar.new()
	_focus_bar.custom_minimum_size = Vector2(440, 18)
	_focus_bar.show_percentage = false
	_focus_bar.max_value = 100
	_focus_bar.add_theme_stylebox_override("background", UiStyle.box(Color(0, 0, 0, 0.6), Color("15121b"), 3, 0))
	_focus_fill = UiStyle.box(Color("6ab8ff"), Color.TRANSPARENT, 0, 0)
	_focus_bar.add_theme_stylebox_override("fill", _focus_fill)
	_focus_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(_focus_bar)

	_beads = UiStyle.label("0", 22, UiStyle.GOLD, 6)
	_beads.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_beads.offset_left = -260
	_beads.offset_right = -24
	_beads.offset_top = 22
	_beads.offset_bottom = 56
	_beads.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_beads)

	_streak = UiStyle.label("", 18, Color("ffee44"), 6)
	_streak.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_streak.offset_left = -360
	_streak.offset_right = -24
	_streak.offset_top = 62
	_streak.offset_bottom = 92
	_streak.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_streak)

	_objective = UiStyle.label("", 16, Color.WHITE, 6)
	_objective.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_objective.offset_left = -300
	_objective.offset_right = 300
	_objective.offset_top = 24
	_objective.offset_bottom = 56
	root.add_child(_objective)

	_center = UiStyle.label("", 44, UiStyle.GOLD, 12)
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.offset_bottom = -160
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_center)

	_banner = PanelContainer.new()
	_banner.add_theme_stylebox_override("panel", UiStyle.box(Color(UiStyle.PARCHMENT, 0.96), Color("6a4a2a"), 5, 16))
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_banner.offset_left = -420
	_banner.offset_right = 420
	_banner.offset_top = -270
	_banner.offset_bottom = -150
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_label = Label.new()
	_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner_label.add_theme_font_size_override("font_size", 15)
	_banner_label.add_theme_color_override("font_color", UiStyle.INK)
	_banner_label.add_theme_constant_override("line_spacing", 8)
	_banner.add_child(_banner_label)
	_banner.visible = false
	root.add_child(_banner)
	set_focus(0, 100)

func set_power_name(n: String) -> void:
	_power_name = n

func set_health(hp: int, max_hp: int) -> void:
	_hearts.set_hp(hp, max_hp, Player.HP_PER_HEART)

func set_focus(value: float, max_value: float) -> void:
	_focus_bar.max_value = max_value
	_focus_bar.value = value
	var full := value >= max_value
	_power_btn.disabled = not full
	_power_btn.text = ("%s READY!  [Q]" % _power_name.to_upper()) if full else ("%s  %d%%" % [_power_name, int(value / max_value * 100.0)])
	_focus_fill.bg_color = UiStyle.GOLD if full else Color("6ab8ff")

func set_beads(n: int) -> void:
	_beads.text = "%d beads" % n

func set_streak(n: int, mult: float) -> void:
	_streak.text = "" if n < 2 else "Streak %d  x%s" % [n, str(mult).trim_suffix(".0")]

func set_objective(text: String) -> void:
	_objective.text = text

func say(speaker: String, text: String, seconds: float = 5.0) -> void:
	_banner_label.text = "%s:\n%s" % [speaker, text]
	_banner.visible = true
	var id := Time.get_ticks_msec()
	_banner.set_meta("id", id)
	get_tree().create_timer(seconds, true, false, true).timeout.connect(func():
		if _banner.get_meta("id", 0) == id:
			_banner.visible = false)

func hide_banner() -> void:
	_banner.visible = false
	_banner.set_meta("id", 0)

func flash_center(text: String, seconds: float = 1.6, color: Color = UiStyle.GOLD) -> void:
	_center.text = text
	_center.add_theme_color_override("font_color", color)
	_center.modulate.a = 1.0
	_center.scale = Vector2.ONE
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_interval(seconds)
	t.tween_property(_center, "modulate:a", 0.0, 0.4)

func _process(delta: float) -> void:
	if not _power_btn.disabled:
		_ready_pulse += delta * 6.0
		_power_btn.modulate = Color(1, 1, 1).lerp(Color(1.3, 1.2, 0.8), (sin(_ready_pulse) + 1) * 0.5)
	else:
		_power_btn.modulate = Color.WHITE


## Pixel hearts drawn with rects; each heart = 4 HP in quarter steps.
class HeartsBar extends Control:
	const PATTERN := [
		".XX.XX.",
		"XXXXXXX",
		"XXXXXXX",
		".XXXXX.",
		"..XXX..",
		"...X...",
	]
	const PX := 5
	var hp := 0
	var max_hp := 0
	var per := 4

	func set_hp(p_hp: int, p_max: int, p_per: int) -> void:
		hp = p_hp
		max_hp = p_max
		per = p_per
		custom_minimum_size = Vector2((max_hp / per) * (PX * 8), PX * 7)
		queue_redraw()

	func _draw() -> void:
		var hearts := int(ceil(float(max_hp) / per))
		for i in hearts:
			var fill := clampf(float(hp - i * per) / per, 0.0, 1.0)
			var ox := i * PX * 8
			for y in PATTERN.size():
				for x in PATTERN[y].length():
					if PATTERN[y][x] != "X":
						continue
					var r := Rect2(ox + x * PX, y * PX, PX, PX)
					draw_rect(r.grow(1), Color.BLACK)
			for y in PATTERN.size():
				for x in PATTERN[y].length():
					if PATTERN[y][x] != "X":
						continue
					var filled := float(x) / 7.0 < fill
					var c := Color("e8343a") if filled else Color("3a2a30")
					if filled and y == 1 and x < 3:
						c = Color("ff8a8a")
					draw_rect(Rect2(ox + x * PX, y * PX, PX, PX), c)
