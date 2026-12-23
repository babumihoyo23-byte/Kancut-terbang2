extends Node2D

var world_width: float = 4200.0
var cloud_offset: float = 0.0


func _draw() -> void:
	draw_rect(Rect2(0, 0, world_width, 720), Color(0.36, 0.51, 0.78, 1))
	draw_rect(Rect2(0, 260, world_width, 170), Color(0.55, 0.70, 0.88, 1))
	draw_rect(Rect2(0, 430, world_width, 190), Color(0.78, 0.84, 0.92, 1))
	_draw_clouds()
	_draw_mountains()
	for x in [620, 660, 1560, 1600, 2480, 2540, 3420]:
		_draw_palm(float(x), 620.0, 70.0 + float(int(x) % 40))
	draw_rect(Rect2(0, 612, world_width, 218), Color(0.90, 0.78, 0.55, 1))
	for x in range(30, int(world_width), 90):
		draw_rect(Rect2(x, 672 + (x % 4) * 6, 30, 3), Color(0.76, 0.61, 0.40, 1))

	# Command centres
	_draw_command_center(120.0, Color(0.25, 0.55, 0.95, 1))
	_draw_command_center(3960.0, Color(0.88, 0.27, 0.22, 1))

	# Landing pad
	draw_rect(Rect2(330, 646, 180, 14), Color(0.35, 0.35, 0.33, 1))
	draw_rect(Rect2(350, 650, 140, 4), Color(0.95, 0.82, 0.30, 1))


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
	for index in range(9):
		var x := float(index) * 500.0 - 150.0
		var top := 440.0 - float((index * 67) % 110)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, 620), Vector2(x + 90, top + 45), Vector2(x + 150, top),
			Vector2(x + 210, top + 25), Vector2(x + 260, top + 10), Vector2(x + 390, 620)
		]), Color(0.69, 0.51, 0.47, 1) if index % 2 == 0 else Color(0.76, 0.60, 0.55, 1))


func _draw_command_center(x: float, flag: Color) -> void:
	draw_rect(Rect2(x - 90, 540, 180, 75), Color(0.68, 0.55, 0.37, 1))
	draw_rect(Rect2(x - 55, 505, 110, 36), Color(0.60, 0.48, 0.31, 1))
	draw_rect(Rect2(x - 18, 575, 36, 40), Color(0.22, 0.17, 0.12, 1))
	draw_line(Vector2(x, 505), Vector2(x, 440), Color(0.2, 0.2, 0.2, 1), 4.0)
	draw_rect(Rect2(x + 2, 440, 46, 28), flag)


func _draw_palm(x: float, ground_y: float, height: float) -> void:
	draw_line(Vector2(x, ground_y), Vector2(x + 6, ground_y - height), Color(0.45, 0.32, 0.20, 1), 6.0)
	var crown := Vector2(x + 6, ground_y - height)
	for tip in [Vector2(-30, 8), Vector2(-24, -14), Vector2(0, -22), Vector2(24, -14), Vector2(30, 8)]:
		draw_line(crown, crown + tip, Color(0.24, 0.42, 0.22, 1), 5.0)


