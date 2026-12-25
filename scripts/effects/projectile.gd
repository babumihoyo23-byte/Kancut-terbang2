extends Node2D

var target: Node2D
var attacker_team: int = 0
var attacker_is_friendly: bool = true
var damage: int = 1
var projectile_color: Color = Color(1.0, 0.88, 0.52, 1)
var speed: float = 470.0
var life: float = 3.0


func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0 or not is_instance_valid(target) or target.destroyed_state:
		queue_free()
		return
	var offset := target.global_position - global_position
	if offset.length() <= speed * delta + 8.0:
		var destroyed: bool = target.take_damage(damage, attacker_is_friendly)
		if destroyed:
			var mission := get_tree().get_first_node_in_group("mission_controller")
			if mission != null and target.has_method("take_damage"):
				mission.award_unit_bounty(target.unit_type, attacker_is_friendly)
		queue_free()
		return
	global_position += offset.normalized() * speed * delta
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2(-9, 0), Vector2(2, 0), projectile_color, 2.0)
	draw_rect(Rect2(-1, -1, 3, 3), Color.WHITE)
