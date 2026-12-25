extends Control

const ART := preload("res://scripts/effects/art.gd")
const BUNKER := preload("res://scripts/levels/bunker.gd")
const WORLD_WIDTH := 4200.0

var helicopter: Node2D
var stars: int = 3


func _process(_delta: float) -> void:
	queue_redraw()


func _map_x(world_x: float) -> float:
	return clampf(world_x / WORLD_WIDTH, 0.0, 1.0) * size.x


func _draw() -> void:
	var middle := size.y * 0.5
	draw_line(Vector2(0, middle), Vector2(size.x, middle), Color(1, 1, 1, 0.5), 2.0)
	draw_rect(Rect2(0, 2, 10, size.y - 4), BUNKER.color_for(1))
	draw_rect(Rect2(size.x - 10, 2, 10, size.y - 4), BUNKER.color_for(-1))
	for bunker in get_tree().get_nodes_in_group("bunkers"):
		var x := _map_x(bunker.global_position.x)
		draw_line(Vector2(x, 3), Vector2(x, middle), Color.WHITE, 2.0)
		draw_rect(Rect2(x, 3, 9, 7), BUNKER.color_for(bunker.holder))
	for unit in get_tree().get_nodes_in_group("battle_units"):
		var y := middle - 6.0 if unit.airborne else middle + 2.0
		draw_rect(Rect2(_map_x(unit.global_position.x) - 2, y, 5, 5), BUNKER.color_for(1 if unit.friendly else -1))
	if is_instance_valid(helicopter):
		draw_rect(Rect2(_map_x(helicopter.global_position.x) - 8, 2, 16, size.y - 4), Color(1.0, 0.85, 0.3, 1), false, 2.0)
	_draw_stars()
	_draw_ally_markers()


func _draw_stars() -> void:
	var star := ART.texture("star")
	for index in range(3):
		var tint := Color.WHITE if index < stars else Color(1, 1, 1, 0.25)
		draw_texture_rect(star, Rect2(size.x - 100 + index * 34, size.y + 16, 26, 26), false, tint)


# Points toward friendly helicopters that are off screen.
func _draw_ally_markers() -> void:
	var view := get_viewport_rect().size
	var to_screen := get_viewport().get_canvas_transform()
	for unit in get_tree().get_nodes_in_group("battle_units"):
		if unit.unit_type != "helicopter" or not unit.friendly:
			continue
		var point: Vector2 = to_screen * unit.global_position
		if point.x >= 0.0 and point.x <= view.x:
			continue
		var left := point.x < 0.0
		var at := Vector2(8.0 if left else view.x - 88.0, clampf(point.y, 150.0, 480.0)) - global_position
		draw_string(ThemeDB.fallback_font, at, "-ALLY-", HORIZONTAL_ALIGNMENT_CENTER, 80, 20, Color.WHITE)
		draw_string(ThemeDB.fallback_font, at + Vector2(0, 20), "<<<<" if left else ">>>>", HORIZONTAL_ALIGNMENT_CENTER, 80, 18, Color.WHITE)
