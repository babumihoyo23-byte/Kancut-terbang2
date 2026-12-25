extends Node2D

signal owner_changed(bunker: Node2D, previous: int, current: int)

const ART := preload("res://scripts/effects/art.gd")
const CAPTURE_TIME := 3.0
const CAPTURE_RADIUS := 55.0
const INFANTRY := ["m4_infantry", "bazooka_infantry"]

# 1 = player, -1 = enemy, 0 = neutral
var holder: int = 0
var progress: float = 0.0
var claimant: int = 0


func _ready() -> void:
	add_to_group("bunkers")


func reset() -> void:
	holder = 0
	progress = 0.0
	claimant = 0
	queue_redraw()


func _process(delta: float) -> void:
	var friends := 0
	var foes := 0
	for unit in get_tree().get_nodes_in_group("battle_units"):
		if unit.unit_type in INFANTRY and absf(unit.global_position.x - global_position.x) <= CAPTURE_RADIUS:
			if unit.friendly:
				friends += 1
			else:
				foes += 1
	# A bunker only changes hands while one side alone is standing on it.
	var side := 0
	if friends > 0 and foes == 0:
		side = 1
	elif foes > 0 and friends == 0:
		side = -1
	if side == 0 or side == holder:
		if progress > 0.0:
			progress = 0.0
			queue_redraw()
		return
	if side != claimant:
		claimant = side
		progress = 0.0
	progress += delta
	if progress >= CAPTURE_TIME:
		var previous := holder
		holder = side
		progress = 0.0
		owner_changed.emit(self, previous, holder)
	queue_redraw()


static func color_for(side: int) -> Color:
	if side == 1:
		return Color(0.25, 0.55, 0.95, 1)
	if side == -1:
		return Color(0.88, 0.27, 0.22, 1)
	return Color(0.75, 0.75, 0.70, 1)


func _draw() -> void:
	ART.stand(self, "bunker", Vector2(0, 4))
	draw_line(Vector2(54, -94), Vector2(54, -148), Color(0.2, 0.17, 0.15, 1), 4.0)
	draw_rect(Rect2(56, -148, 36, 24), color_for(holder))
	draw_rect(Rect2(56, -148, 36, 24), Color(0.15, 0.12, 0.1, 1), false, 2.0)
	if progress > 0.0:
		draw_rect(Rect2(-50, -118, 100, 8), Color(0.1, 0.1, 0.1, 0.8))
		draw_rect(Rect2(-50, -118, 100.0 * progress / CAPTURE_TIME, 8), color_for(claimant))
