extends Node

signal funds_changed(team_id: int, balance: float)
signal unit_deployed(unit: Node2D, team_id: int)
signal mission_finished(won: bool)

const SAVE_PATH := "user://operation_iron_sky.cfg"
const ECONOMY := preload("res://scripts/systems/battle_economy.gd")
const BATTLE_UNIT_SCENE := preload("res://scenes/vehicles/battle_unit.tscn")
const PROJECTILE_SCENE := preload("res://scenes/effects/projectile.tscn")
const MISSILE_SCENE := preload("res://scenes/effects/missile.tscn")
const SOLDIER_SCENE := preload("res://scenes/soldiers/soldier.tscn")
const UNIT_CATALOG := preload("res://scripts/systems/unit_catalog.gd")
const PLAYER_HQ_X := 120.0
const ENEMY_HQ_X := 3960.0
const PAD_X := 420.0
const GROUND_Y := 650.0
const INCOME_INTERVAL := 4.0
const SQUAD_COST := 0.5

@export var player_auto_deploy_interval: float = 12.0
@export var anti_air_alert_radius: float = 700.0
@export var anti_air_unit_radius: float = 360.0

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
var player_auto_spawn_timer: float = 12.0
var best_score: int = 0
var player_cash: float = 5.0
var enemy_cash: float = 22.0
var player_spawn_counts: Dictionary = {}
var enemy_spawn_counts: Dictionary = {}
var spawn_cooldowns: Dictionary = {}
var player_spawn_history: Array[String] = []
var enemy_spawn_history: Array[String] = []
var touch_actions_by_id: Dictionary = {}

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
@onready var player_hq: Node2D = $World/PlayerHQ
@onready var enemy_hq: Node2D = $World/EnemyHQ
@onready var camera: Camera2D = $World/Helicopter/Camera2D
@onready var enemy_director: Node = $EnemyAIDirector


func _ready() -> void:
	_load_save()
	add_to_group("mission_controller")
	funds_changed.connect(_on_funds_changed)
	enemy_director.wave_requested.connect(_on_enemy_wave_requested)

	joystick.joystick_changed.connect(helicopter.set_joystick_input)
	helicopter.health_changed.connect(_on_health_changed)
	helicopter.passengers_changed.connect(_on_passengers_changed)
	helicopter.weapon_fired.connect(_on_helicopter_weapon_fired)
	$HUD/Minimap.helicopter = helicopter
	for bunker in get_tree().get_nodes_in_group("bunkers"):
		bunker.owner_changed.connect(_on_bunker_changed)
	player_hq.destroyed.connect(_on_headquarters_destroyed)
	enemy_hq.destroyed.connect(_on_headquarters_destroyed)
	player_hq.damaged.connect(_on_headquarters_damaged)
	enemy_hq.damaged.connect(_on_headquarters_damaged)

	$HUD/PauseButton.pressed.connect(_toggle_pause)
	$Controls/PickupButton.pressed.connect(_pickup)
	$Controls/UnloadButton.pressed.connect(_unload)
	$Controls/ParachuteButton.pressed.connect(_deploy_parachute)
	$Controls/FireButton.button_down.connect(helicopter.set_primary_held.bind(true))
	$Controls/FireButton.button_up.connect(helicopter.set_primary_held.bind(false))
	$Controls/MissileButton.pressed.connect(_fire_missile)
	$Controls/TiltButton.button_down.connect(helicopter.set_tilt_held.bind(true))
	$Controls/TiltButton.button_up.connect(helicopter.set_tilt_held.bind(false))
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
	enemy_director.stop()
	helicopter.set_primary_held(false)
	helicopter.set_tilt_held(false)
	touch_actions_by_id.clear()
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


