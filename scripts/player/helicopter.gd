extends CharacterBody2D

signal health_changed(value: int)
signal passengers_changed(count: int)

@export var max_health: int = 100
@export var max_passengers: int = 4
@export var max_ammo: int = 20
@export var acceleration: float = 220.0
@export var max_speed: float = 125.0
@export var braking: float = 180.0
@export var world_left: float = 0.0
@export var world_right: float = 4200.0
@export var world_top: float = 210.0
@export var world_bottom: float = 610.0

var health: int
var ammo: int
var facing: float = 1.0
var passengers: Array[Node] = []
var joystick: Vector2 = Vector2.ZERO
var rotor_phase: float = 0.0

@onready var visual: Node2D = $Visual
@onready var rotor: Line2D = $Visual/Rotor


func _ready() -> void:
	health = max_health
	ammo = max_ammo
	health_changed.emit(health)
	passengers_changed.emit(0)


func set_joystick_input(value: Vector2) -> void:
	joystick = value.limit_length(1.0)


func _physics_process(delta: float) -> void:
	var input := joystick
	input.x += Input.get_axis("ui_left", "ui_right")
	input.y += Input.get_axis("ui_up", "ui_down")
	input = input.limit_length(1.0)

	var target := input * max_speed
	velocity = velocity.move_toward(target, (acceleration if input != Vector2.ZERO else braking) * delta)
	move_and_slide()

	global_position.x = clamp(global_position.x, world_left + 40.0, world_right - 40.0)
	global_position.y = clamp(global_position.y, world_top, world_bottom)

	var tilt: float = clamp(velocity.x / max_speed, -1.0, 1.0)
	rotation = lerpf(rotation, tilt * 0.10, 1.0 - exp(-delta * 5.0))
	if absf(velocity.x) > 8.0:
		facing = signf(velocity.x)
	visual.scale.x = absf(visual.scale.y) * facing
	queue_redraw()
	rotor_phase += delta * (24.0 + absf(velocity.x) * 0.08)
	rotor.scale.x = 0.25 + 0.75 * absf(cos(rotor_phase))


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
	var soldier = passengers.pop_back()
	passengers_changed.emit(passengers.size())
	return soldier


func take_damage(amount: int) -> void:
	health = max(0, health - amount)
	health_changed.emit(health)


func _draw() -> void:
	if health >= max_health:
		return
	draw_rect(Rect2(-30, 36, 60, 6), Color(0.75, 0.18, 0.15, 1))
	draw_rect(Rect2(-30, 36, 60.0 * health / max_health, 6), Color(0.30, 0.62, 0.95, 1))
