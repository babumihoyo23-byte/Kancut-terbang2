extends CharacterBody2D

signal health_changed(value: int)
signal passengers_changed(count: int)
signal flight_state_changed(state: FlightState)
signal ammo_changed(current: int, capacity: int)
signal projectile_requested(origin: Vector2, target: Node2D, damage: int, is_secondary: bool)
signal respawn_timer_changed(seconds_remaining: float)

enum FlightState { FLYING, LANDED, RESPAWNING }

const PLAYER_TEAM := 0

@export_group("Flight")
@export var max_health: int = 100
@export var max_passengers: int = 4
@export var acceleration: float = 220.0
@export var max_speed: float = 125.0
@export var braking: float = 180.0
@export var world_left: float = 0.0
@export var world_right: float = 4200.0
@export var ceiling_height: float = 42.0
@export var landing_floor_y: float = 638.0
@export var takeoff_speed: float = 95.0
@export var pitch_limit_degrees: float = 13.0
@export var pitch_smoothing: float = 5.0
@export var facing_deadzone: float = 9.0
@export_group("Weapons")
@export var primary_damage: int = 18
@export var primary_range: float = 560.0
@export var primary_fire_interval: float = 0.24
@export var primary_heat_per_shot: float = 0.19
@export var primary_cool_per_second: float = 0.38
@export var primary_overheat_lock_seconds: float = 1.25
@export var secondary_damage: int = 70
@export var secondary_capacity: int = 4
@export var secondary_reload_seconds: float = 2.5
@export var respawn_delay: float = 8.0
@export_group("Headquarters")
@export var hq_heal_per_second: float = 8.0
@export var hq_distance: float = 115.0

var health: int
var passengers: Array[Node] = []
var joystick: Vector2 = Vector2.ZERO
var flight_state: FlightState = FlightState.FLYING
var friendly: bool = true
var team_id: int = PLAYER_TEAM
var destroyed_state: bool = false
var unit_layer: int = UnitData.UnitLayer.AIR
var unit_type: String = "player_helicopter"
var facing: float = 1.0
var primary_held: bool = false
var primary_heat: float = 0.0
var secondary_ammo: int
var secondary_reload_timer: float = 0.0
var respawn_timer: float = 0.0
var _fire_timer: float = 0.0
var _hq_repair_timer: float = 0.0
var _rotor_phase: float = 0.0

@onready var visual: Node2D = $Visual
@onready var rotor: Line2D = $Visual/Rotor


func _ready() -> void:
	health = max_health
	secondary_ammo = secondary_capacity
	add_to_group("battle_units")
	health_changed.emit(health)
	passengers_changed.emit(0)
	ammo_changed.emit(secondary_ammo, secondary_capacity)


func _process(delta: float) -> void:
	if flight_state == FlightState.RESPAWNING:
		respawn_timer = maxf(0.0, respawn_timer - delta)
		respawn_timer_changed.emit(respawn_timer)
		if respawn_timer <= 0.0:
			_respawn_at_hq()
		return

	_fire_timer = maxf(0.0, _fire_timer - delta)
	if primary_locked:
		primary_heat = maxf(0.0, primary_heat - primary_cool_per_second * delta)
		if primary_heat < 0.45:
			_set_primary_locked(false)
	elif primary_held:
		_try_primary_fire()
	else:
		primary_heat = maxf(0.0, primary_heat - primary_cool_per_second * delta)

	if flight_state == FlightState.LANDED and _is_at_player_hq():
		_repair_and_reload(delta)


func _physics_process(delta: float) -> void:
	if flight_state == FlightState.RESPAWNING:
		return
	var input := joystick
	input.x = clampf(input.x + Input.get_axis("ui_left", "ui_right"), -1.0, 1.0)
	input.y = clampf(input.y + Input.get_axis("ui_up", "ui_down"), -1.0, 1.0)
	if input.length() > 1.0:
		input = input.normalized()

	if flight_state == FlightState.LANDED:
		velocity.x = move_toward(velocity.x, 0.0, braking * delta)
		velocity.y = 0.0
		if input.y < -0.35:
			_set_flight_state(FlightState.FLYING)
			velocity.y = -takeoff_speed
		else:
			move_and_slide()
			rotation = lerp_angle(rotation, 0.0, 1.0 - exp(-delta * pitch_smoothing))
			_update_visual_orientation(delta, Vector2.ZERO)
			return

	var target_velocity := input * max_speed
	velocity = velocity.move_toward(
		target_velocity,
		(acceleration if input.length_squared() > 0.001 else braking) * delta
	)
	move_and_slide()

	if input.x > 0.12 or (absf(input.x) <= 0.12 and velocity.x > facing_deadzone):
		facing = 1.0
	elif input.x < -0.12 or (absf(input.x) <= 0.12 and velocity.x < -facing_deadzone):
		facing = -1.0

	global_position.x = clampf(global_position.x, world_left + 40.0, world_right - 40.0)
	if global_position.y <= ceiling_height:
		global_position.y = ceiling_height
		velocity.y = maxf(velocity.y, 0.0)
	global_position.y = minf(global_position.y, landing_floor_y)

	_update_visual_orientation(delta, input)
	_rotor_phase += delta * (24.0 + absf(velocity.x) * 0.08)
	rotor.rotation = sin(_rotor_phase) * 0.9
	if is_on_floor() and velocity.y >= 0.0:
		_land()


