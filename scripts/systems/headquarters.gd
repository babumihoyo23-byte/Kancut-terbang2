extends Node2D

signal health_changed(team_id: int, health: int, max_health: int)
signal destroyed(team_id: int)
signal damaged(team_id: int, amount: int)

const PLAYER_TEAM := 0

@export var team_id: int = 0
@export var max_hp: int = 500
@export var heal_radius: float = 100.0
@export var heal_per_second: float = 12.0
@export var ammo_reload_per_second: float = 0.5
@export var label: String = "PLAYER HQ"

var hp: int
var destroyed_state: bool = false
var unit_layer: int = UnitData.UnitLayer.GROUND
var armor_type: int = UnitData.ArmorType.ARMORED_TANK
var unit_type: String = "headquarters"
var friendly: bool:
	get:
		return team_id == PLAYER_TEAM


func _ready() -> void:
	hp = max_hp
	add_to_group("headquarters")
	add_to_group("friendly_headquarters" if friendly else "enemy_headquarters")
	queue_redraw()
	health_changed.emit(team_id, hp, max_hp)


func take_damage(amount: int, _killer_is_friendly: bool = false) -> bool:
	if destroyed_state or amount <= 0:
		return false
	hp = maxi(0, hp - amount)
	health_changed.emit(team_id, hp, max_hp)
	damaged.emit(team_id, amount)
	if hp == 0:
		destroyed_state = true
		destroyed.emit(team_id)
	queue_redraw()
	return destroyed_state


func restore(amount: float) -> void:
	if destroyed_state or amount <= 0.0:
		return
	var old_hp := hp
	hp = mini(max_hp, hp + roundi(amount))
	if hp != old_hp:
		health_changed.emit(team_id, hp, max_hp)
		queue_redraw()


func reset_hq() -> void:
	hp = max_hp
	destroyed_state = false
	health_changed.emit(team_id, hp, max_hp)
	queue_redraw()


func _draw() -> void:
	var base := Color(0.30, 0.43, 0.28, 1) if friendly else Color(0.53, 0.33, 0.25, 1)
	var dark := base.darkened(0.35)
	draw_rect(Rect2(-78, -8, 156, 30), dark)
	draw_rect(Rect2(-64, -46, 54, 38), base)
	draw_rect(Rect2(2, -58, 50, 50), dark)
	draw_rect(Rect2(10, -52, 34, 34), base.lightened(0.10))
	draw_rect(Rect2(-50, -36, 22, 28), Color(0.60, 0.73, 0.70, 1))
	draw_rect(Rect2(19, -43, 14, 16), Color(0.60, 0.73, 0.70, 1))
	draw_rect(Rect2(-36, -76, 3, 32), Color(0.22, 0.22, 0.20, 1))
	draw_rect(Rect2(-33, -76, 22, 13), Color(0.78, 0.77, 0.57, 1) if friendly else Color(0.72, 0.40, 0.30, 1))
	var bar_width := 64.0 * float(hp) / maxf(float(max_hp), 1.0)
	draw_rect(Rect2(-32, -93, 64, 5), Color(0.12, 0.13, 0.13, 0.9))
	draw_rect(Rect2(-31, -92, bar_width, 3), Color(0.35, 0.85, 0.38, 1) if hp > max_hp * 0.3 else Color(0.88, 0.31, 0.23, 1))
	if destroyed_state:
		draw_rect(Rect2(-68, -50, 132, 44), Color(0.14, 0.13, 0.12, 0.82))
