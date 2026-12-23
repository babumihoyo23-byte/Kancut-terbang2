extends Node

const SAVE_PATH := "user://operation_iron_sky.cfg"
const ECONOMY := preload("res://scripts/systems/battle_economy.gd")
const BATTLE_UNIT_SCENE := preload("res://scenes/vehicles/battle_unit.tscn")
const PROJECTILE_SCENE := preload("res://scenes/effects/projectile.tscn")

var state: String = "menu"
var delivered: int = 0
var parachutes_used: int = 0
var score: int = 0
var damage_timer: float = 0.0
var enemy_spawn_timer: float = 4.0
var best_score: int = 0
var player_cash: float = 5.0
var enemy_cash: float = 22.0
var player_spawn_counts: Dictionary = {}
var enemy_spawn_counts: Dictionary = {}
var player_spawn_history: Array[String] = []
var enemy_spawn_history: Array[String] = []

@onready var world: Node2D = $World
@onready var helicopter: CharacterBody2D = $World/Helicopter
@onready var battle_units: Node2D = $World/BattleUnits
@onready var projectiles: Node2D = $World/Projectiles
@onready var soldiers: Node2D = $World/Soldiers
@onready var landing_zone: Area2D = $World/LandingZone
@onready var joystick: Control = $Controls/VirtualJoystick
@onready var menu: CanvasLayer = $Menu
@onready var pause_menu: CanvasLayer = $PauseMenu
@onready var result_menu: CanvasLayer = $ResultMenu
@onready var deploy_menu: CanvasLayer = $DeployMenu
@onready var hud: CanvasLayer = $HUD
@onready var controls: CanvasLayer = $Controls


func _ready() -> void:
	_load_save()
	add_to_group("mission_controller")

	joystick.joystick_changed.connect(helicopter.set_joystick_input)
	helicopter.health_changed.connect(_on_health_changed)
	helicopter.passengers_changed.connect(_on_passengers_changed)

	$HUD/PauseButton.pressed.connect(_toggle_pause)
	$Controls/PickupButton.pressed.connect(_pickup)
	$Controls/UnloadButton.pressed.connect(_unload)
	$Controls/ParachuteButton.pressed.connect(_deploy_parachute)
	$Controls/FireButton.pressed.connect(_fire_player_weapon)
	$Controls/DeployButton.pressed.connect(_toggle_deploy_menu)
	$Menu/NewGameButton.pressed.connect(_start_mission)
	$Menu/MissionButton.pressed.connect(_start_mission)
	$Menu/SettingsButton.pressed.connect(_show_settings)
	$Menu/SettingsPanel/CloseSettingsButton.pressed.connect(_hide_settings)
	$PauseMenu/ResumeButton.pressed.connect(_toggle_pause)
	$PauseMenu/RestartButton.pressed.connect(_restart_mission)
	$PauseMenu/MainMenuButton.pressed.connect(_show_main_menu)
	$ResultMenu/ResultButton.pressed.connect(_show_main_menu)
	$DeployMenu/CloseButton.pressed.connect(_toggle_deploy_menu)
	$DeployMenu/M4Button.pressed.connect(_buy_unit.bind("m4_infantry"))
	$DeployMenu/BazookaButton.pressed.connect(_buy_unit.bind("bazooka_infantry"))
	$DeployMenu/LightTankButton.pressed.connect(_buy_unit.bind("light_tank"))
	$DeployMenu/MediumTankButton.pressed.connect(_buy_unit.bind("medium_tank"))
	$DeployMenu/HeavyTankButton.pressed.connect(_buy_unit.bind("heavy_tank"))
	$DeployMenu/SpaagButton.pressed.connect(_buy_unit.bind("spaag"))
	$DeployMenu/FighterButton.pressed.connect(_buy_unit.bind("fighter"))
	$DeployMenu/HelicopterButton.pressed.connect(_buy_unit.bind("helicopter"))

	_show_main_menu()