func _update_visual_orientation(delta: float, input: Vector2) -> void:
	var forward_pitch := absf(velocity.x) / maxf(max_speed, 1.0) * 0.08
	var dive_pitch := maxf(velocity.y / maxf(max_speed, 1.0), 0.0) * 0.12
	if absf(input.x) < 0.05 and absf(input.y) < 0.05 and velocity.length() < 4.0:
		forward_pitch = 0.0
		dive_pitch = 0.0
	var target_pitch := clampf(forward_pitch + dive_pitch, 0.0, deg_to_rad(pitch_limit_degrees))
	var signed_pitch := 0.0 if flight_state == FlightState.LANDED else target_pitch * facing
	visual.rotation = lerp_angle(visual.rotation, signed_pitch, 1.0 - exp(-delta * pitch_smoothing))
	visual.scale.x = facing


func _land() -> void:
	velocity = Vector2.ZERO
	_set_flight_state(FlightState.LANDED)
	visual.rotation = 0.0


func _set_flight_state(value: FlightState) -> void:
	if flight_state == value:
		return
	flight_state = value
	flight_state_changed.emit(flight_state)


func set_joystick_input(value: Vector2) -> void:
	joystick = value.limit_length(1.0)


func set_primary_held(value: bool) -> void:
	primary_held = value


func try_secondary_fire() -> bool:
	if flight_state != FlightState.FLYING or secondary_ammo <= 0 or secondary_reload_timer > 0.0:
		return false
	var target := _find_weapon_target()
	if target == null:
		return false
	secondary_ammo -= 1
	secondary_reload_timer = secondary_reload_seconds
	ammo_changed.emit(secondary_ammo, secondary_capacity)
	projectile_requested.emit(_muzzle_position(), target, secondary_damage, true)
	return true


func _try_primary_fire() -> void:
	if flight_state != FlightState.FLYING or primary_locked or _fire_timer > 0.0 or primary_heat >= 1.0:
		return
	var target := _find_weapon_target()
	if target == null:
		return
	_fire_timer = primary_fire_interval
	primary_heat = minf(1.0, primary_heat + primary_heat_per_shot)
	if primary_heat >= 1.0:
		_set_primary_locked(true)
	projectile_requested.emit(_muzzle_position(), target, primary_damage, false)


func _find_weapon_target() -> Node2D:
	var aim := Vector2(facing, clampf(velocity.y / maxf(max_speed, 1.0), -0.65, 0.65)).normalized()
	var best: Node2D
	var best_distance := primary_range
	var candidates := get_tree().get_nodes_in_group("battle_units")
	candidates.append_array(get_tree().get_nodes_in_group("headquarters"))
	for candidate in candidates:
		if candidate == self or candidate.friendly or candidate.destroyed_state:
			continue
		var offset: Vector2 = candidate.global_position - _muzzle_position()
		var distance := offset.length()
		if distance >= best_distance or distance <= 0.001:
			continue
		if aim.dot(offset / distance) < 0.12:
			continue
		best = candidate
		best_distance = distance
	return best


func _muzzle_position() -> Vector2:
	var local_muzzle := Vector2(facing * 34.0, -5.0)
	return global_position + local_muzzle.rotated(visual.rotation)


func _set_primary_locked(value: bool) -> void:
	if primary_locked == value:
		return
	primary_locked = value
	if primary_locked:
		primary_locked_changed.emit(true)


signal primary_locked_changed(locked: bool)
var primary_locked: bool = false


func _is_at_player_hq() -> bool:
	var hq := get_tree().get_first_node_in_group("friendly_headquarters")
	return hq != null and not hq.destroyed_state and global_position.distance_to(hq.global_position) <= hq_distance


func _repair_and_reload(delta: float) -> void:
	if health < max_health:
		_hq_repair_timer += delta
		if _hq_repair_timer >= 1.0:
			_hq_repair_timer = 0.0
			health = mini(max_health, health + ceili(hq_heal_per_second))
			health_changed.emit(health)
	if secondary_ammo < secondary_capacity:
		secondary_reload_timer += delta
		if secondary_reload_timer >= secondary_reload_seconds:
			secondary_reload_timer = 0.0
			secondary_ammo += 1
			ammo_changed.emit(secondary_ammo, secondary_capacity)


func can_add_passenger() -> bool:
	return passengers.size() < max_passengers


func add_passenger(soldier: Node) -> bool:
	if not can_add_passenger():
		return false
	passengers.append(soldier)
	passengers_changed.emit(passengers.size())
	return true


func unload_one() -> Node:
	if passengers.is_empty():
		return null
	var soldier: Node = passengers.pop_back()
	passengers_changed.emit(passengers.size())
	return soldier


func take_damage(amount: int, _killer_is_friendly: bool = false) -> bool:
	if destroyed_state or amount <= 0:
		return false
	health = maxi(0, health - amount)
	health_changed.emit(health)
	if health == 0:
		_begin_respawn()
		return true
	return false


func _begin_respawn() -> void:
	destroyed_state = true
	remove_from_group("battle_units")
	primary_held = false
	visible = false
	velocity = Vector2.ZERO
	respawn_timer = respawn_delay
	_set_flight_state(FlightState.RESPAWNING)


func _respawn_at_hq() -> void:
	var hq := get_tree().get_first_node_in_group("friendly_headquarters")
	global_position = hq.global_position + Vector2(0.0, -70.0) if hq != null else Vector2(180.0, 360.0)
	health = max_health
	destroyed_state = false
	visible = true
	velocity = Vector2.ZERO
	visual.rotation = 0.0
	secondary_ammo = secondary_capacity
	primary_heat = 0.0
	_set_flight_state(FlightState.FLYING)
	add_to_group("battle_units")
	health_changed.emit(health)
	ammo_changed.emit(secondary_ammo, secondary_capacity)