func _restart_mission() -> void:
	state = "playing"
	get_tree().paused = false
	menu.visible = false
	hud.visible = true
	controls.visible = true
	world.visible = true
	score = 0
	player_cash = 5.0
	enemy_cash = 14.0
	funds_changed.emit(0, player_cash)
	funds_changed.emit(1, enemy_cash)
	enemy_director.reset()
	income_timer = INCOME_INTERVAL
	service_timer = 0.0
	needs_service = false
	mission_time = 0.0
	stats = {"created": 0, "lost": 0, "destroyed": 0, "captured": 0, "bunkers_lost": 0, "supplies": 0.0}
	messages.clear()
	$HUD/MessageLog.text = ""
	player_spawn_counts.clear()
	enemy_spawn_counts.clear()
	spawn_cooldowns.clear()
	player_spawn_history.clear()
	enemy_spawn_history.clear()
	player_auto_spawn_timer = player_auto_deploy_interval
	for container in [battle_units, projectiles, soldiers]:
		for node in container.get_children():
			container.remove_child(node)
			node.queue_free()
	for bunker in get_tree().get_nodes_in_group("bunkers"):
		bunker.reset()
	helicopter.global_position = Vector2(PAD_X, 360)
	helicopter.velocity = Vector2.ZERO
	helicopter.health = helicopter.max_health
	helicopter.ammo = helicopter.max_missiles
	helicopter.destroyed_state = false
	helicopter.flight_state = helicopter.FlightState.FLYING
	helicopter.visible = true
	helicopter.primary_held = false
	helicopter.tilt_held = false
	touch_actions_by_id.clear()
	if not helicopter.is_in_group("battle_units"):
		helicopter.add_to_group("battle_units")
	helicopter.facing = 1.0
	helicopter.passengers.clear()
	player_hq.reset_hq()
	enemy_hq.reset_hq()
	helicopter.health_changed.emit(helicopter.health)
	helicopter.passengers_changed.emit(0)

	for _index in range(3):
		_spawn_random_unit(false)
	pause_menu.visible = false
	result_menu.visible = false
	deploy_menu.visible = false
	_update_hud()
	enemy_director.start()


func _toggle_pause() -> void:
	if state == "playing":
		state = "paused"
		helicopter.set_primary_held(false)
		helicopter.set_tilt_held(false)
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
	if helicopter.flight_state == helicopter.FlightState.RESPAWNING:
		$Controls/StatusLabel.text = "HELICOPTER LOST — RESPAWNING %.1f" % helicopter.respawn_timer
	damage_timer -= delta
	if damage_timer <= 0.0:
		damage_timer = 1.25
		_check_enemy_damage()
	player_auto_spawn_timer -= delta
	if player_auto_spawn_timer <= 0.0:
		player_auto_spawn_timer = player_auto_deploy_interval
		_spawn_random_unit(true)
	for key in spawn_cooldowns.keys():
		spawn_cooldowns[key] = maxf(0.0, float(spawn_cooldowns[key]) - delta)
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


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed and touch_actions_by_id.has(event.index):
		var action_name: String = touch_actions_by_id[event.index]
		_end_touch_action(action_name)
		touch_actions_by_id.erase(event.index)
		get_viewport().set_input_as_handled()
		return
	if state != "playing" or not controls.visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var action_name := _touch_action_at(event.position)
			if action_name.is_empty():
				return
			touch_actions_by_id[event.index] = action_name
			_begin_touch_action(action_name)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and touch_actions_by_id.has(event.index):
		get_viewport().set_input_as_handled()


func _touch_action_at(position: Vector2) -> String:
	for action_name in ["TiltButton", "FireButton", "MissileButton", "PickupButton", "UnloadButton", "ParachuteButton", "DeployButton"]:
		var button: Control = $Controls.get_node(action_name)
		if button.visible and button.get_global_rect().has_point(position):
			return action_name
	return ""


func _begin_touch_action(action_name: String) -> void:
	match action_name:
		"TiltButton":
			helicopter.set_tilt_held(true)
		"FireButton":
			helicopter.set_primary_held(true)
		"MissileButton":
			_fire_missile()
		"PickupButton":
			_pickup()
		"UnloadButton":
			_unload()
		"ParachuteButton":
			_deploy_parachute()
		"DeployButton":
			_toggle_deploy_menu()


