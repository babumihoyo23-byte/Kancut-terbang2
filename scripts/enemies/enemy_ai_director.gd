extends Node

const UNIT_CATALOG := preload("res://scripts/systems/unit_catalog.gd")

@export var first_wave_delay: float = 3.0
@export var min_wave_interval: float = 4.0
@export var max_wave_interval: float = 7.0
@export var anti_air_alert_radius: float = 620.0
@export var pressure_income_bonus: float = 1.0

var active: bool = false
var economy: Node
var spawner: Node
var helicopter: Node2D
var _wave_timer: float = 0.0
var _wave_number: int = 0


func start() -> void:
	active = true
	_wave_timer = first_wave_delay
	_wave_number = 0


func stop() -> void:
	active = false


func reset() -> void:
	stop()
	_wave_number = 0
	_wave_timer = first_wave_delay


func _process(delta: float) -> void:
	if not active:
		return
	_wave_timer -= delta
	if _wave_timer > 0.0:
		return
	_wave_number += 1
	_wave_timer = randf_range(min_wave_interval, max_wave_interval)
	if _helicopter_is_pressuring_enemy():
		economy.add_funds(1, pressure_income_bonus)
		if spawner.request_spawn("spaag", 1):
			return
	_spawn_wave_unit()


func _helicopter_is_pressuring_enemy() -> bool:
	if not is_instance_valid(helicopter):
		return false
	for unit in get_tree().get_nodes_in_group("battle_units"):
		if unit.team_id == 1 and not unit.destroyed_state:
			if helicopter.global_position.distance_to(unit.global_position) <= anti_air_alert_radius:
				return true
	var enemy_hq := get_tree().get_first_node_in_group("enemy_headquarters")
	return enemy_hq != null and helicopter.global_position.distance_to(enemy_hq.global_position) <= anti_air_alert_radius


func _spawn_wave_unit() -> void:
	var affordable: Array[String] = []
	for unit_id in UNIT_CATALOG.UNITS:
		var data: UnitData = UNIT_CATALOG.get_unit(unit_id)
		if data != null and economy.can_afford(1, data.cost):
			if spawner.get_cooldown_remaining(unit_id, 1) <= 0.0:
				var mission_limit: int = spawner.get_mission_limit(unit_id)
				if mission_limit == 0 or spawner.get_mission_spawn_count(unit_id, 1) < mission_limit:
					affordable.append(unit_id)
	if affordable.is_empty():
		return

	var selected: String
	if _wave_number % 3 == 0 and UNIT_CATALOG.get_unit("spaag").cost <= economy.enemy_funds:
		selected = "spaag"
	else:
		selected = affordable[randi_range(0, affordable.size() - 1)]
	spawner.request_spawn(selected, 1)
