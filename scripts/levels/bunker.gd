extends Node2D

signal owner_changed(bunker: Node2D, previous: int, current: int)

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
	draw_rect(Rect2(-42, -46, 84, 46), Color(0.66, 0.53, 0.35, 1))
	draw_rect(Rect2(-48, -54, 96, 10), Color(0.50, 0.39, 0.25, 1))
	draw_rect(Rect2(-12, -28, 24, 28), Color(0.20, 0.15, 0.11, 1))
	draw_line(Vector2(30, -54), Vector2(30, -92), Color(0.2, 0.2, 0.2, 1), 3.0)
	draw_rect(Rect2(31, -92, 28, 18), color_for(holder))
	if progress > 0.0:
		draw_rect(Rect2(-40, -66, 80, 6), Color(0.1, 0.1, 0.1, 0.8))
		draw_rect(Rect2(-40, -66, 80.0 * progress / CAPTURE_TIME, 6), color_for(claimant))
