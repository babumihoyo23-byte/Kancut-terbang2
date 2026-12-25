extends Node

const SAVE_PATH := "user://operation_iron_sky.cfg"
const ECONOMY := preload("res://scripts/systems/battle_economy.gd")
const BATTLE_UNIT_SCENE := preload("res://scenes/vehicles/battle_unit.tscn")
const PROJECTILE_SCENE := preload("res://scenes/effects/projectile.tscn")
const SOLDIER_SCENE := preload("res://scenes/soldiers/soldier.tscn")
const PLAYER_HQ_X := 120.0
const ENEMY_HQ_X := 3960.0
const PAD_X := 420.0
const GROUND_Y := 650.0
const INCOME_INTERVAL := 4.0
const SQUAD_COST := 0.5
const TANKS := ["light_tank", "medium_tank", "heavy_tank"]

var state: String = "menu"
var income_timer: float = INCOME_INTERVAL
var service_timer: float = 0.0
var needs_service: bool = false
var mission_time: float = 0.0
var stats: Dictionary = {}
var messages: Array[String] = []
var message_timer: float = 0.0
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
	$HUD/Minimap.helicopter = helicopter
	for bunker in get_tree().get_nodes_in_group("bunkers"):
		bunker.owner_changed.connect(_on_bunker_changed)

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

	_style_hud()
	_show_main_menu()


func _style_hud() -> void:
	for label in hud.find_children("*", "Label", true, false) + [$Controls/StatusLabel]:
		label.add_theme_color_override("font_shadow_color", Color(0.1, 0.1, 0.2, 0.9))
		label.add_theme_constant_override("shadow_offset_x", 2)
		label.add_theme_constant_override("shadow_offset_y", 2)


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
	score = 0
	player_cash = 5.0
	enemy_cash = 14.0
	enemy_spawn_timer = 8.0
	income_timer = INCOME_INTERVAL
	service_timer = 0.0
	needs_service = false
	mission_time = 0.0
	stats = {"created": 0, "lost": 0, "destroyed": 0, "captured": 0, "bunkers_lost": 0, "supplies": 0.0}
	messages.clear()
	$HUD/MessageLog.text = ""
	player_spawn_counts.clear()
	enemy_spawn_counts.clear()
	player_spawn_history.clear()
	enemy_spawn_history.clear()
	for container in [battle_units, projectiles, soldiers]:
		for node in container.get_children():
			container.remove_child(node)
			node.queue_free()
	for bunker in get_tree().get_nodes_in_group("bunkers"):
		bunker.reset()
	helicopter.global_position = Vector2(PAD_X, 360)
	helicopter.velocity = Vector2.ZERO
	helicopter.health = helicopter.max_health
	helicopter.ammo = helicopter.max_ammo
	helicopter.facing = 1.0
	helicopter.passengers.clear()
	helicopter.health_changed.emit(helicopter.health)
	helicopter.passengers_changed.emit(0)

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

	mission_time += delta
	damage_timer -= delta
	if damage_timer <= 0.0:
		damage_timer = 1.25
		_check_enemy_damage()
	enemy_spawn_timer -= delta
	if enemy_spawn_timer <= 0.0:
		enemy_spawn_timer = randf_range(6.0, 9.0)
		_spawn_random_unit(false)
	income_timer -= delta
	if income_timer <= 0.0:
		income_timer = INCOME_INTERVAL
		_pay_income()
	_service_helicopter(delta)
	if message_timer > 0.0:
		message_timer -= delta
		if message_timer <= 0.0:
			messages.clear()
			$HUD/MessageLog.text = ""
	_check_headquarters()
	_update_hud()


func _pay_income() -> void:
	var mine := 0.5
	var theirs := 0.5
	for bunker in get_tree().get_nodes_in_group("bunkers"):
		if bunker.holder == 1:
			mine += 0.5
		elif bunker.holder == -1:
			theirs += 0.5
	player_cash = snappedf(player_cash + mine, 0.5)
	enemy_cash = snappedf(enemy_cash + theirs, 0.5)
	stats.supplies += mine


