extends CharacterBody2D

@export var friendly: bool = true
@export var patrol_speed: float = 34.0
@export var health: int = 80
var start_x: float
var direction: float = 1.0
var phase: float = 0.0
var destroyed: bool = false


func _ready() -> void:
	start_x = global_position.x
	phase = randf() * PI


func _physics_process(delta: float) -> void:
	if destroyed:
		return
	phase += delta
	var patrol := start_x + sin(phase * 0.25) * 260.0
	direction = 1.0 if sin(phase * 0.25) >= 0.0 else -1.0
	velocity.x = direction * patrol_speed
	velocity.y = cos(phase * 0.25) * 4.0
	move_and_slide()
	scale.x = direction
	queue_redraw()


func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(-24, -4), Vector2(14, -4), Vector2(26, 0),
		Vector2(14, 5), Vector2(-24, 5)
	]), Color(0.34, 0.41, 0.36, 1) if friendly else Color(0.43, 0.30, 0.24, 1))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-5, -4), Vector2(7, -4), Vector2(4, -15), Vector2(-4, -14)
	]), Color(0.24, 0.30, 0.28, 1))
	draw_line(Vector2(-2, 0), Vector2(-24, -12), Color(0.30, 0.35, 0.31, 1), 4.0)
	draw_line(Vector2(-2, 0), Vector2(-24, 12), Color(0.30, 0.35, 0.31, 1), 4.0)


func take_damage(amount: int) -> void:
	health = max(0, health - amount)
	if health == 0:
		destroyed = true
		modulate = Color(0.25, 0.20, 0.18, 1)