func _end_touch_action(action_name: String) -> void:
	if action_name == "TiltButton":
		helicopter.set_tilt_held(false)
	elif action_name == "FireButton":
		helicopter.set_primary_held(false)


func _pay_income() -> void:
	var mine := 0.5
	var theirs := 0.5
	for bunker in get_tree().get_nodes_in_group("bunkers"):
		if bunker.holder == 1:
			mine += bunker.income_value()
		elif bunker.holder == -1:
			theirs += bunker.income_value()
	player_cash = snappedf(player_cash + mine, 0.5)
	enemy_cash = snappedf(enemy_cash + theirs, 0.5)
	funds_changed.emit(0, player_cash)
	funds_changed.emit(1, enemy_cash)
	stats.supplies += mine


func is_on_pad() -> bool:
	return helicopter.flight_state == helicopter.FlightState.LANDED and (
		absf(helicopter.global_position.x - PAD_X) < helicopter.service_radius
		or absf(helicopter.global_position.x - PLAYER_HQ_X) < helicopter.service_radius
	)


func _service_helicopter(delta: float) -> void:
	if not is_on_pad():
		return
	if helicopter.ammo < helicopter.max_missiles or helicopter.health < helicopter.max_health:
		needs_service = true
		service_timer -= delta
		if service_timer <= 0.0:
			service_timer = 1.0
			helicopter.ammo = mini(helicopter.ammo + 1, helicopter.max_missiles)
			helicopter.health = mini(helicopter.health + ceili(helicopter.repair_per_second), helicopter.max_health)
			helicopter.health_changed.emit(helicopter.health)
	elif needs_service:
		needs_service = false
		_announce("REARMED")


func _check_headquarters() -> void:
	if enemy_hq.destroyed_state:
		_complete_mission()
	elif player_hq.destroyed_state:
		_show_game_over("COMMAND CENTER LOST")


func _enemy_needs_anti_air() -> bool:
	if helicopter.flight_state == helicopter.FlightState.RESPAWNING:
		return false
	if absf(helicopter.global_position.x - ENEMY_HQ_X) <= anti_air_alert_radius:
		return true
	for unit in battle_units.get_children():
		if not unit.friendly and not unit.destroyed_state and absf(unit.global_position.x - helicopter.global_position.x) <= anti_air_unit_radius:
			return true
	return false


func _on_enemy_wave_requested(_wave_number: int) -> void:
	if _enemy_needs_anti_air() and enemy_cash >= _unit_cost("spaag") and _can_spawn("spaag", false):
		if _spawn_unit("spaag", false):
			enemy_cash = snappedf(enemy_cash - _unit_cost("spaag"), 0.5)
			funds_changed.emit(1, enemy_cash)
		return
	_spawn_random_unit(false)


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
			var can_target_player_layer := bool(unit.unit_data.get("can_target_air")) if helicopter.airborne else bool(unit.unit_data.get("can_target_ground"))
			if not can_target_player_layer:
				continue
			if helicopter.global_position.distance_to(unit.global_position) < 100.0:
				helicopter.take_damage(8)
				return
			if unit.unit_type == "spaag" and helicopter.airborne and helicopter.global_position.distance_to(unit.global_position) < unit.attack_range:
				helicopter.take_damage(6)
				return


func _toggle_deploy_menu() -> void:
	if state == "playing":
		deploy_menu.visible = not deploy_menu.visible


func _buy_unit(unit_type: String) -> void:
	if state != "playing":
		return
	var price := _unit_cost(unit_type)
	if player_cash < price:
		$Controls/StatusLabel.text = "NOT ENOUGH CASH FOR %s" % ECONOMY.display_name(unit_type)
		return
	if not _can_spawn(unit_type, true):
		$Controls/StatusLabel.text = "%s MISSION LIMIT REACHED" % ECONOMY.display_name(unit_type)
		return
	if _spawn_unit(unit_type, true):
		player_cash = snappedf(player_cash - price, 0.5)
		funds_changed.emit(0, player_cash)
		$Controls/StatusLabel.text = "%s DEPLOYED" % ECONOMY.display_name(unit_type)
		_update_hud()