func _show_main_menu() -> void:
	state = "menu"
	get_tree().paused = false
	menu.visible = true
	pause_menu.visible = false
	result_menu.visible = false
	deploy_menu.visible = false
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
	player_cash = 5.0
	enemy_cash = 22.0
	enemy_spawn_timer = 4.0
	player_spawn_counts.clear()
	enemy_spawn_counts.clear()
	player_spawn_history.clear()
	enemy_spawn_history.clear()
	for unit in battle_units.get_children():
		unit.queue_free()
	for projectile in projectiles.get_children():
		projectile.queue_free()
	helicopter.global_position = Vector2(180, 360)
	helicopter.velocity = Vector2.ZERO
	helicopter.health = helicopter.max_health
	helicopter.passengers.clear()
	helicopter.health_changed.emit(helicopter.health)
	helicopter.passengers_changed.emit(0)

	var positions := [Vector2(330, 650), Vector2(370, 650), Vector2(410, 650)]
	var index := 0
	for soldier in soldiers.get_children():
		soldier.mode = 0
		soldier.visible = true
		soldier.set_physics_process(true)
		soldier.global_position = positions[index]
		soldier.set_collision_layer_value(2, true)
		index += 1

	for _index in range(3):
		_spawn_random_unit(false)
	pause_menu.visible = false
	result_menu.visible = false
	deploy_menu.visible = false
	_update_hud()


func _toggle_pause() -> void:
	if state == "playing":
		state = "paused"
		get_tree().paused = true
		pause_menu.visible = true
		deploy_menu.visible = false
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
	enemy_spawn_timer -= delta
	if enemy_spawn_timer <= 0.0:
		enemy_spawn_timer = randf_range(4.0, 7.0)
		_spawn_random_unit(false)
	_update_hud()


func _check_enemy_damage() -> void:
	for unit in battle_units.get_children():
		if not unit.friendly and not unit.destroyed_state:
			if helicopter.global_position.distance_to(unit.global_position) < 100.0:
				helicopter.take_damage(8)
				return


func _toggle_deploy_menu() -> void:
	if state == "playing":
		deploy_menu.visible = not deploy_menu.visible


func _buy_unit(unit_type: String) -> void:
	if state != "playing":
		return
	var price: float = float(ECONOMY.UNITS[unit_type].cost)
	if player_cash < price:
		$Controls/StatusLabel.text = "NOT ENOUGH CASH FOR %s" % ECONOMY.display_name(unit_type)
		return
	if not _can_spawn(unit_type, true):
		$Controls/StatusLabel.text = "%s MISSION LIMIT REACHED" % ECONOMY.display_name(unit_type)
		return
	if _spawn_unit(unit_type, true):
		player_cash = snappedf(player_cash - price, 0.5)
		$Controls/StatusLabel.text = "%s DEPLOYED" % ECONOMY.display_name(unit_type)
		_update_hud()


func _spawn_random_unit(friendly: bool) -> void:
	var budget: float = player_cash if friendly else enemy_cash
	var history: Array[String] = player_spawn_history if friendly else enemy_spawn_history
	var affordable: Array[String] = []
	for unit_type in ECONOMY.UNITS:
		if float(ECONOMY.UNITS[unit_type].cost) <= budget and _can_spawn(unit_type, friendly):
			affordable.append(unit_type)
	if affordable.is_empty():
		return

	var varied: Array[String] = affordable.duplicate()
	if history.size() >= 2 and history[-1] == history[-2] and varied.size() > 1:
		varied.erase(history[-1])
	var unit_type: String = varied[randi_range(0, varied.size() - 1)]
	var cost: float = float(ECONOMY.UNITS[unit_type].cost)
	if _spawn_unit(unit_type, friendly):
		if friendly:
			player_cash = snappedf(player_cash - cost, 0.5)
			player_spawn_history.append(unit_type)
		else:
			enemy_cash = snappedf(enemy_cash - cost, 0.5)
			enemy_spawn_history.append(unit_type)
		_update_hud()


