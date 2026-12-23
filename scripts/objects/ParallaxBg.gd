class_name ParallaxBg
extends ParallaxBackground

# Uses Godot's native ParallaxLayer + motion_mirroring for infinite scroll,
# replacing the manual two-copy "leapfrog" scroll from ParallaxBackground.ts —
# less code for the same visual result.

# Story Mode "journey" placeholder: a per-group tint applied to each layer's
# sprite so each operator group reads as a visually distinct leg of the
# journey without needing 5 sets of dedicated background art yet. Real
# per-group background art (documented in docs/story-asset-prompts.md) can
# replace this later by swapping each layer's texture per group instead.
const JOURNEY_TINTS := [
	Color(1.0, 1.0, 1.0, 1.0),   # group 0 (addition) — home dojo, neutral
	Color(0.82, 0.9, 1.0, 1.0),  # group 1 (subtraction) — cool mountain path
	Color(1.0, 0.82, 0.72, 1.0), # group 2 (multiplication) — dragon's lair, warm
	Color(1.0, 0.92, 0.6, 1.0),  # group 3 (division) — phoenix realm, golden
	Color(0.85, 0.78, 1.0, 1.0), # group 4 (final trials) — dusk, twilight approach
]

var _layer_sprites: Array[Sprite2D] = []

func _ready() -> void:
	var layers := [
		{"key": "bg-sky",  "y": 0.0,                                 "h": float(Constants.GAME_HEIGHT), "factor": Constants.PARALLAX_FACTORS["sky"]},
		{"key": "bg-mid",  "y": 0.0,                                 "h": float(Constants.GAME_HEIGHT), "factor": Constants.PARALLAX_FACTORS["mid"]},
		{"key": "bg-near", "y": float(Constants.GAME_HEIGHT - 320),  "h": 320.0,                        "factor": Constants.PARALLAX_FACTORS["near"]},
		{"key": "ground",  "y": float(Constants.GROUND_Y),           "h": 96.0,                         "factor": Constants.PARALLAX_FACTORS["ground"]},
	]

	for i in range(layers.size()):
		var spec: Dictionary = layers[i]
		var layer := ParallaxLayer.new()
		layer.motion_scale = Vector2(spec["factor"], 0)
		layer.motion_mirroring = Vector2(Constants.GAME_WIDTH, 0)
		layer.z_index = i
		add_child(layer)

		var tex: Texture2D = load("res://assets/sprites/%s.png" % spec["key"])
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.centered = false
		sprite.position = Vector2(0, spec["y"])
		var tex_size := tex.get_size()
		sprite.scale = Vector2(Constants.GAME_WIDTH / tex_size.x, spec["h"] / tex_size.y)
		layer.add_child(sprite)
		_layer_sprites.append(sprite)

func scroll(scroll_speed: float, delta: float) -> void:
	scroll_offset.x -= scroll_speed * delta

## ParallaxBackground extends CanvasLayer, which has no `modulate` of its own,
## so the journey tint is applied to each layer's Sprite2D (a real CanvasItem)
## instead of the root node.
func set_journey_group(group: int) -> void:
	var tint: Color = JOURNEY_TINTS[group] if group < JOURNEY_TINTS.size() else JOURNEY_TINTS[-1]
	for sprite in _layer_sprites:
		sprite.modulate = tint
