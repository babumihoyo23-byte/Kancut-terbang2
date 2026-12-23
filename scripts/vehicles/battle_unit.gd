extends Node2D

signal destroyed(unit: Node2D, killer_is_friendly: bool)

const ECONOMY := preload("res://scripts/systems/battle_economy.gd")

@export var unit_type: String = "m4_infantry"
@export var friendly: bool = true

var health: int
var max_health: int
var damage: int
var attack_range: float
var detection_range: float
var attack_cooldown: float
var movement_speed: float
var airborne: bool
var facing: float = 1.0
var destroyed_state: bool = false
var fire_timer: float = 0.0
var patrol_origin_x: float
var patrol_direction: float = 1.0
var wave_phase: float = 0.0
var last_hit_friendly: bool = false


func _ready() -> void:
	var stats: Dictionary = ECONOMY.UNITS.get(unit_type, ECONOMY.UNITS["m4_infantry"])
	max_health = int(stats.health)
	health = max_health
	damage = int(stats.damage)
	attack_range = float(stats.range)
	detection_range = attack_range * 2.5
	attack_cooldown = float(stats.cooldown)
	movement_speed = float(stats.speed)
	airborne = bool(stats.air)
	patrol_origin_x = global_position.x
	wave_phase = randf() * TAU
	facing = 1.0 if friendly else -1.0
	scale = Vector2(1.7, 1.7)
	add_to_group("battle_units")
	queue_redraw()


func _process(delta: float) -> void:
	if destroyed_state:
		return
	fire_timer = maxf(0.0, fire_timer - delta)
	var target := _find_target()
	# Ground troops keep marching instead of chasing aircraft they cannot reach yet.
	if target != null and not airborne and target.airborne and unit_type != "spaag" and global_position.distance_to(target.global_position) > attack_range:
		target = null
	if target == null:
		_patrol(delta)
		return

	var distance := global_position.distance_to(target.global_position)
	facing = signf(target.global_position.x - global_position.x)
	if facing == 0.0:
		facing = 1.0
	if not airborne and distance > attack_range * 0.82:
		global_position.x += facing * movement_speed * delta
		global_position.x = clampf(global_position.x, 40.0, 4160.0)
	if airborne:
		global_position.y = lerpf(global_position.y, target.global_position.y - 22.0, minf(delta * 0.35, 1.0))
	if distance <= attack_range and fire_timer <= 0.0:
		fire_timer = attack_cooldown
		var mission := get_tree().get_first_node_in_group("mission_controller")
		if mission != null:
			mission.spawn_unit_projectile(self, target, damage, friendly)
	queue_redraw()


func _find_target() -> Node2D:
	var best: Node2D
	var best_distance := detection_range
	for candidate in get_tree().get_nodes_in_group("battle_units"):
		if candidate == self or candidate.destroyed_state or candidate.friendly == friendly:
			continue
		if unit_type == "spaag" and not candidate.airborne:
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance < best_distance:
			best = candidate
			best_distance = distance
	return best


func _patrol(delta: float) -> void:
	var advance_direction := 1.0 if friendly else -1.0
	facing = advance_direction
	if airborne:
		wave_phase += delta * 0.45
		var turn_x := 3500.0 if friendly else 700.0
		if (friendly and global_position.x < turn_x) or (not friendly and global_position.x > turn_x):
			global_position.x += advance_direction * movement_speed * 0.7 * delta
		global_position.y = clampf(330.0 + sin(wave_phase) * 90.0, 190.0, 500.0)
	else:
		global_position.x = clampf(global_position.x + advance_direction * movement_speed * delta, 40.0, 4160.0)
	queue_redraw()


func take_damage(amount: int, killer_is_friendly: bool) -> bool:
	if destroyed_state:
		return false
	last_hit_friendly = killer_is_friendly
	health = maxi(0, health - amount)
	if health == 0:
		destroyed_state = true
		remove_from_group("battle_units")
		destroyed.emit(self, killer_is_friendly)
		queue_redraw()
		var fade := create_tween()
		fade.tween_interval(1.8)
		fade.tween_callback(queue_free)
		return true
	queue_redraw()
	return false


func _draw() -> void:
	var body_color := Color(0.29, 0.43, 0.25, 1) if friendly else Color(0.57, 0.31, 0.23, 1)
	var shadow_color := body_color.darkened(0.33)
	var window_color := Color(0.61, 0.76, 0.75, 1)
	draw_rect(Rect2(-12, -27, 24, 4), Color(0.12, 0.13, 0.13, 0.9))
	draw_rect(Rect2(-11, -26, 22.0 * float(health) / maxf(float(max_health), 1.0), 2), Color(0.38, 0.84, 0.42, 1))
	if friendly and unit_type == "helicopter":
		draw_string(ThemeDB.fallback_font, Vector2(-14, -31), "ALLY", HORIZONTAL_ALIGNMENT_CENTER, 28, 10, Color.WHITE)
	if destroyed_state:
		draw_rect(Rect2(-12, -3, 24, 6), Color(0.20, 0.19, 0.17, 1))
		draw_rect(Rect2(-5, -6, 10, 3), Color(0.36, 0.27, 0.20, 0.9))
		return

	if unit_type == "m4_infantry" or unit_type == "bazooka_infantry":
		_draw_infantry(body_color, shadow_color)
	elif unit_type == "fighter":
		_draw_fighter(body_color, shadow_color)
	elif unit_type == "helicopter":
		_draw_helicopter(body_color, shadow_color)
	else:
		_draw_vehicle(body_color, shadow_color, window_color)


