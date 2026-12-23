class_name SpriteSheetLoader
extends RefCounted

const FRAME_SIZE := 64

## Loads a horizontal-strip spritesheet PNG and registers it as one named
## animation on the given SpriteFrames resource, slicing FRAME_SIZE columns.
## Falls back to a generated placeholder strip (matching PreloadScene.ts's
## generatePlaceholders()) if the file doesn't exist on disk yet.
static func add_animation_from_sheet(
	frames: SpriteFrames,
	anim_name: String,
	sheet_path: String,
	frame_count: int,
	fps: float,
	loop: bool,
	placeholder_color: Color = Color(1, 1, 1)
) -> void:
	frames.add_animation(anim_name)
	frames.set_animation_speed(anim_name, fps)
	frames.set_animation_loop(anim_name, loop)

	var tex: Texture2D = load(sheet_path) if ResourceLoader.exists(sheet_path) else null
	if tex == null:
		push_warning("SpriteSheetLoader: missing '%s' — using placeholder" % sheet_path)
		tex = _build_placeholder_strip(frame_count, placeholder_color)

	for i in range(frame_count):
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(i * FRAME_SIZE, 0, FRAME_SIZE, FRAME_SIZE)
		frames.add_frame(anim_name, atlas)

## Loads a single static texture, falling back to a generated placeholder
## square if the file doesn't exist yet (same fallback used for spritesheets).
static func load_texture_or_placeholder(path: String, color: Color = Color(1, 1, 1)) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	push_warning("SpriteSheetLoader: missing '%s' — using placeholder" % path)
	return _build_placeholder_strip(1, color)

static func _build_placeholder_strip(frame_count: int, color: Color) -> ImageTexture:
	var img := Image.create(FRAME_SIZE * frame_count, FRAME_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in range(frame_count):
		for y in range(4, FRAME_SIZE - 4):
			for x in range(4, FRAME_SIZE - 4):
				img.set_pixel(i * FRAME_SIZE + x, y, color)
	return ImageTexture.create_from_image(img)
