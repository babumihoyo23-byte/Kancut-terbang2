extends Node

signal wave_requested(wave_number: int)

@export var first_wave_delay: float = 8.0
@export var min_wave_interval: float = 6.0
@export var max_wave_interval: float = 9.0

var active: bool = false
var wave_number: int = 0
var _wave_timer: float = 0.0


func start() -> void:
	active = true
	wave_number = 0
	_wave_timer = first_wave_delay


func stop() -> void:
	active = false


func reset() -> void:
	active = false
	wave_number = 0
	_wave_timer = first_wave_delay


func _process(delta: float) -> void:
	if not active:
		return
	_wave_timer -= delta
	if _wave_timer > 0.0:
		return
	wave_number += 1
	_wave_timer = randf_range(min_wave_interval, max_wave_interval)
	wave_requested.emit(wave_number)
