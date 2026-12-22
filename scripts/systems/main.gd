extends Node

const SAVE_PATH := "user://operation_iron_sky.cfg"

var state: String = "menu"
var delivered: int = 0
var parachutes_used: int = 0
var score: int = 0
var damage_timer: float = 0.0
var best_score: int = 0

@onready var world: Node2D = $World
@onready var helicopter: CharacterBody2D = $World/Helicopter
@onready var soldiers: Node2D = $World/Soldiers
@onready var landing_zone: Area2D = $World/LandingZone
@onready var joystick: Control = $Controls/VirtualJoystick
@onready var menu: CanvasLayer = $Menu
@onready var pause_menu: CanvasLayer = $PauseMenu
@onready var result_menu: CanvasLayer = $ResultMenu
@onready var hud: CanvasLayer = $HUD
@onready var controls: CanvasLayer = $Controls


func _ready() -> void:
	_load_save()
	_spawn_battlefield_units()

	joystick.joystick_changed.connect(helicopter.set_joystick_input)
	helicopter.health_changed.connect(_on_health_changed)
	helicopter.passengers_changed.connect(_on_passengers_changed)

	$HUD/PauseButton.pressed.connect(_toggle_pause)
	$Controls/PickupButton.pressed.connect(_pickup)
	$Controls/UnloadButton.pressed.connect(_unload)
	$Controls/ParachuteButton.pressed.connect(_deploy_parachute)
	$Menu/NewGameButton.pressed.connect(_start_mission)
	$Menu/MissionButton.pressed.connect(_start_mission)
	$Menu/SettingsButton.pressed.connect(_show_settings)
	$Menu/SettingsPanel/CloseSettingsButton.pressed.connect(_hide_settings)
	$PauseMenu/ResumeButton.pressed.connect(_toggle_pause)
	$PauseMenu/RestartButton.pressed.connect(_restart_mission)
	$PauseMenu/MainMenuButton.pressed.connect(_show_main_menu)
	$ResultMenu/ResultButton.pressed.connect(_show_main_menu)

	_show_main_menu()


func _spawn_battlefield_units() -> void:
	var tank_scene := preload("res://scenes/vehicles/tank.tscn")
	for data in [
		{"x": 720.0, "y": 205.0, "friendly": true, "enemy": false},
		{"x": 1880.0, "y": 205.0, "friendly": true, "enemy": false},
		{"x": 3300.0, "y": 205.0, "friendly": false, "enemy": true},
		{"x": 3580.0, "y": 205.0, "friendly": false, "enemy": true}
	]:
		var tank: CharacterBody2D = tank_scene.instantiate()
		tank.global_position = Vector2(data["x"], data["y"])
		tank.friendly = data["friendly"]
		tank.patrol_width = 180.0
		tank.patrol_speed = 10.0 if data["friendly"] else 8.0
		if data["enemy"]:
			tank.modulate = Color(0.62, 0.42, 0.34, 1)
		world.add_child(tank)

	var aircraft_script := preload("res://scripts/vehicles/aircraft.gd")
	for data in [
		{"x": 2150.0, "y": 115.0, "friendly": true},
		{"x": 3150.0, "y": 105.0, "friendly": false}
	]:
		var aircraft := CharacterBody2D.new()
		aircraft.set_script(aircraft_script)
		aircraft.global_position = Vector2(data["x"], data["y"])
		aircraft.friendly = data["friendly"]
		world.add_child(aircraft)


func _show_main_menu() -> void:
	state = "menu"
	get_tree().paused = false
	menu.visible = true
	pause_menu.visible = false
	result_menu.visible = false
	hud.visible = false
	controls.visible = false
	world.visible = false


func _show_settings() -> void:
	$Menu/SettingsPanel.visible = true


func _hide_settings() -> void:
	$Menu/SettingsPanel.visible = false


func _start_mission() -> void:
	_restart_mission()
	menu.visible = false
	hud.visible = true
	controls.visible = true
	world.visible = true
	state = "playing"
	get_tree().paused = false


func _restart_mission() -> void:
	delivered = 0
	parachutes_used = 0
	score = 0
	helicopter.global_position = Vector2(180, 150)
	helicopter.velocity = Vector2.ZERO
	helicopter.health = helicopter.max_health
	helicopter.passengers.clear()
	helicopter.health_changed.emit(helicopter.health)
	helicopter.passengers_changed.emit(0)

	var positions := [Vector2(330, 220), Vector2(370, 220), Vector2(410, 220)]
	var index := 0
	for soldier in soldiers.get_children():
		soldier.mode = 0
		soldier.visible = true
		soldier.set_physics_process(true)
		soldier.global_position = positions[index]
		soldier.set_collision_layer_value(2, true)
		index += 1

	pause_menu.visible = false
	result_menu.visible = false
	_update_hud()