func _can_spawn(unit_type: String, friendly: bool) -> bool:
	var counts: Dictionary = player_spawn_counts if friendly else enemy_spawn_counts
	if unit_type == "fighter":
		return int(counts.get(unit_type, 0)) < 2
	if unit_type == "helicopter":
		return int(counts.get(unit_type, 0)) < 3
	return true


func _spawn_unit(unit_type: String, friendly: bool) -> bool:
	if not _can_spawn(unit_type, friendly):
		return false
	var unit: Node2D = BATTLE_UNIT_SCENE.instantiate()
	unit.unit_type = unit_type
	unit.friendly = friendly
	if bool(ECONOMY.UNITS[unit_type].air):
		unit.global_position = Vector2(500.0 if friendly else 3000.0, randf_range(210.0, 500.0))
	else:
		unit.global_position = Vector2(460.0 if friendly else 2700.0, 650.0)
	battle_units.add_child(unit)
	var counts: Dictionary = player_spawn_counts if friendly else enemy_spawn_counts
	counts[unit_type] = int(counts.get(unit_type, 0)) + 1
	return true


func spawn_unit_projectile(shooter: Node2D, target: Node2D, damage: int, friendly: bool) -> void:
	if not is_instance_valid(target) or target.destroyed_state:
		return
	var projectile: Node2D = PROJECTILE_SCENE.instantiate()
	projectile.target = target
	projectile.damage = damage
	projectile.attacker_is_friendly = friendly
	projectile.projectile_color = Color(0.92, 0.83, 0.51, 1) if friendly else Color(0.91, 0.55, 0.40, 1)
	projectiles.add_child(projectile)
	projectile.global_position = shooter.global_position


func _fire_player_weapon() -> void:
	if state != "playing":
		return
	var target: Node2D
	var nearest_distance := 520.0
	for unit in get_tree().get_nodes_in_group("battle_units"):
		if unit.friendly or unit.destroyed_state:
			continue
		var distance := helicopter.global_position.distance_to(unit.global_position)
		if distance < nearest_distance:
			target = unit
			nearest_distance = distance
	if target == null:
		$Controls/StatusLabel.text = "NO HOSTILE UNIT IN RANGE"
		return
	spawn_unit_projectile(helicopter, target, 34, true)
	$Controls/StatusLabel.text = "GUNSHIP ATTACK"


func award_unit_bounty(unit_type: String, killer_is_friendly: bool) -> void:
	var reward: float = float(ECONOMY.UNITS.get(unit_type, ECONOMY.UNITS["m4_infantry"]).reward)
	if killer_is_friendly:
		player_cash = snappedf(player_cash + reward, 0.5)
		score += int(reward * 100.0)
		$Controls/StatusLabel.text = "%s DESTROYED +$%.1f" % [ECONOMY.display_name(unit_type), reward]
	else:
		enemy_cash = snappedf(enemy_cash + reward, 0.5)
	_update_hud()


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
	soldier.unload_to(Vector2(landing_zone.global_position.x + randf_range(-35, 35), 650))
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
	if helicopter.global_position.y > 470.0:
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
	$HUD/MoneyLabel.text = "CASH $%.1f" % player_cash


func _complete_mission() -> void:
	state = "complete"
	score += 1000
	if score > best_score:
		best_score = score
		_save()
	result_menu.visible = true
	controls.visible = false
	deploy_menu.visible = false
	$ResultMenu/ResultLabel.text = "MISSION COMPLETE\nSCORE %04d" % score


func _show_game_over() -> void:
	state = "gameover"
	result_menu.visible = true
	controls.visible = false
	deploy_menu.visible = false
	$ResultMenu/ResultLabel.text = "HELICOPTER LOST\nSCORE %04d" % score


func _load_save() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		best_score = int(config.get_value("progress", "best_score", 0))


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "best_score", best_score)
	config.save(SAVE_PATH)
