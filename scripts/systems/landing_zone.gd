extends Area2D

@export var zone_name: String = "Landing Zone"


func is_helicopter_inside(helicopter: Node2D) -> bool:
	return global_position.distance_to(helicopter.global_position) < 75.0
