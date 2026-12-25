extends Node2D

signal state_changed(previous: State, current: State)
signal destroyed(unit: Node2D, killer_is_friendly: bool)

enum State { MOVE, ATTACK, DIE }

const UNIT_CATALOG := preload("res://scripts/systems/unit_catalog.gd")
const PLAYER_TEAM := 0

@export var unit_id: String = "m4_infantry"
@export var unit_data: UnitData
@export var team_id: int = 0
@export var detection_multiplier: float = 2.5
@export var hq_attack_range_multiplier: float = 0.9

var health: int
var state: State = State.MOVE
var destroyed_state: bool = false
var facing: float = 1.0
var patrol_phase: float = 0.0
var fire_timer: float = 0.0

var unit_type: String:
	get:
		return unit_id
	set(value):
		unit_id = value

var friendly: bool:
	get:
		return team_id == PLAYER_TEAM

var max_health: int:
	get:
		return unit_data.max_hp if unit_data != null else 1

var unit_layer: int:
	get:
		return unit_data.unit_layer if unit_data != null else UnitData.UnitLayer.GROUND


func _ready() -> void:
	if unit_data == null:
		unit_data = UNIT_CATALOG.get_unit(unit_id)
	if unit_data == null:
		push_error("BattleUnit has no UnitData for '%s'." % unit_id)
		queue_free()
		return
	health = unit_data.max_hp
	facing = 1.0 if friendly else -1.0
	add_to_group("battle_units")
	queue_redraw()


func _process(delta: float) -> void:
	if state == State.DIE:
		return
	fire_timer = maxf(0.0, fire_timer - delta)
	var target := _find_target()
	if target == null:
		_set_state(State.MOVE)
		_move_forward(delta)
		return

	var offset: Vector2 = target.global_position - global_position
	var distance := offset.length()
	facing = signf(offset.x) if absf(offset.x) > 0.1 else facing
	var target_range := unit_data.attack_range
	if target.is_in_group("headquarters"):
		target_range *= hq_attack_range_multiplier
	if distance <= target_range:
		_set_state(State.ATTACK)
		_attack(target, delta)
	else:
		_set_state(State.MOVE)
		_move_toward_target(target, offset, delta)
	queue_redraw()


func _find_target() -> Node2D:
	var best: Node2D
	var best_distance := unit_data.attack_range * detection_multiplier
	var candidates := get_tree().get_nodes_in_group("battle_units")
	candidates.append_array(get_tree().get_nodes_in_group("headquarters"))
	for candidate in candidates:
		if candidate == self or candidate.team_id == team_id or candidate.destroyed_state:
			continue
		var layer: int = candidate.unit_layer
		if layer == UnitData.UnitLayer.GROUND and not unit_data.can_target_ground:
			continue
		if layer == UnitData.UnitLayer.AIR and not unit_data.can_target_air:
			continue
		var distance: float = global_position.distance_to(candidate.global_position)
		if distance < best_distance:
			best = candidate
			best_distance = distance
	return best


func _move_forward(delta: float) -> void:
	var direction := 1.0 if friendly else -1.0
	global_position.x = clampf(global_position.x + direction * unit_data.move_speed * delta, 40.0, 4160.0)
	facing = direction
	_animate_air_layer(delta)


func _move_toward_target(target: Node2D, offset: Vector2, delta: float) -> void:
	var distance := offset.length()
	if unit_data.unit_layer == UnitData.UnitLayer.AIR:
		var desired := target.global_position + Vector2(-facing * unit_data.attack_range * 0.55, -22.0)
		global_position = global_position.move_toward(desired, unit_data.move_speed * delta)
	else:
		var stop_distance := unit_data.attack_range * 0.75
		if distance > stop_distance:
			global_position.x += facing * unit_data.move_speed * delta
			global_position.y = 650.0
	_animate_air_layer(delta)


func _animate_air_layer(delta: float) -> void:
	if unit_data.unit_layer != UnitData.UnitLayer.AIR:
		return
	patrol_phase += delta * 0.8
	global_position.y = clampf(global_position.y + sin(patrol_phase) * 8.0 * delta, 210.0, 500.0)


func _attack(target: Node2D, _delta: float) -> void:
	if fire_timer > 0.0:
		return
	fire_timer = unit_data.attack_cooldown
	var mission := get_tree().get_first_node_in_group("mission_controller")
	if mission != null:
		mission.spawn_unit_projectile(self, target, unit_data.attack_damage, friendly, unit_data.projectile_speed)


func _set_state(value: State) -> void:
	if state == value:
		return
	var previous := state
	state = value
	state_changed.emit(previous, state)


func take_damage(amount: int, killer_is_friendly: bool = false) -> bool:
	if destroyed_state or amount <= 0:
		return false
	health = maxi(0, health - amount)
	if health == 0:
		destroyed_state = true
		remove_from_group("battle_units")
		_set_state(State.DIE)
		destroyed.emit(self, killer_is_friendly)
		var fade := create_tween()
		fade.tween_interval(1.8)
		fade.tween_callback(queue_free)
		return true
	queue_redraw()
	return false


