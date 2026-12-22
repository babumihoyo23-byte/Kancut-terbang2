extends Control

signal joystick_changed(value: Vector2)

@export var radius: float = 48.0
@export var knob_radius: float = 20.0
var knob_position: Vector2 = Vector2.ZERO
var active: bool = false
var touch_index: int = -1


func _ready() -> void:
	size = Vector2(radius * 2.0, radius * 2.0)
	pivot_offset = size * 0.5
	knob_position = size * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			active = true
			touch_index = event.index
			_update_knob(event.position)
			accept_event()
		elif event.index == touch_index:
			active = false
			touch_index = -1
			_reset()
	elif event is InputEventScreenDrag and event.index == touch_index:
		_update_knob(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		active = event.pressed
		if active:
			_update_knob(event.position)
		else:
			_reset()
	elif event is InputEventMouseMotion and active:
		_update_knob(event.position)


func _update_knob(local_position: Vector2) -> void:
	var center := size * 0.5
	var offset := local_position - center
	if offset.length() > radius - knob_radius:
		offset = offset.normalized() * (radius - knob_radius)
	knob_position = center + offset
	joystick_changed.emit(offset / (radius - knob_radius))
	queue_redraw()


func _reset() -> void:
	knob_position = size * 0.5
	joystick_changed.emit(Vector2.ZERO)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, radius, Color(0.05, 0.08, 0.10, 0.72))
	draw_circle(center, radius - 5.0, Color(0.16, 0.22, 0.24, 0.74))
	draw_circle(knob_position, knob_radius, Color(0.72, 0.76, 0.68, 0.92))