func _draw_infantry(body_color: Color, shadow_color: Color) -> void:
	draw_rect(Rect2(-4, -7, 8, 9), body_color)
	draw_rect(Rect2(-3, -11, 6, 4), Color(0.60, 0.47, 0.34, 1))
	draw_rect(Rect2(-4, -12, 8, 2), shadow_color)
	draw_rect(Rect2(-3, 2, 2, 5), shadow_color)
	draw_rect(Rect2(1, 2, 2, 5), shadow_color)
	if unit_type == "bazooka_infantry":
		draw_line(Vector2(0, -5), Vector2(facing * 15, -10), Color(0.20, 0.23, 0.18, 1), 4.0)
		draw_line(Vector2(facing * 9, -10), Vector2(facing * 18, -10), Color(0.57, 0.49, 0.34, 1), 2.0)
	else:
		draw_line(Vector2(1, -4), Vector2(facing * 12, -7), Color(0.16, 0.19, 0.17, 1), 2.0)
		draw_line(Vector2(facing * 9, -7), Vector2(facing * 15, -7), shadow_color, 1.0)


func _draw_vehicle(body_color: Color, shadow_color: Color, window_color: Color) -> void:
	var width := 34.0
	var turret_height := 6.0
	match unit_type:
		"medium_tank":
			width = 43.0
			turret_height = 8.0
		"heavy_tank":
			width = 51.0
			turret_height = 10.0
		"spaag":
			width = 40.0
	draw_rect(Rect2(-width * 0.5, -4, width, 10), shadow_color)
	for wheel_x in range(-int(width * 0.5) + 4, int(width * 0.5), 7):
		draw_rect(Rect2(wheel_x, 4, 4, 3), Color(0.13, 0.15, 0.14, 1))
	draw_rect(Rect2(-width * 0.43, -8, width * 0.76, 7), body_color)
	if unit_type == "spaag":
		draw_rect(Rect2(-6, -14, 12, 6), body_color.lightened(0.12))
		draw_line(Vector2(0, -13), Vector2(facing * 18, -23), Color(0.18, 0.22, 0.17, 1), 2.0)
		draw_line(Vector2(2, -12), Vector2(facing * 19, -20), Color(0.18, 0.22, 0.17, 1), 2.0)
	else:
		draw_rect(Rect2(-width * 0.17, -8.0 - turret_height, width * 0.39, turret_height), body_color.lightened(0.12))
		draw_line(Vector2(width * 0.12, -10.0 - turret_height * 0.5), Vector2(facing * width * 0.56, -10.0 - turret_height * 0.5), Color(0.17, 0.20, 0.16, 1), 3.0)
	draw_rect(Rect2(-width * 0.5 + 3, -2, width - 6, 2), window_color.darkened(0.35))


func _draw_fighter(body_color: Color, shadow_color: Color) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	var outline := PackedVector2Array([
		Vector2(-25, 0), Vector2(-7, -4), Vector2(3, -18), Vector2(9, -18),
		Vector2(8, -5), Vector2(24, -2), Vector2(28, 0), Vector2(24, 3),
		Vector2(8, 5), Vector2(9, 18), Vector2(3, 18), Vector2(-7, 5)
	])
	draw_colored_polygon(outline, shadow_color)
	draw_rect(Rect2(-3, -3, 12, 6), body_color)
	draw_rect(Rect2(7, -2, 8, 4), Color(0.57, 0.72, 0.72, 1))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_helicopter(body_color: Color, shadow_color: Color) -> void:
	draw_rect(Rect2(-19, -7, 35, 12), shadow_color)
	draw_rect(Rect2(-16, -8, 27, 8), body_color)
	draw_rect(Rect2(4, -7, 8, 5), Color(0.57, 0.72, 0.72, 1))
	draw_line(Vector2(-17, -3), Vector2(-29, -8), shadow_color, 3.0)
	draw_rect(Rect2(-31, -9, 5, 4), body_color)
	var rotor_x := sin(Time.get_ticks_msec() * 0.025) * 30.0
	draw_line(Vector2(rotor_x - 8, -11), Vector2(rotor_x + 8, -11), Color(0.13, 0.16, 0.16, 1), 2.0)
	draw_line(Vector2(-9, 7), Vector2(11, 7), Color(0.12, 0.15, 0.15, 1), 2.0)