func _draw() -> void:
	var base_color := Color(0.29, 0.43, 0.25, 1) if friendly else Color(0.57, 0.31, 0.23, 1)
	var dark_color := base_color.darkened(0.33)
	draw_rect(Rect2(-12, -27, 24, 4), Color(0.12, 0.13, 0.13, 0.9))
	draw_rect(Rect2(-11, -26, 22.0 * float(health) / maxf(float(max_health), 1.0), 2), Color(0.38, 0.84, 0.42, 1))
	if state == State.DIE:
		draw_rect(Rect2(-12, -3, 24, 6), Color(0.20, 0.19, 0.17, 1))
		draw_rect(Rect2(-5, -6, 10, 3), Color(0.36, 0.27, 0.20, 0.9))
		return

	if unit_id == "m4_infantry" or unit_id == "bazooka_infantry":
		_draw_infantry(base_color, dark_color)
	elif unit_id == "fighter":
		_draw_fighter(base_color, dark_color)
	elif unit_id == "helicopter":
		_draw_helicopter(base_color, dark_color)
	else:
		_draw_vehicle(base_color, dark_color)


func _draw_infantry(base_color: Color, dark_color: Color) -> void:
	draw_rect(Rect2(-4, -7, 8, 9), base_color)
	draw_rect(Rect2(-3, -11, 6, 4), Color(0.60, 0.47, 0.34, 1))
	draw_rect(Rect2(-4, -12, 8, 2), dark_color)
	draw_rect(Rect2(-3, 2, 2, 5), dark_color)
	draw_rect(Rect2(1, 2, 2, 5), dark_color)
	if unit_id == "bazooka_infantry":
		draw_line(Vector2(0, -5), Vector2(facing * 15, -10), Color(0.20, 0.23, 0.18, 1), 4.0)
		draw_line(Vector2(facing * 9, -10), Vector2(facing * 18, -10), Color(0.57, 0.49, 0.34, 1), 2.0)
	else:
		draw_line(Vector2(1, -4), Vector2(facing * 12, -7), Color(0.16, 0.19, 0.17, 1), 2.0)
		draw_line(Vector2(facing * 9, -7), Vector2(facing * 15, -7), dark_color, 1.0)


func _draw_vehicle(base_color: Color, dark_color: Color) -> void:
	var width := 34.0
	var turret_height := 6.0
	match unit_id:
		"medium_tank":
			width = 43.0
			turret_height = 8.0
		"heavy_tank":
			width = 51.0
			turret_height = 10.0
		"spaag":
			width = 40.0
	draw_rect(Rect2(-width * 0.5, -4, width, 10), dark_color)
	for wheel_x in range(-int(width * 0.5) + 4, int(width * 0.5), 7):
		draw_rect(Rect2(wheel_x, 4, 4, 3), Color(0.13, 0.15, 0.14, 1))
	draw_rect(Rect2(-width * 0.43, -8, width * 0.76, 7), base_color)
	if unit_id == "spaag":
		draw_rect(Rect2(-6, -14, 12, 6), base_color.lightened(0.12))
		draw_line(Vector2(0, -13), Vector2(facing * 18, -23), Color(0.18, 0.22, 0.17, 1), 2.0)
		draw_line(Vector2(2, -12), Vector2(facing * 19, -20), Color(0.18, 0.22, 0.17, 1), 2.0)
	else:
		draw_rect(Rect2(-width * 0.17, -8.0 - turret_height, width * 0.39, turret_height), base_color.lightened(0.12))
		draw_line(Vector2(width * 0.12, -10.0 - turret_height * 0.5), Vector2(facing * width * 0.56, -10.0 - turret_height * 0.5), Color(0.17, 0.20, 0.16, 1), 3.0)
	draw_rect(Rect2(-width * 0.5 + 3, -2, width - 6, 2), Color(0.42, 0.55, 0.53, 1))


func _draw_fighter(base_color: Color, dark_color: Color) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-25, 0), Vector2(-7, -4), Vector2(3, -18), Vector2(9, -18),
		Vector2(8, -5), Vector2(24, -2), Vector2(28, 0), Vector2(24, 3),
		Vector2(8, 5), Vector2(9, 18), Vector2(3, 18), Vector2(-7, 5)
	]), dark_color)
	draw_rect(Rect2(-3, -3, 12, 6), base_color)
	draw_rect(Rect2(7, -2, 8, 4), Color(0.57, 0.72, 0.72, 1))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_helicopter(base_color: Color, dark_color: Color) -> void:
	draw_rect(Rect2(-19, -7, 35, 12), dark_color)
	draw_rect(Rect2(-16, -8, 27, 8), base_color)
	draw_rect(Rect2(4, -7, 8, 5), Color(0.57, 0.72, 0.72, 1))
	draw_line(Vector2(-17, -3), Vector2(-29, -8), dark_color, 3.0)
	draw_rect(Rect2(-31, -9, 5, 4), base_color)
	draw_line(Vector2(-9, -11), Vector2(9, -11), Color(0.13, 0.16, 0.16, 1), 2.0)
	draw_line(Vector2(-9, 7), Vector2(11, 7), Color(0.12, 0.15, 0.15, 1), 2.0)
