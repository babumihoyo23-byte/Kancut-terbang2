extends Node2D

signal destroyed(unit: Node2D, killer_is_friendly: bool)

const ART := preload("res://scripts/effects/art.gd")
const UNIT_CATALOG := preload("res://scripts/systems/unit_catalog.gd")

@export var unit_type: String = "m4_infantry"
@export var friendly: bool = true
@export var unit_data: Resource

enum State { MOVE, ATTACK, DIE }

var health: int = 1
var max_health: int = 1
var damage: int = 1
var attack_range: float = 1.0
var detection_range: float = 1.0
var attack_cooldown: float = 1.0
var movement_speed: float = 1.0
var airborne: bool = false
var facing: float = 1.0
var destroyed_state: bool = false
var fire_timer: float = 0.0
var patrol_origin_x: float
var patrol_direction: float = 1.0
var wave_phase: float = 0.0
var last_hit_friendly: bool = false
var blast: float = 0.0
var state: State = State.MOVE
var armor_type: int:
	get:
		return int(unit_data.get("armor_type")) if unit_data != null else UnitData.ArmorType.LIGHT_INFANTRY
var unit_layer: int:
	get:
		return int(unit_data.get("unit_layer")) if unit_data != null else UnitData.UnitLayer.GROUND
var team_id: int:
	get:
		return 0 if friendly else 1


func _ready() -> void:
	if unit_data == null:
		unit_data = UNIT_CATALOG.get_unit(unit_type)
	if unit_data == null:
		push_error("Missing UnitData for %s" % unit_type)
		queue_free()
		return
	max_health = int(unit_data.get("max_hp"))
	health = max_health
	damage = int(unit_data.get("attack_damage"))
	attack_range = float(unit_data.get("attack_range"))
	detection_range = attack_range * 2.5
	attack_cooldown = float(unit_data.get("attack_cooldown"))
	movement_speed = float(unit_data.get("move_speed"))
	airborne = int(unit_data.get("unit_layer")) == UnitData.UnitLayer.AIR
	patrol_origin_x = global_position.x
	wave_phase = randf() * TAU
	facing = 1.0 if friendly else -1.0
	add_to_group("battle_units")
	queue_redraw()


func _process(delta: float) -> void:
	if destroyed_state or state == State.DIE:
		return
	fire_timer = maxf(0.0, fire_timer - delta)
	var target := _find_target()
	# Ground troops keep marching instead of chasing aircraft they cannot reach yet.
	if target != null and not airborne and target.unit_layer == UnitData.UnitLayer.AIR and unit_type != "spaag" and global_position.distance_to(target.global_position) > attack_range:
		target = null
	if target == null:
		_set_state(State.MOVE)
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
		_set_state(State.ATTACK)
		fire_timer = attack_cooldown
		var mission := get_tree().get_first_node_in_group("mission_controller")
		if mission != null:
			var weapon_type := "bullet" if unit_type == "m4_infantry" else "missile" if unit_type == "bazooka_infantry" else "unit"
			mission.spawn_unit_projectile(self, target, damage, friendly, float(unit_data.get("projectile_speed")), weapon_type)
	else:
		_set_state(State.MOVE)
	queue_redraw()


func _find_target() -> Node2D:
	var best: Node2D
	var best_distance := detection_range
	var candidates := get_tree().get_nodes_in_group("battle_units")
	candidates.append_array(get_tree().get_nodes_in_group("headquarters"))
	for candidate in candidates:
		if candidate == self or candidate.destroyed_state or candidate.team_id == team_id:
			continue
		if candidate.is_in_group("bunkers") and unit_type in ["m4_infantry", "bazooka_infantry"] and candidate.garrison < candidate.max_garrison:
			continue
		var layer: int = candidate.unit_layer
		if layer == UnitData.UnitLayer.GROUND and not bool(unit_data.get("can_target_ground")):
			continue
		if layer == UnitData.UnitLayer.AIR and not bool(unit_data.get("can_target_air")):
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance < best_distance:
			best = candidate
			best_distance = distance
	return best


func _set_state(next_state: State) -> void:
	if state == next_state:
		return
	state = next_state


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
	if destroyed_state or amount <= 0:
		return false
	last_hit_friendly = killer_is_friendly
	health = maxi(0, health - amount)
	if health == 0:
		destroyed_state = true
		state = State.DIE
		remove_from_group("battle_units")
		destroyed.emit(self, killer_is_friendly)
		queue_redraw()
		var fade := create_tween()
		fade.tween_method(_set_blast, 0.0, 1.0, 0.6)
		fade.tween_interval(1.4)
		fade.tween_callback(queue_free)
		return true
	queue_redraw()
	return false


func _set_blast(value: float) -> void:
	blast = value
	queue_redraw()


func _draw() -> void:
	var side := "blue" if friendly else "red"
	# Ground units stand 12 px below their position, on the desert floor.
	var feet := Vector2(0, 26) if airborne else Vector2(0, 12)
	if destroyed_state:
		if blast < 1.0:
			var radius := 14.0 + 30.0 * blast
			draw_circle(Vector2.ZERO, radius, Color(1.0, 0.62, 0.20, 1.0 - blast))
			draw_circle(Vector2(6, -8), radius * 0.6, Color(1.0, 0.93, 0.66, 1.0 - blast))
		draw_rect(Rect2(-22, 4, 44, 8), Color(0.22, 0.18, 0.15, 1))
		draw_rect(Rect2(-12, -3, 20, 7), Color(0.36, 0.27, 0.20, 1))
		return

	var infantry := unit_type == "m4_infantry" or unit_type == "bazooka_infantry"
	var sprite := "%s_%s" % [unit_type, side]
	if infantry:
		sprite += "_%d" % (int(Time.get_ticks_msec() / 220.0) % 2)
	ART.stand(self, sprite, feet, facing)
	var height := ART.texture(sprite).get_height() * ART.SCALE
	var top := feet.y - height
	if unit_type == "helicopter":
		var blade := 16.0 + 74.0 * absf(cos(Time.get_ticks_msec() * 0.02))
		draw_line(Vector2(facing * 16 - blade, top + 3), Vector2(facing * 16 + blade, top + 3), Color(0.13, 0.11, 0.11, 1), 3.0)
		if friendly:
			draw_string(ThemeDB.fallback_font, Vector2(-30, top - 8), "-ALLY-", HORIZONTAL_ALIGNMENT_CENTER, 60, 18, Color.WHITE)
	if health < max_health:
		draw_rect(Rect2(-20, feet.y + 4, 40, 5), Color(0.75, 0.18, 0.15, 1))
		draw_rect(Rect2(-20, feet.y + 4, 40.0 * float(health) / maxf(float(max_health), 1.0), 5), Color(0.30, 0.62, 0.95, 1))