func _spawn_random_unit(friendly: bool) -> void:
	var budget: float = player_cash if friendly else enemy_cash
	var history: Array[String] = player_spawn_history if friendly else enemy_spawn_history
	var affordable: Array[String] = []
	for unit_type in ECONOMY.UNITS:
		if _unit_cost(unit_type) <= budget and _can_spawn(unit_type, friendly):
			affordable.append(unit_type)
	if affordable.is_empty():
		return

	var varied: Array[String] = affordable.duplicate()
	if history.size() >= 2 and history[-1] == history[-2] and varied.size() > 1:
		varied.erase(history[-1])
	var unit_type: String = varied[randi_range(0, varied.size() - 1)]
	var cost := _unit_cost(unit_type)
	if _spawn_unit(unit_type, friendly):
		if friendly:
			player_cash = snappedf(player_cash - cost, 0.5)
			player_spawn_history.append(unit_type)
			funds_changed.emit(0, player_cash)
		else:
			enemy_cash = snappedf(enemy_cash - cost, 0.5)
			enemy_spawn_history.append(unit_type)
			funds_changed.emit(1, enemy_cash)
		_update_hud()


func _can_spawn(unit_type: String, friendly: bool, enforce_cooldown: bool = true) -> bool:
	var counts: Dictionary = player_spawn_counts if friendly else enemy_spawn_counts
	if enforce_cooldown and float(spawn_cooldowns.get("%d:%s" % [0 if friendly else 1, unit_type], 0.0)) > 0.0:
		return false
	if unit_type == "fighter":
		return int(counts.get(unit_type, 0)) < 2
	if unit_type == "helicopter":
		return int(counts.get(unit_type, 0)) < 3
	return true


func _unit_cost(unit_type: String) -> float:
	var data: Variant = UNIT_CATALOG.get_unit(unit_type)
	return float(data.get("cost")) if data != null else INF


func _spawn_unit(unit_type: String, friendly: bool, at_x: float = -1.0, ignore_cooldown: bool = false) -> bool:
	if not _can_spawn(unit_type, friendly, not ignore_cooldown):
		return false
	var unit: Node2D = BATTLE_UNIT_SCENE.instantiate()
	unit.unit_type = unit_type
	unit.friendly = friendly
	unit.unit_data = UNIT_CATALOG.get_unit(unit_type)
	var spawn_x := at_x
	if spawn_x < 0.0:
		spawn_x = PLAYER_HQ_X + 80.0 if friendly else ENEMY_HQ_X - 100.0
	if int(unit.unit_data.get("unit_layer")) == UnitData.UnitLayer.AIR:
		unit.global_position = Vector2(spawn_x, randf_range(210.0, 500.0))
	else:
		unit.global_position = Vector2(spawn_x, GROUND_Y)
	battle_units.add_child(unit)
	var counts: Dictionary = player_spawn_counts if friendly else enemy_spawn_counts
	counts[unit_type] = int(counts.get(unit_type, 0)) + 1
	if not ignore_cooldown:
		spawn_cooldowns["%d:%s" % [0 if friendly else 1, unit_type]] = float(unit.unit_data.get("spawn_cooldown"))
	if friendly:
		stats.created += 1
	unit_deployed.emit(unit, 0 if friendly else 1)
	return true


func spawn_unit_projectile(
	shooter: Node2D,
	target: Node2D,
	damage: int,
	friendly: bool,
	projectile_speed: float = 470.0,
	weapon_type: String = "unit"
) -> void:
	if not is_instance_valid(target) or target.destroyed_state:
		return
	var projectile: Node2D = PROJECTILE_SCENE.instantiate()
	projectile.target = target
	projectile.damage = damage
	projectile.speed = projectile_speed
	projectile.weapon_type = weapon_type
	projectile.attacker_is_friendly = friendly
	projectile.attacker_team = 0 if friendly else 1
	projectile.projectile_color = Color(0.92, 0.83, 0.51, 1) if friendly else Color(0.91, 0.55, 0.40, 1)
	projectiles.add_child(projectile)
	projectile.global_position = shooter.global_position


