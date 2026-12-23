extends Node2D

var world_width: float = 4200.0
var cloud_offset: float = 0.0


func _draw() -> void:
	draw_rect(Rect2(0, 0, world_width, 720), Color(0.42, 0.67, 0.84, 1))
	draw_rect(Rect2(0, 260, world_width, 170), Color(0.53, 0.74, 0.86, 1))
	draw_rect(Rect2(0, 430, world_width, 130), Color(0.62, 0.79, 0.85, 1))
	_draw_clouds()
	_draw_mountains()
	_draw_forest()
	draw_rect(Rect2(0, 620, world_width, 100), Color(0.30, 0.37, 0.25, 1))

	# River and bridge
	draw_rect(Rect2(980, 620, 260, 100), Color(0.18, 0.47, 0.61, 1))
	for y in range(636, 710, 18):
		draw_line(Vector2(990, y), Vector2(1060, y - 5), Color(0.40, 0.67, 0.73, 1), 2.0)
	draw_rect(Rect2(1080, 606, 60, 114), Color(0.40, 0.34, 0.24, 1))
	for x in range(1085, 1140, 10):
		draw_line(Vector2(x, 606), Vector2(x, 720), Color(0.20, 0.17, 0.13, 1), 3.0)

	# Road
	draw_rect(Rect2(0, 630, world_width, 30), Color(0.28, 0.28, 0.25, 1))
	for x in range(20, int(world_width), 70):
		draw_rect(Rect2(x, 643, 34, 3), Color(0.70, 0.64, 0.48, 1))
	for x in range(40, int(world_width), 125):
		draw_rect(Rect2(x, 674, 24, 4), Color(0.23, 0.30, 0.19, 1))
		draw_rect(Rect2(x + 9, 666, 4, 10), Color(0.23, 0.30, 0.19, 1))

	# Friendly base
	draw_rect(Rect2(260, 585, 220, 45), Color(0.20, 0.26, 0.22, 1))
	draw_rect(Rect2(290, 545, 70, 40), Color(0.28, 0.34, 0.29, 1))
	draw_rect(Rect2(380, 553, 80, 32), Color(0.32, 0.36, 0.31, 1))
	draw_rect(Rect2(310, 559, 22, 26), Color(0.57, 0.72, 0.74, 1))
	draw_rect(Rect2(400, 563, 18, 22), Color(0.57, 0.72, 0.74, 1))

	# Forward landing zone
	draw_rect(Rect2(1698, 626, 104, 16), Color(0.15, 0.18, 0.16, 1))
	draw_rect(Rect2(1710, 629, 18, 9), Color(0.91, 0.80, 0.34, 1))
	draw_rect(Rect2(1770, 629, 18, 9), Color(0.91, 0.80, 0.34, 1))

	# Town
	for x in [1480, 1560, 1640]:
		draw_rect(Rect2(x, 570, 48, 60), Color(0.38, 0.36, 0.31, 1))
		draw_rect(Rect2(x + 8, 543, 32, 27), Color(0.30, 0.29, 0.27, 1))
		draw_rect(Rect2(x + 12, 580, 9, 13), Color(0.66, 0.68, 0.55, 1))
		draw_rect(Rect2(x + 29, 580, 9, 13), Color(0.66, 0.68, 0.55, 1))

	# Opposing base
	draw_rect(Rect2(3300, 580, 420, 50), Color(0.22, 0.20, 0.18, 1))
	draw_rect(Rect2(3360, 530, 110, 50), Color(0.27, 0.24, 0.21, 1))
	draw_rect(Rect2(3520, 538, 130, 42), Color(0.30, 0.25, 0.21, 1))
	for x in range(3350, 3680, 45):
		draw_rect(Rect2(x, 572, 28, 58), Color(0.25, 0.27, 0.21, 1))

	# Airfield
	draw_rect(Rect2(2460, 600, 520, 40), Color(0.32, 0.31, 0.28, 1))
	for x in range(2500, 2940, 90):
		draw_line(Vector2(x, 619), Vector2(x + 40, 619), Color(0.72, 0.70, 0.56, 1), 3.0)


func _ready() -> void:
	queue_redraw()


func _process(delta: float) -> void:
	cloud_offset = fposmod(cloud_offset + delta * 8.0, 920.0)
	queue_redraw()


func _draw_clouds() -> void:
	for index in range(8):
		var x := fposmod(float(index) * 610.0 - cloud_offset, world_width + 180.0) - 80.0
		var y := 95.0 + float((index * 73) % 205)
		var cloud_color := Color(0.85, 0.91, 0.91, 0.72)
		draw_rect(Rect2(x, y, 82, 14), cloud_color)
		draw_rect(Rect2(x + 14, y - 10, 44, 12), cloud_color)
		draw_rect(Rect2(x + 25, y + 14, 33, 5), Color(0.69, 0.81, 0.83, 0.70))


func _draw_mountains() -> void:
	var heights := [415, 355, 400, 325, 410, 370, 430]
	var points := PackedVector2Array([Vector2(-100, 620)])
	for i in range(heights.size()):
		points.append(Vector2(-100.0 + 350.0 * i, heights[i]))
		points.append(Vector2(350.0 + 350.0 * i, 620))
	points.append(Vector2(world_width, 620))
	draw_colored_polygon(points, Color(0.48, 0.62, 0.64, 1))
	for index in range(6):
		var x := float(index) * 780.0 + 90.0
		var y := 455.0 + float(index % 2) * 38.0
		draw_rect(Rect2(x, y, 210, 10), Color(0.58, 0.70, 0.68, 0.85))
		draw_rect(Rect2(x + 40, y - 13, 130, 12), Color(0.58, 0.70, 0.68, 0.85))


func _draw_forest() -> void:
	for x in range(620, 950, 28):
		_draw_tree(float(x), 620.0, 66.0)
	for x in range(2750, 3270, 32):
		_draw_tree(float(x), 575.0, 76.0)


func _draw_tree(x: float, ground_y: float, height: float) -> void:
	draw_rect(Rect2(x - 3, ground_y - height * 0.38, 6, height * 0.38), Color(0.31, 0.24, 0.16, 1))
	draw_rect(Rect2(x - 12, ground_y - height * 0.73, 24, height * 0.39), Color(0.19, 0.36, 0.22, 1))
	draw_rect(Rect2(x - 7, ground_y - height, 14, height * 0.32), Color(0.27, 0.44, 0.25, 1))