func _toggle_pause() -> void:
	if state == "playing":
		state = "paused"
		get_tree().paused = true
		pause_menu.visible = true
	elif state == "paused":
		state = "playing"
		get_tree().paused = false
		pause_menu.visible = false


func _process(delta: float) -> void:
	if state != "playing":
		return

	damage_timer -= delta
	if damage_timer <= 0.0:
		damage_timer = 1.25
		_check_enemy_damage()
	_update_hud()


func _check_enemy_damage() -> void:
	for unit in world.get_children():
		if unit is CharacterBody2D and unit != helicopter:
			if "friendly" in unit and not unit.friendly:
				if helicopter.global_position.distance_to(unit.global_position) < 115.0:
					helicopter.take_damage(8)


func _pickup() -> void:
	if state != "playing":
		return
	if not helicopter.can_add_passenger():
		$Controls/StatusLabel.text = "PASSENGER LIMIT REACHED"
		return
	var nearest: CharacterBody2D = null
	var nearest_distance := 85.0
	for soldier in soldiers.get_children():
		if soldier.mode == 0 or soldier.mode == 2:
			var distance := helicopter.global_position.distance_to(soldier.global_position)
			if distance < nearest_distance:
				nearest = soldier
				nearest_distance = distance
	if nearest != null:
		nearest.board()
		helicopter.add_passenger(nearest)
		score += 100
		$Controls/StatusLabel.text = "SOLDIER BOARDING"
	else:
		$Controls/StatusLabel.text = "FLY LOWER AT FRIENDLY BASE"


func _unload() -> void:
	if state != "playing":
		return
	if not landing_zone.is_helicopter_inside(helicopter):
		$Controls/StatusLabel.text = "NO LANDING ZONE UNDER HELICOPTER"
		return
	if helicopter.passengers.is_empty():
		$Controls/StatusLabel.text = "NO SOLDIERS ON BOARD"
		return
	var soldier: Node = helicopter.unload_one()
	soldier.unload_to(Vector2(landing_zone.global_position.x + randf_range(-35, 35), 220))
	delivered += 1
	score += 500
	$Controls/StatusLabel.text = "SOLDIER DELIVERED"
	if delivered >= 3:
		_complete_mission()


func _deploy_parachute() -> void:
	if state != "playing":
		return
	if helicopter.passengers.is_empty():
		$Controls/StatusLabel.text = "NO SOLDIERS ON BOARD"
		return
	if helicopter.global_position.y > 190.0:
		$Controls/StatusLabel.text = "CLIMB BEFORE PARACHUTE DEPLOY"
		return
	var soldier: Node = helicopter.unload_one()
	soldier.deploy_from(helicopter.global_position + Vector2(0, 20))
	parachutes_used += 1
	score += 150
	$Controls/StatusLabel.text = "PARACHUTE DEPLOYED"


func _on_health_changed(value: int) -> void:
	$HUD/HealthLabel.text = "HEALTH %d" % value
	if value <= 0:
		_show_game_over()


func _on_passengers_changed(count: int) -> void:
	$HUD/PassengerLabel.text = "SOLDIERS %d / %d" % [count, helicopter.max_passengers]


func _update_hud() -> void:
	if delivered < 3:
		$HUD/ObjectiveLabel.text = "DELIVER %d SOLDIERS TO LANDING ZONE" % (3 - delivered)
	else:
		$HUD/ObjectiveLabel.text = "MISSION COMPLETE"
	$HUD/ScoreLabel.text = "SCORE %04d" % score
	$HUD/HealthLabel.text = "HEALTH %d" % helicopter.health
	$HUD/PassengerLabel.text = "SOLDIERS %d / %d" % [helicopter.passengers.size(), helicopter.max_passengers]


func _complete_mission() -> void:
	state = "complete"
	score += 1000
	if score > best_score:
		best_score = score
		_save()
	result_menu.visible = true
	controls.visible = false
	$ResultMenu/ResultLabel.text = "MISSION COMPLETE\nSCORE %04d" % score


func _show_game_over() -> void:
	state = "gameover"
	result_menu.visible = true
	controls.visible = false
	$ResultMenu/ResultLabel.text = "HELICOPTER LOST\nSCORE %04d" % score


func _load_save() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		best_score = int(config.get_value("progress", "best_score", 0))


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "best_score", best_score)
	config.save(SAVE_PATH)
