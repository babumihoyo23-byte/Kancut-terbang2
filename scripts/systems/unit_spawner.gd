extends Node

signal unit_spawned(unit: Node2D, team_id: int)
signal spawn_rejected(team_id: int, unit_id: String, reason: String)
signal spawn_cooldown_changed(team_id: int, unit_id: String, remaining: float)

const TEAM := preload("res://scripts/systems/economy.gd")
const UNIT_CATALOG := preload("res://scripts/systems/unit_catalog.gd")
const UNIT_SCENE := preload("res://scenes/vehicles/battle_unit.tscn")

@export var player_spawn_x: float = 420.0
@export var enemy_spawn_x: float = 3780.0
@export var ground_spawn_y: float = 650.0
@export var air_spawn_min_y: float = 230.0
@export var air_spawn_max_y: float = 500.0
@export var max_living_units_per_team: int = 16
@export var fighter_limit_per_mission: int = 2
@export var helicopter_limit_per_mission: int = 3

var economy: Node
var units_parent: Node2D
var _cooldowns: Dictionary = {}
var _spawned_per_mission: Dictionary = {}


func _process(delta: float) -> void:
	for key in _cooldowns.keys():
		var previous: float = float(_cooldowns[key])
		var remaining: float = maxf(0.0, previous - delta)
		_cooldowns[key] = remaining
		if previous > 0.0 and remaining == 0.0:
			var key_parts: PackedStringArray = key.split(":")
			spawn_cooldown_changed.emit(int(key_parts[0]), key_parts[1], 0.0)


func reset() -> void:
	_cooldowns.clear()
	_spawned_per_mission.clear()


func request_spawn(unit_id: String, team_id: int) -> bool:
	var data := UNIT_CATALOG.get_unit(unit_id)
	if data == null:
		spawn_rejected.emit(team_id, unit_id, "Unknown unit")
		return false
	var cooldown_key := "%d:%s" % [team_id, unit_id]
	if float(_cooldowns.get(cooldown_key, 0.0)) > 0.0:
		spawn_rejected.emit(team_id, unit_id, "Unit is rearming")
		return false
	if _living_count(team_id) >= max_living_units_per_team:
		spawn_rejected.emit(team_id, unit_id, "Field capacity reached")
		return false
	var mission_count_key := "%d:%s" % [team_id, unit_id]
	var count := int(_spawned_per_mission.get(mission_count_key, 0))
	var mission_limit := _mission_spawn_limit(unit_id, data)
	if mission_limit > 0 and count >= mission_limit:
		spawn_rejected.emit(team_id, unit_id, "Mission deployment limit reached")
		return false
	if not economy.spend(team_id, data.cost):
		spawn_rejected.emit(team_id, unit_id, "Not enough funds")
		return false

	var unit: Node2D = UNIT_SCENE.instantiate()
	unit.unit_id = unit_id
	unit.unit_data = data
	unit.team_id = team_id
	unit.global_position = _spawn_position(data, team_id)
	units_parent.add_child(unit)
	_cooldowns[cooldown_key] = data.spawn_cooldown
	_spawned_per_mission[mission_count_key] = count + 1
	spawn_cooldown_changed.emit(team_id, unit_id, data.spawn_cooldown)
	unit_spawned.emit(unit, team_id)
	return true


func get_cooldown_remaining(unit_id: String, team_id: int) -> float:
	return float(_cooldowns.get("%d:%s" % [team_id, unit_id], 0.0))


func get_mission_spawn_count(unit_id: String, team_id: int) -> int:
	return int(_spawned_per_mission.get("%d:%s" % [team_id, unit_id], 0))


func get_mission_limit(unit_id: String) -> int:
	var data := UNIT_CATALOG.get_unit(unit_id)
	return 0 if data == null else _mission_spawn_limit(unit_id, data)


func _mission_spawn_limit(unit_id: String, data: UnitData) -> int:
	match unit_id:
		"fighter":
			return fighter_limit_per_mission
		"helicopter":
			return helicopter_limit_per_mission
		_:
			return data.spawn_limit_per_mission


func _living_count(team_id: int) -> int:
	var count := 0
	for unit in get_tree().get_nodes_in_group("battle_units"):
		if unit.team_id == team_id and not unit.destroyed_state:
			count += 1
	return count


func _spawn_position(data: UnitData, team_id: int) -> Vector2:
	var x := player_spawn_x if team_id == TEAM.PLAYER_TEAM else enemy_spawn_x
	var y := ground_spawn_y
	if data.unit_layer == UnitData.UnitLayer.AIR:
		y = randf_range(air_spawn_min_y, air_spawn_max_y)
		x += 60.0 if team_id == TEAM.PLAYER_TEAM else -60.0
	return Vector2(x, y)
