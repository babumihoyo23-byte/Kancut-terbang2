extends Camera2D

@export var follow_smoothing: float = 5.0
@export var shake_decay: float = 2.6
@export var max_shake_offset: float = 7.0
@export var vertical_center: float = 360.0

var _shake_strength: float = 0.0
var _base_offset := Vector2.ZERO


func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = follow_smoothing
	_base_offset = offset
	global_position.y = vertical_center


func add_shake(amount: float) -> void:
	_shake_strength = clampf(_shake_strength + amount, 0.0, 1.0)


func _process(delta: float) -> void:
	global_position.y = vertical_center
	_shake_strength = maxf(0.0, _shake_strength - shake_decay * delta)
	var amplitude := max_shake_offset * _shake_strength
	offset = _base_offset + Vector2(randf_range(-amplitude, amplitude), randf_range(-amplitude, amplitude))
