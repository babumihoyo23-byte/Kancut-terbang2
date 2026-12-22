extends Node2D

var world_width: float = 4200.0


func _draw() -> void:
	draw_rect(Rect2(0, 0, world_width, 270), Color(0.46, 0.67, 0.78, 1))
	_draw_mountains()
	_draw_forest()
	draw_rect(Rect2(0, 205, world_width, 65), Color(0.28, 0.32, 0.22, 1))

	# River and bridge
	draw_rect(Rect2(980, 205, 260, 65), Color(0.20, 0.48, 0.58, 1))
	draw_rect(Rect2(1080, 195, 60, 75), Color(0.40, 0.34, 0.24, 1))
	for x in range(1085, 1140, 10):
		draw_line(Vector2(x, 195), Vector2(x, 270), Color(0.20, 0.17, 0.13, 1), 2.0)

	# Road
	draw_rect(Rect2(0, 198, world_width, 22), Color(0.25, 0.25, 0.24, 1))
	for x in range(20, int(world_width), 70):
		draw_rect(Rect2(x, 208, 34, 3), Color(0.60, 0.58, 0.48, 1))

	# Friendly base
	draw_rect(Rect2(260, 170, 220, 50), Color(0.20, 0.26, 0.22, 1))
	draw_rect(Rect2(290, 145, 70, 25), Color(0.28, 0.34, 0.29, 1))
	draw_rect(Rect2(380, 150, 80, 20), Color(0.32, 0.36, 0.31, 1))

	# Forward landing zone
	draw_rect(Rect2(1698, 205, 104, 15), Color(0.15, 0.18, 0.16, 1))

	# Town
	for x in [1480, 1560, 1640]:
		draw_rect(Rect2(x, 172, 48, 33), Color(0.38, 0.36, 0.31, 1))
		draw_rect(Rect2(x + 8, 158, 32, 14), Color(0.30, 0.29, 0.27, 1))

	# Opposing base
	draw_rect(Rect2(3300, 160, 420, 60), Color(0.22, 0.20, 0.18, 1))
	draw_rect(Rect2(3360, 125, 110, 35), Color(0.27, 0.24, 0.21, 1))
	draw_rect(Rect2(3520, 130, 130, 30), Color(0.30, 0.25, 0.21, 1))
	for x in range(3350, 3680, 45):
		draw_rect(Rect2(x, 155, 28, 45), Color(0.25, 0.27, 0.21, 1))

	# Airfield
	draw_rect(Rect2(2460, 180, 520, 40), Color(0.32, 0.31, 0.28, 1))
	for x in range(2500, 2940, 90):
		draw_line(Vector2(x, 198), Vector2(x + 40, 198), Color(0.72, 0.70, 0.56, 1), 3.0)


func _ready() -> void:
	queue_redraw()


func _draw_mountains() -> void:
	var points := PackedVector2Array()
	var heights := [155, 120, 145, 95, 140, 110, 150]
	var x := -100.0
	points.append(Vector2(-100, 205))
	for i in range(heights.size()):
		points.append(Vector2(x + 350 * i, heights[i]))
		points.append(Vector2(x + 450 * i, 205))
	points.append(Vector2(world_width, 205))
	draw_colored_polygon(points, Color(0.38, 0.44, 0.41, 1))


func _draw_forest() -> void:
	for x in range(620, 950, 28):
		var y := 205
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, y - 42), Vector2(x - 10, y - 10), Vector2(x - 18, y),
			Vector2(x + 18, y), Vector2(x + 10, y - 10)
		]), Color(0.18, 0.32, 0.20, 1))
	for x in range(2750, 3270, 32):
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, 162), Vector2(x - 12, 195), Vector2(x - 20, 205),
			Vector2(x + 20, 205), Vector2(x + 12, 195)
		]), Color(0.16, 0.29, 0.18, 1))