func is_on_pad() -> bool:
	return absf(helicopter.global_position.x - PAD_X) < 100.0 and helicopter.global_position.y > 560.0


func _service_helicopter(delta: float) -> void:
	if not is_on_pad():
		return
	if helicopter.ammo < helicopter.max_ammo or helicopter.health < helicopter.max_health:
		needs_service = true
		service_timer -= delta
		if service_timer <= 0.0:
			service_timer = 0.2
			helicopter.ammo = mini(helicopter.ammo + 2, helicopter.max_ammo)
			helicopter.health = mini(helicopter.health + 5, helicopter.max_health)
			helicopter.health_changed.emit(helicopter.health)
	elif needs_service:
		needs_service = false
		_announce("REARMED")


func _check_headquarters() -> void:
	for unit in get_tree().get_nodes_in_group("battle_units"):
		if not unit.unit_type in TANKS:
			continue
		if unit.friendly and unit.global_position.x >= ENEMY_HQ_X - 80.0:
			_complete_mission()
			return
		if not unit.friendly and unit.global_position.x <= PLAYER_HQ_X + 80.0:
			_show_game_over("COMMAND CENTER LOST")
			return


func _announce(text: String) -> void:
	messages.append("> " + text)
	if messages.size() > 3:
		messages.pop_front()
	message_timer = 4.0
	$HUD/MessageLog.text = "\n".join(messages)


func _on_bunker_changed(_bunker: Node2D, previous: int, current: int) -> void:
	if current == 1:
		stats.captured += 1
		_announce("BUNKER CAPTURED")
	else:
		if previous == 1:
			stats.bunkers_lost += 1
		_announce("BUNKER LOST" if previous == 1 else "ENEMY TOOK A BUNKER")


func _check_enemy_damage() -> void:
	for unit in battle_units.get_children():
		if not unit.friendly and not unit.destroyed_state:
			if helicopter.global_position.distance_to(unit.global_position) < 100.0:
				helicopter.take_damage(8)
				return
			if unit.unit_type == "spaag" and helicopter.global_position.distance_to(unit.global_position) < unit.attack_range:
				helicopter.take_damage(6)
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


func _spawn_unit(unit_type: String, friendly: bool, at_x: float = -1.0) -> bool:
	if not _can_spawn(unit_type, friendly):
		return false
	var unit: Node2D = BATTLE_UNIT_SCENE.instantiate()
	unit.unit_type = unit_type
	unit.friendly = friendly
	var spawn_x := at_x
	if spawn_x < 0.0:
		spawn_x = PLAYER_HQ_X + 80.0 if friendly else ENEMY_HQ_X - 100.0
	if bool(ECONOMY.UNITS[unit_type].air):
		unit.global_position = Vector2(spawn_x, randf_range(210.0, 500.0))
	else:
		unit.global_position = Vector2(spawn_x, GROUND_Y)
	battle_units.add_child(unit)
	var counts: Dictionary = player_spawn_counts if friendly else enemy_spawn_counts
	counts[unit_type] = int(counts.get(unit_type, 0)) + 1
	if friendly:
		stats.created += 1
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
	if helicopter.ammo <= 0:
		$Controls/StatusLabel.text = "OUT OF AMMO - LAND ON THE PAD"
		return
	if target == null:
		$Controls/StatusLabel.text = "NO HOSTILE UNIT IN RANGE"
		return
	helicopter.ammo -= 1
	spawn_unit_projectile(helicopter, target, 34, true)
	$Controls/StatusLabel.text = "GUNSHIP ATTACK"


func award_unit_bounty(unit_type: String, killer_is_friendly: bool) -> void:
	var reward: float = float(ECONOMY.UNITS.get(unit_type, ECONOMY.UNITS["m4_infantry"]).reward)
	if killer_is_friendly:
		stats.destroyed += 1
		stats.supplies += reward
		player_cash = snappedf(player_cash + reward, 0.5)
		score += int(reward * 100.0)
		$Controls/StatusLabel.text = "%s DESTROYED +$%.1f" % [ECONOMY.display_name(unit_type), reward]
	else:
		stats.lost += 1
		enemy_cash = snappedf(enemy_cash + reward, 0.5)
	_update_hud()


