extends Node2D

const UNIT_CATALOG := preload("res://scripts/systems/unit_catalog.gd")

var target: Node2D
var attacker_team: int = 0
var attacker_is_friendly: bool = true
var damage: int = 1
var projectile_color: Color = Color(1.0, 0.88, 0.52, 1)
var speed: float = 470.0
var life: float = 3.0
var weapon_type: String = "unit"
var free_flight: bool = false
var direction: Vector2 = Vector2.RIGHT


func launch(origin: Vector2, flight_direction: Vector2, kind: String, amount: int, projectile_speed: float, team: int) -> void:
	global_position = origin
	direction = flight_direction.normalized()
	weapon_type = kind
	damage = amount
	speed = projectile_speed
	attacker_team = team
	attacker_is_friendly = team == 0
	free_flight = true
	life = 2.5 if kind == "bullet" else 4.0


func _process(delta: float) -> void:
	life -= delta
	if free_flight:
		_process_free_flight(delta)
		return
	if life <= 0.0 or not is_instance_valid(target) or target.destroyed_state:
		queue_free()
		return
	var offset := target.global_position - global_position
	if offset.length() <= speed * delta + 8.0:
		_apply_hit(target)
		queue_free()
		return
	global_position += offset.normalized() * speed * delta
	queue_redraw()


func _process_free_flight(delta: float) -> void:
	if life <= 0.0:
		queue_free()
		return
	global_position += direction * speed * delta
	var candidates := get_tree().get_nodes_in_group("battle_units")
	candidates.append_array(get_tree().get_nodes_in_group("headquarters"))
	for candidate in candidates:
		if candidate == null or not is_instance_valid(candidate) or candidate.destroyed_state:
			continue
		if candidate.team_id == attacker_team:
			continue
		var hit_radius := 44.0 if candidate.is_in_group("headquarters") else 36.0 if weapon_type == "missile" else 23.0
		if global_position.distance_to(candidate.global_position) <= hit_radius:
			_apply_hit(candidate)
			queue_free()
			return
	queue_redraw()


func _apply_hit(victim: Node2D) -> void:
	var multiplier := 1.0
	var armor: int = int(victim.get("armor_type"))
	if weapon_type == "bullet" and armor == UnitData.ArmorType.ARMORED_TANK:
		multiplier = 0.12
	elif weapon_type == "missile":
		multiplier = 1.25 if armor == UnitData.ArmorType.ARMORED_TANK else 0.65
	var final_damage := maxi(1, roundi(float(damage) * multiplier))
	var destroyed: bool = victim.take_damage(final_damage, attacker_is_friendly)
	var mission := get_tree().get_first_node_in_group("mission_controller")
	if mission != null and destroyed and is_instance_valid(mission.camera):
		mission.camera.add_shake(0.22)
	var victim_type := str(victim.get("unit_type"))
	if destroyed and UNIT_CATALOG.UNITS.has(victim_type):
		if mission != null:
			mission.award_unit_bounty(victim_type, attacker_is_friendly)


func _draw() -> void:
	if weapon_type == "missile":
		draw_line(Vector2(-10, 0), Vector2(5, 0), Color(0.88, 0.36, 0.20, 1), 4.0)
		draw_rect(Rect2(-5, -2, 12, 4), Color(0.83, 0.79, 0.61, 1))
	else:
		draw_line(Vector2(-9, 0), Vector2(2, 0), projectile_color, 2.0)
		draw_rect(Rect2(-1, -1, 3, 3), Color.WHITE)