func _on_helicopter_weapon_fired(origin: Vector2, direction: Vector2, weapon_type: String, damage: int) -> void:
	var projectile: Node2D = MISSILE_SCENE.instantiate() if weapon_type == "missile" else PROJECTILE_SCENE.instantiate()
	projectiles.add_child(projectile)
	projectile.launch(origin, direction, weapon_type, damage, helicopter.primary_projectile_speed if weapon_type == "bullet" else 420.0, 0)
	if weapon_type == "missile":
		$HUD/PassengerLabel.text = "! %02d    ^ %d/%d" % [helicopter.ammo, helicopter.passengers.size(), helicopter.max_passengers]


func _fire_missile() -> void:
	if helicopter.fire_missile():
		$Controls/StatusLabel.text = "MISSILE AWAY"
	else:
		$Controls/StatusLabel.text = "MISSILES RELOADING — LAND AT PLAYER HQ"


func _on_headquarters_destroyed(team_id: int) -> void:
	if team_id == 1:
		_complete_mission()
	else:
		_show_game_over("COMMAND CENTER LOST")


func _on_headquarters_damaged(_team_id: int, _amount: int) -> void:
	camera.add_shake(0.5)


func award_unit_bounty(unit_type: String, killer_is_friendly: bool) -> void:
	var unit_data: Variant = UNIT_CATALOG.get_unit(unit_type)
	if unit_data == null:
		return
	var reward: float = float(unit_data.get("kill_reward"))
	if killer_is_friendly:
		stats.destroyed += 1
		stats.supplies += reward
		player_cash = snappedf(player_cash + reward, 0.5)
		funds_changed.emit(0, player_cash)
		score += int(reward * 100.0)
		$Controls/StatusLabel.text = "%s DESTROYED +$%.1f" % [ECONOMY.display_name(unit_type), reward]
	else:
		stats.lost += 1
		enemy_cash = snappedf(enemy_cash + reward, 0.5)
		funds_changed.emit(1, enemy_cash)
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
	funds_changed.emit(0, player_cash)
	var soldier: Node2D = SOLDIER_SCENE.instantiate()
	soldiers.add_child(soldier)
	soldier.landed.connect(_on_soldier_landed)
	soldier.board()
	helicopter.add_passenger(soldier)
	$Controls/StatusLabel.text = "SOLDIER ON BOARD"


func _on_soldier_landed(soldier: Node2D) -> void:
	_spawn_unit("m4_infantry", true, soldier.global_position.x, true)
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
		$Controls/StatusLabel.text = "HELICOPTER DESTROYED — RESPAWNING"


func _on_funds_changed(team_id: int, balance: float) -> void:
	if team_id == 0:
		$HUD/MoneyLabel.text = "$%.1f" % balance


func _on_passengers_changed(count: int) -> void:
	$HUD/PassengerLabel.text = "! %02d    ^ %d/%d" % [helicopter.ammo, count, helicopter.max_passengers]


func _update_hud() -> void:
	$HUD/ObjectiveLabel.text = "ENEMY HQ %d/%d   |   PLAYER HQ %d/%d" % [enemy_hq.hp, enemy_hq.max_hp, player_hq.hp, player_hq.max_hp]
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
	if state == "complete" or state == "gameover":
		return
	state = "complete"
	enemy_director.stop()
	helicopter.set_primary_held(false)
	helicopter.set_tilt_held(false)
	touch_actions_by_id.clear()
	mission_finished.emit(true)
	score += 1000
	if score > best_score:
		best_score = score
		_save()
	result_menu.visible = true
	controls.visible = false
	deploy_menu.visible = false
	$ResultMenu/ResultLabel.text = _result_report("VICTORY  -  RANK %d/3" % mission_rank())


func _show_game_over(title: String = "HELICOPTER LOST") -> void:
	if state == "complete" or state == "gameover":
		return
	state = "gameover"
	enemy_director.stop()
	helicopter.set_primary_held(false)
	helicopter.set_tilt_held(false)
	touch_actions_by_id.clear()
	mission_finished.emit(false)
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