func _pickup() -> void:
	if state != "playing":
		return
	if not is_on_pad():
		$Controls/StatusLabel.text = "LAND ON THE PAD TO BOARD SOLDIERS"
		return
	if not helicopter.can_add_passenger():
		$Controls/StatusLabel.text = "PASSENGER LIMIT REACHED"
		return
	if player_cash < SQUAD_COST:
		$Controls/StatusLabel.text = "NOT ENOUGH CASH FOR A SOLDIER"
		return
	player_cash = snappedf(player_cash - SQUAD_COST, 0.5)
	var soldier: Node2D = SOLDIER_SCENE.instantiate()
	soldiers.add_child(soldier)
	soldier.landed.connect(_on_soldier_landed)
	soldier.board()
	helicopter.add_passenger(soldier)
	$Controls/StatusLabel.text = "SOLDIER ON BOARD"


func _on_soldier_landed(soldier: Node2D) -> void:
	_spawn_unit("m4_infantry", true, soldier.global_position.x)
	soldier.queue_free()


func _unload() -> void:
	if state != "playing":
		return
	if helicopter.passengers.is_empty():
		$Controls/StatusLabel.text = "NO SOLDIERS ON BOARD"
		return
	if helicopter.global_position.y < 540.0:
		$Controls/StatusLabel.text = "FLY LOWER TO UNLOAD (OR USE PARACHUTE)"
		return
	var soldier: Node2D = helicopter.unload_one()
	soldier.global_position = Vector2(helicopter.global_position.x, GROUND_Y)
	_on_soldier_landed(soldier)
	$Controls/StatusLabel.text = "SOLDIER DEPLOYED"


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
	$Controls/StatusLabel.text = "PARACHUTE DEPLOYED"


func _on_health_changed(value: int) -> void:
	$HUD/HealthLabel.text = "+%d" % value
	if value <= 0:
		_show_game_over()


func _on_passengers_changed(count: int) -> void:
	$HUD/PassengerLabel.text = "! %02d    ^ %d/%d" % [helicopter.ammo, count, helicopter.max_passengers]


func _update_hud() -> void:
	$HUD/ObjectiveLabel.text = "GET A TANK TO THE ENEMY COMMAND CENTER"
	$HUD/Minimap.stars = mission_rank()
	$HUD/ScoreLabel.text = "SCORE %04d" % score
	$HUD/HealthLabel.text = "+%d" % helicopter.health
	$HUD/PassengerLabel.text = "! %02d    ^ %d/%d" % [helicopter.ammo, helicopter.passengers.size(), helicopter.max_passengers]
	$HUD/MoneyLabel.text = "$%.1f" % player_cash


func _result_report(title: String) -> String:
	var seconds := int(mission_time)
	return "%s\n\nUNITS CREATED   %d\nUNITS LOST   %d\nUNITS DESTROYED   %d\nBUNKERS CAPTURED   %d\nBUNKERS LOST   %d\nSUPPLIES COLLECTED   $%.1f\nTIME   %02d:%02d\nSCORE   %04d" % [
		title, stats.created, stats.lost, stats.destroyed, stats.captured, stats.bunkers_lost,
		stats.supplies, floori(seconds / 60.0), seconds % 60, score]


func mission_rank() -> int:
	if mission_time < 240.0:
		return 3
	return 2 if mission_time < 360.0 else 1


func _complete_mission() -> void:
	state = "complete"
	score += 1000
	if score > best_score:
		best_score = score
		_save()
	result_menu.visible = true
	controls.visible = false
	deploy_menu.visible = false
	$ResultMenu/ResultLabel.text = _result_report("VICTORY  -  RANK %d/3" % mission_rank())


func _show_game_over(title: String = "HELICOPTER LOST") -> void:
	state = "gameover"
	result_menu.visible = true
	controls.visible = false
	deploy_menu.visible = false
	$ResultMenu/ResultLabel.text = _result_report(title)


func _load_save() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		best_score = int(config.get_value("progress", "best_score", 0))


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "best_score", best_score)
	config.save(SAVE_PATH)
