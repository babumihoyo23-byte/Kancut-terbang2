extends RefCounted

const SCALE := 2.0
const DIR := "res://assets/sprites/%s.png"


# Draw commands only keep a texture's ID, so hold a reference to each one.
static var _cache: Dictionary = {}


static func texture(name: String) -> Texture2D:
	if not _cache.has(name):
		_cache[name] = load(DIR % name)
	return _cache[name]


# Draws a sprite at 2x with its bottom centre on "feet"; facing -1 mirrors it.
static func stand(canvas: CanvasItem, name: String, feet: Vector2, facing: float = 1.0) -> void:
	var tex := texture(name)
	var size := tex.get_size() * SCALE
	canvas.draw_set_transform(feet, 0.0, Vector2(facing, 1.0))
	canvas.draw_texture_rect(tex, Rect2(Vector2(-size.x * 0.5, -size.y), size), false)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
