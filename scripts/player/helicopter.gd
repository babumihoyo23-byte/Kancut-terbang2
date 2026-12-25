extends CharacterBody2D

signal health_changed(value: int)
signal passengers_changed(count: int)
signal landed_changed(is_landed: bool)
signal weapon_fired(origin: Vector2, direction: Vector2, weapon_type: String, damage: int)
signal respawned

enum FlightState { FLYING, LANDED, RESPAWNING }

@export_group("Flight")
@export var max_health: int = 100
@export var max_passengers: int = 4
@export var acceleration: float = 220.0
@export var max_speed: float = 125.0
@export var braking: float = 180.0
@export var world_left: float = 0.0
@export var world_right: float = 4200.0
@export var ceiling_y: float = 110.0
@export var landing_y: float = 610.0
@export var takeoff_speed: float = 95.0
@export var tilt_degrees: float = 18.0
@export var tilt_smoothing: float = 6.0
@export var facing_deadzone: float = 8.0
@export_group("Weapons")
@export var primary_damage: int = 28
@export var primary_fire_interval: float = 0.16
@export var primary_projectile_speed: float = 680.0
@export var missile_damage: int = 115
@export var max_missiles: int = 4
@export var missile_reload_seconds: float = 2.4
@export var respawn_delay: float = 8.0
@export_group("Service")
@export var service_radius: float = 115.0
@export var repair_per_second: float = 12.0

var health: int
var ammo: int
var facing: float = 1.0
var passengers: Array[Node] = []
var joystick: Vector2 = Vector2.ZERO
var rotor_phase: float = 0.0
var flight_state: FlightState = FlightState.FLYING
var friendly: bool = true
var team_id: int = 0
var unit_layer: int:
	get:
		return UnitData.UnitLayer.GROUND if flight_state == FlightState.LANDED else UnitData.UnitLayer.AIR
var airborne: bool:
	get:
		return flight_state != FlightState.LANDED and flight_state != FlightState.RESPAWNING
var armor_type: int = UnitData.ArmorType.ARMORED_TANK
var unit_type: String = "player_helicopter"
var destroyed_state: bool = false
var primary_held: bool = false
var tilt_held: bool = false
var missile_reload_timer: float = 0.0
var respawn_timer: float = 0.0
var _primary_timer: float = 0.0

@onready var visual: Node2D = $Visual
@onready var rotor: Line2D = $Visual/Rotor


func _ready() -> void:
	health = max_health
	ammo = max_missiles
	add_to_group("battle_units")
	health_changed.emit(health)
	passengers_changed.emit(0)


func set_joystick_input(value: Vector2) -> void:
	joystick = value.limit_length(1.0)


func set_primary_held(value: bool) -> void:
	primary_held = value


func set_tilt_held(value: bool) -> void:
	tilt_held = value


func fire_missile() -> bool:
	if flight_state != FlightState.FLYING or ammo <= 0 or missile_reload_timer > 0.0:
		return false
	ammo -= 1
	missile_reload_timer = missile_reload_seconds
	weapon_fired.emit(_muzzle_position(), _aim_direction(), "missile", missile_damage)
	return true


func _process(delta: float) -> void:
	if flight_state == FlightState.RESPAWNING:
		respawn_timer = maxf(0.0, respawn_timer - delta)
		if respawn_timer <= 0.0:
			_respawn_at_hq()
		return

	_primary_timer = maxf(0.0, _primary_timer - delta)
	missile_reload_timer = maxf(0.0, missile_reload_timer - delta)
	if primary_held and flight_state == FlightState.FLYING and _primary_timer <= 0.0:
		_primary_timer = primary_fire_interval
		weapon_fired.emit(_muzzle_position(), _aim_direction(), "bullet", primary_damage)

func _physics_process(delta: float) -> void:
	if flight_state == FlightState.RESPAWNING:
		return
	var input := joystick
	input.x = clampf(input.x + Input.get_axis("ui_left", "ui_right"), -1.0, 1.0)
	input.y = clampf(input.y + Input.get_axis("ui_up", "ui_down"), -1.0, 1.0)
	input = input.limit_length(1.0)

	if flight_state == FlightState.LANDED:
		velocity = Vector2.ZERO
		if input.y < -0.25:
			flight_state = FlightState.FLYING
			velocity.y = -takeoff_speed
			landed_changed.emit(false)
		else:
			rotation = lerp_angle(rotation, 0.0, 1.0 - exp(-delta * tilt_smoothing))
			visual.rotation = 0.0
			return

	var target_velocity := input * max_speed
	velocity = velocity.move_toward(
		target_velocity,
		(acceleration if input.length_squared() > 0.001 else braking) * delta
	)
	move_and_slide()
	global_position.x = clampf(global_position.x, world_left + 40.0, world_right - 40.0)
	global_position.y = maxf(global_position.y, ceiling_y)

	if input.x > 0.1 or (absf(input.x) <= 0.1 and velocity.x > facing_deadzone):
		facing = 1.0
	elif input.x < -0.1 or (absf(input.x) <= 0.1 and velocity.x < -facing_deadzone):
		facing = -1.0

	var movement_tilt := clampf(velocity.x / maxf(max_speed, 1.0), -1.0, 1.0) * deg_to_rad(tilt_degrees)
	var descend_tilt := maxf(velocity.y / maxf(max_speed, 1.0), 0.0) * deg_to_rad(tilt_degrees * 0.55)
	var target_tilt := movement_tilt + descend_tilt + (deg_to_rad(tilt_degrees) if tilt_held else 0.0)
	visual.rotation = lerp_angle(visual.rotation, target_tilt, 1.0 - exp(-delta * tilt_smoothing))
	visual.scale.x = absf(visual.scale.y) * facing
	rotor_phase += delta * (24.0 + absf(velocity.x) * 0.08)
	rotor.scale.x = 0.25 + 0.75 * absf(cos(rotor_phase))

	if global_position.y >= landing_y and velocity.y >= 0.0:
		global_position.y = landing_y
		velocity = Vector2.ZERO
		flight_state = FlightState.LANDED
		visual.rotation = 0.0
		landed_changed.emit(true)


func _aim_direction() -> Vector2:
	var local_direction := Vector2(facing, clampf(visual.rotation * 1.8, -0.65, 0.65))
	return local_direction.rotated(rotation).normalized()


func _muzzle_position() -> Vector2:
	return global_position + Vector2(facing * 46.0, -9.0).rotated(visual.rotation)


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
	queue_redraw()
	return false


func _begin_respawn() -> void:
	destroyed_state = true
	remove_from_group("battle_units")
	flight_state = FlightState.RESPAWNING
	respawn_timer = respawn_delay
	primary_held = false
	visible = false
	velocity = Vector2.ZERO


func _respawn_at_hq() -> void:
	global_position = Vector2(120.0, landing_y)
	health = max_health
	ammo = max_missiles
	destroyed_state = false
	visible = true
	flight_state = FlightState.LANDED
	velocity = Vector2.ZERO
	visual.rotation = 0.0
	add_to_group("battle_units")
	health_changed.emit(health)
	landed_changed.emit(true)
	respawned.emit()


func _draw() -> void:
	if health >= max_health:
		return
	draw_rect(Rect2(-30, 48, 60, 6), Color(0.75, 0.18, 0.15, 1))
	draw_rect(Rect2(-30, 48, 60.0 * float(health) / maxf(float(max_health), 1.0), 6), Color(0.30, 0.62, 0.95, 1))
