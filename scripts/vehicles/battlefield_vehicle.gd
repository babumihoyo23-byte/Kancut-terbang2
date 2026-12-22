extends CharacterBody2D

@export_enum("tank", "armored", "helicopter", "aircraft") var unit_type: String = "tank"
@export var friendly: bool = true
@export var patrol_speed: float = 12.0
@export var health: int = 100
@export var patrol_width: float = 220.0

var start_x: float
var direction: float = 1.0
var destroyed: bool = false


func _ready() -> void:
	start_x = global_position.x


func _physics_process(delta: float) -> void:
	if destroyed:
		return
	var target_x := start_x + patrol_width * direction
	if abs(global_position.x - target_x) < 8.0:
		direction *= -1.0
		target_x = start_x + patrol_width * direction
	velocity = Vector2(direction * patrol_speed, 0.0)
	move_and_slide()
	scale.x = direction


func take_damage(amount: int) -> void:
	if destroyed:
		return
	health = max(0, health - amount)
	if health == 0:
		destroyed = true
		modulate = Color(0.28, 0.25, 0.20, 1)
		velocity = Vector2.ZERO
