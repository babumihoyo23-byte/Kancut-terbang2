extends CharacterBody2D

signal landed(soldier: Node2D)

enum Mode { WAITING, BOARDED, GROUND, PARACHUTING }

@export var speed: float = 28.0
var mode: Mode = Mode.WAITING
var parachute_opened: bool = false
var patrol_direction: float = 1.0
var patrol_timer: float = 0.0

@onready var visual: Node2D = $Visual


func _ready() -> void:
	if mode == Mode.WAITING:
		set_collision_layer_value(2, true)
		set_collision_mask_value(1, true)


func board() -> void:
	mode = Mode.BOARDED
	visible = false
	set_physics_process(false)
	set_collision_layer_value(2, false)


func deploy_from(position: Vector2) -> void:
	global_position = position
	visible = true
	mode = Mode.PARACHUTING
	parachute_opened = true
	set_physics_process(true)
	set_collision_layer_value(2, false)


func unload_to(position: Vector2) -> void:
	global_position = position
	visible = true
	mode = Mode.GROUND
	set_physics_process(true)
	set_collision_layer_value(2, true)


func _physics_process(delta: float) -> void:
	if mode == Mode.PARACHUTING:
		velocity = Vector2(0.0, 90.0)
		move_and_slide()
		rotation = sin(Time.get_ticks_msec() * 0.008) * 0.12
		queue_redraw()
		if global_position.y >= 660.0:
			global_position.y = 660.0
			mode = Mode.GROUND
			parachute_opened = false
			rotation = 0.0
			set_collision_layer_value(2, true)
			landed.emit(self)
	elif mode == Mode.GROUND:
		patrol_timer -= delta
		if patrol_timer <= 0.0:
			patrol_timer = randf_range(1.0, 3.0)
			patrol_direction = -patrol_direction if randf() < 0.35 else patrol_direction
		velocity = Vector2(patrol_direction * speed, 0.0)
		move_and_slide()
		global_position.x = clampf(global_position.x, 10.0, 4190.0)


func _draw() -> void:
	if mode == Mode.PARACHUTING:
		draw_line(Vector2(-6, -12), Vector2(-17, -30), Color(0.08, 0.08, 0.08), 1.0)
		draw_line(Vector2(6, -12), Vector2(17, -30), Color(0.08, 0.08, 0.08), 1.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-22, -31), Vector2(-11, -45), Vector2(11, -45),
			Vector2(22, -31), Vector2(17, -28), Vector2(-17, -28)
		]), Color(0.72, 0.72, 0.62, 1))
