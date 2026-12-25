extends Node2D

signal owner_changed(bunker: Node2D, previous: int, current: int)
signal garrison_changed(count: int)

const ART := preload("res://scripts/effects/art.gd")
@export var capture_radius: float = 64.0
@export var max_garrison: int = 3
@export var max_health: int = 180
@export var defense_per_soldier: float = 0.12
@export var base_income: float = 0.5
@export_enum("Bunker", "Outpost", "Barracks") var building_type: String = "Bunker"
const INFANTRY := ["m4_infantry", "bazooka_infantry"]

# 1 = player, -1 = enemy, 0 = neutral
var holder: int = 0
var garrison: int = 0
var hp: int
var destroyed_state: bool = false
var unit_layer: int = UnitData.UnitLayer.GROUND
var armor_type: int = UnitData.ArmorType.ARMORED_TANK
var unit_type: String = "bunker"
var team_id: int:
	get:
		return 0 if holder == 1 else 1 if holder == -1 else -1
var friendly: bool:
	get:
		return holder == 1


func _ready() -> void:
	add_to_group("bunkers")
	add_to_group("headquarters")
	hp = max_health


func reset() -> void:
	holder = 0
	garrison = 0
	hp = max_health
	destroyed_state = false
	garrison_changed.emit(garrison)
	queue_redraw()


func _process(delta: float) -> void:
	if destroyed_state:
		return
	for unit in get_tree().get_nodes_in_group("battle_units"):
		if unit.destroyed_state or not unit.unit_type in INFANTRY:
			continue
		if absf(unit.global_position.x - global_position.x) > capture_radius:
			continue
		var side := 1 if unit.friendly else -1
		if holder != side:
			var previous := holder
			holder = side
			garrison = 1
			owner_changed.emit(self, previous, holder)
			_consume_infantry(unit)
			garrison_changed.emit(garrison)
			queue_redraw()
			return
		if garrison < max_garrison:
			garrison += 1
			_consume_infantry(unit)
			garrison_changed.emit(garrison)
			queue_redraw()
		return


func _consume_infantry(unit: Node2D) -> void:
	unit.remove_from_group("battle_units")
	unit.queue_free()


func income_value() -> float:
	return base_income * float(maxi(garrison, 1))


func take_damage(amount: int, _killer_is_friendly: bool = false) -> bool:
	if destroyed_state or amount <= 0:
		return false
	var reduction := clampf(float(garrison) * defense_per_soldier, 0.0, 0.45)
	hp = maxi(0, hp - maxi(1, roundi(float(amount) * (1.0 - reduction))))
	if hp == 0:
		destroyed_state = true
		var previous := holder
		holder = 0
		garrison = 0
		owner_changed.emit(self, previous, holder)
		garrison_changed.emit(garrison)
	queue_redraw()
	return destroyed_state


static func color_for(side: int) -> Color:
	if side == 1:
		return Color(0.25, 0.55, 0.95, 1)
	if side == -1:
		return Color(0.88, 0.27, 0.22, 1)
	return Color(0.75, 0.75, 0.70, 1)


func _draw() -> void:
	match building_type:
		"Outpost":
			draw_rect(Rect2(-44, -48, 88, 48), Color(0.35, 0.38, 0.32, 1))
			draw_rect(Rect2(-30, -66, 60, 18), Color(0.25, 0.29, 0.25, 1))
			draw_rect(Rect2(-22, -38, 16, 16), Color(0.48, 0.61, 0.59, 1))
			draw_rect(Rect2(8, -38, 16, 16), Color(0.48, 0.61, 0.59, 1))
		"Barracks":
			draw_rect(Rect2(-58, -52, 116, 52), Color(0.30, 0.35, 0.28, 1))
			draw_rect(Rect2(-42, -72, 84, 20), Color(0.22, 0.27, 0.23, 1))
			for window_x in [-36, -10, 16]:
				draw_rect(Rect2(window_x, -40, 16, 14), Color(0.53, 0.65, 0.62, 1))
		_:
			ART.stand(self, "bunker", Vector2(0, 4))
	draw_line(Vector2(54, -94), Vector2(54, -148), Color(0.2, 0.17, 0.15, 1), 4.0)
	draw_rect(Rect2(56, -148, 36, 24), color_for(holder))
	draw_rect(Rect2(56, -148, 36, 24), Color(0.15, 0.12, 0.1, 1), false, 2.0)
	for index in range(max_garrison):
		var pip_color := color_for(holder) if index < garrison else Color(0.12, 0.14, 0.13, 0.9)
		draw_rect(Rect2(-20.0 + index * 16.0, -116, 12, 8), pip_color)
	draw_string(ThemeDB.fallback_font, Vector2(-20, -123), "%d/%d" % [garrison, max_garrison], HORIZONTAL_ALIGNMENT_CENTER, 42, 14, Color.WHITE)
	if hp < max_health:
		draw_rect(Rect2(-32, -105, 64, 5), Color(0.12, 0.13, 0.13, 0.9))
		draw_rect(Rect2(-31, -104, 62.0 * float(hp) / float(max_health), 3), Color(0.35, 0.85, 0.38, 1))
	if destroyed_state:
		draw_rect(Rect2(-42, -45, 84, 40), Color(0.14, 0.13, 0.12, 0.8))
