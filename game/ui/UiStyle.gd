class_name UiStyle
extends RefCounted

## Chunky, square-cornered UI styling to match the voxel world.

const GOLD := Color("ffcf4a")
const PARCHMENT := Color("f3e2b8")
const INK := Color("2a1a10")
const STONE := Color("2b2733")
const STONE_LIGHT := Color("4a4456")
const GOOD := Color("5fd068")
const BAD := Color("ff5a4a")

static func box(bg: Color, border: Color = Color.TRANSPARENT, border_w: int = 0, pad: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_content_margin_all(pad)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_offset = Vector2(0, 6)
	s.shadow_size = 0
	return s

static func style_button(b: Button, bg: Color, border: Color, font_size: int = 40) -> void:
	var normal := box(bg, border, 4, 10)
	normal.shadow_size = 1
	var hover := box(bg.lightened(0.15), GOLD, 4, 10)
	hover.shadow_size = 1
	var pressed := box(bg.darkened(0.2), GOLD, 4, 10)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("disabled", normal)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color.BLACK)
	b.add_theme_constant_override("outline_size", 8)

static func label(text: String, size: int, color: Color = Color.WHITE, outline: int = 8) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l
