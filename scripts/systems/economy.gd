extends Node

signal funds_changed(team_id: int, funds: float)
signal income_paid(team_id: int, amount: float)
signal bounty_paid(team_id: int, unit_name: String, amount: float)

@export var player_starting_funds: float = 5.0
@export var enemy_starting_funds: float = 22.0
@export var player_income_per_second: float = 0.5
@export var enemy_income_per_second: float = 0.65
@export var income_interval: float = 1.0

const PLAYER_TEAM := 0
const ENEMY_TEAM := 1

var _funds := {PLAYER_TEAM: 0.0, ENEMY_TEAM: 0.0}
var _income_timer: float = 0.0


func _ready() -> void:
	reset()


func _process(delta: float) -> void:
	_income_timer -= delta
	if _income_timer > 0.0:
		return
	_income_timer = income_interval
	add_funds(PLAYER_TEAM, player_income_per_second, true)
	add_funds(ENEMY_TEAM, enemy_income_per_second, true)


func reset() -> void:
	_funds[PLAYER_TEAM] = player_starting_funds
	_funds[ENEMY_TEAM] = enemy_starting_funds
	_income_timer = income_interval
	funds_changed.emit(PLAYER_TEAM, player_funds)
	funds_changed.emit(ENEMY_TEAM, enemy_funds)


var player_funds: float:
	get:
		return get_funds(PLAYER_TEAM)


var enemy_funds: float:
	get:
		return get_funds(ENEMY_TEAM)


func get_funds(team_id: int) -> float:
	return float(_funds.get(team_id, 0.0))


func can_afford(team_id: int, amount: float) -> bool:
	return get_funds(team_id) + 0.0001 >= amount


func spend(team_id: int, amount: float) -> bool:
	if amount < 0.0 or not can_afford(team_id, amount):
		return false
	_funds[team_id] = snappedf(get_funds(team_id) - amount, 0.01)
	funds_changed.emit(team_id, get_funds(team_id))
	return true


func add_funds(team_id: int, amount: float, is_income: bool = false) -> void:
	if amount <= 0.0:
		return
	_funds[team_id] = get_funds(team_id) + amount
	funds_changed.emit(team_id, get_funds(team_id))
	if is_income:
		income_paid.emit(team_id, amount)


func award_bounty(team_id: int, unit_name: String, amount: float) -> void:
	add_funds(team_id, amount)
	bounty_paid.emit(team_id, unit_name, amount)
