extends Node2D

const ART := preload("res://scripts/effects/art.gd")
const HORIZON := 612.0

var world_width: float = 4200.0
var cloud_offset: float = 0.0


func _ready() -> void:
	queue_redraw()


func _process(delta: float) -> void:
	cloud_offset += delta * 8.0
	queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_2d()
	var view_x := camera.get_screen_center_position().x if camera != null else 640.0
	_draw_sky()
	_draw_clouds(view_x)
	# Distant mountains scroll slower than the ground.
	var mountain := ART.texture("mountains")
	var span := mountain.get_width() * ART.SCALE
	var start := fposmod(view_x * 0.6, span) - span
	while start < world_width + span:
		draw_texture_rect(mountain, Rect2(start, HORIZON - mountain.get_height() * ART.SCALE, span, mountain.get_height() * ART.SCALE), false)
		start += span
	var ground := ART.texture("ground")
	for x in range(-512, int(world_width) + 512, 512):
		draw_texture_rect(ground, Rect2(x, HORIZON, 512, 220), false)

	for x in [640, 700, 1560, 1640, 2480, 2560, 3420]:
		ART.stand(self, "palm", Vector2(x, HORIZON + 8 + x % 13))
	_draw_command_center(120.0, Color(0.25, 0.55, 0.95, 1))
	_draw_command_center(3960.0, Color(0.88, 0.27, 0.22, 1))
	ART.stand(self, "pad", Vector2(420, 668))


func _draw_sky() -> void:
	var top := Color(0.30, 0.39, 0.70, 1)
	var bottom := Color(0.80, 0.86, 0.96, 1)
	for band in range(24):
		draw_rect(Rect2(-512, band * 26.0, world_width + 1024, 27), top.lerp(bottom, band / 23.0))


func _draw_clouds(view_x: float) -> void:
	var names := ["cloud_a", "cloud_b", "cloud_c"]
	for index in range(12):
		var x := fposmod(float(index) * 437.0 - cloud_offset + view_x * 0.75, world_width + 600.0) - 300.0
		var y := 250.0 + float((index * 97) % 200)
		ART.stand(self, names[index % 3], Vector2(x, y))


func _draw_command_center(x: float, flag: Color) -> void:
	ART.stand(self, "command_center", Vector2(x, 622))
	draw_line(Vector2(x, 470), Vector2(x, 400), Color(0.2, 0.17, 0.15, 1), 5.0)
	draw_rect(Rect2(x + 2, 400, 60, 38), flag)
	draw_rect(Rect2(x + 2, 400, 60, 38), Color(0.15, 0.12, 0.1, 1), false, 2.0)
