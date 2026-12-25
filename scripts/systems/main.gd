extends Node

const SAVE_PATH := "user://operation_iron_sky.cfg"
const TEAM := preload("res://scripts/systems/economy.gd")
const UNIT_CATALOG := preload("res://scripts/systems/unit_catalog.gd")
const PROJECTILE_SCENE := preload("res://scenes/effects/projectile.tscn")

enum MissionState { MENU, PLAYING, PAUSED, COMPLETE, GAME_OVER }

var state: MissionState = MissionState.MENU
var delivered: int = 0
var score: int = 0
var best_score: int = 0
var _last_ui_message: String = ""

@onready var world: Node2D = $World
@onready var helicopter: CharacterBody2D = $World/Helicopter
@onready var battle_units: Node2D = $World/BattleUnits
@onready var projectiles: Node2D = $World/Projectiles
@onready var soldiers: Node2D = $World/Soldiers
@onready var landing_zone: Area2D = $World/LandingZone
@onready var player_hq: Node2D = $World/PlayerHQ
@onready var enemy_hq: Node2D = $World/EnemyHQ
@onready var economy: Node = $Economy
@onready var unit_spawner: Node = $UnitSpawner
@onready var enemy_director: Node = $EnemyAIDirector
@onready var camera: Camera2D = $World/Helicopter/Camera2D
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
	$ResultMenu.process_mode = Node.PROCESS_MODE_ALWAYS
	unit_spawner.economy = economy
	unit_spawner.units_parent = battle_units
	enemy_director.economy = economy
	enemy_director.spawner = unit_spawner
	enemy_director.helicopter = helicopter

	joystick.joystick_changed.connect(helicopter.set_joystick_input)
	helicopter.health_changed.connect(_on_health_changed)
	helicopter.passengers_changed.connect(_on_passengers_changed)
	helicopter.ammo_changed.connect(_on_ammo_changed)
	helicopter.flight_state_changed.connect(_on_flight_state_changed)
	helicopter.projectile_requested.connect(_on_helicopter_projectile_requested)
	helicopter.respawn_timer_changed.connect(_on_respawn_timer_changed)
	helicopter.primary_locked_changed.connect(_on_primary_locked_changed)
	economy.funds_changed.connect(_on_funds_changed)
	economy.bounty_paid.connect(_on_bounty_paid)
	unit_spawner.unit_spawned.connect(_on_unit_spawned)
	unit_spawner.spawn_rejected.connect(_on_spawn_rejected)
	player_hq.health_changed.connect(_on_hq_health_changed)
	enemy_hq.health_changed.connect(_on_hq_health_changed)
	player_hq.damaged.connect(_on_hq_damaged)
	enemy_hq.damaged.connect(_on_hq_damaged)
	player_hq.destroyed.connect(_on_hq_destroyed)
	enemy_hq.destroyed.connect(_on_hq_destroyed)

	$HUD/PauseButton.pressed.connect(_toggle_pause)
	$Controls/PickupButton.pressed.connect(_pickup)
	$Controls/UnloadButton.pressed.connect(_unload)
	$Controls/ParachuteButton.pressed.connect(_deploy_parachute)
	$Controls/FireButton.button_down.connect(helicopter.set_primary_held.bind(true))
	$Controls/FireButton.button_up.connect(helicopter.set_primary_held.bind(false))
	$Controls/SecondaryButton.pressed.connect(_fire_secondary_weapon)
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
	economy.reset()
	_show_main_menu()


func _show_main_menu() -> void:
	state = MissionState.MENU
	enemy_director.stop()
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
	state = MissionState.PLAYING
	get_tree().paused = false
	enemy_director.start()


func _restart_mission() -> void:
	get_tree().paused = false
	state = MissionState.PLAYING
	menu.visible = false
	hud.visible = true
	controls.visible = true
	world.visible = true
	enemy_director.start()
	delivered = 0
	score = 0
	unit_spawner.reset()
	enemy_director.reset()
	for unit in battle_units.get_children():
		unit.remove_from_group("battle_units")
		unit.queue_free()
	for projectile in projectiles.get_children():
		projectile.queue_free()
	helicopter.global_position = Vector2(180, 360)
	helicopter.velocity = Vector2.ZERO
	helicopter.health = helicopter.max_health
	helicopter.destroyed_state = false
	helicopter.visible = true
	helicopter.secondary_ammo = helicopter.secondary_capacity
	helicopter._set_flight_state(helicopter.FlightState.FLYING)
	if not helicopter.is_in_group("battle_units"):
		helicopter.add_to_group("battle_units")
	helicopter.passengers.clear()
	helicopter.health_changed.emit(helicopter.health)
	helicopter.passengers_changed.emit(0)
	helicopter.ammo_changed.emit(helicopter.secondary_ammo, helicopter.secondary_capacity)
	helicopter.set_primary_held(false)

	player_hq.reset_hq()
	enemy_hq.reset_hq()
	economy.reset()

	var positions := [Vector2(330, 650), Vector2(370, 650), Vector2(410, 650)]
	for index in range(soldiers.get_child_count()):
		var soldier: Node = soldiers.get_child(index)
		soldier.mode = 0
		soldier.visible = true
		soldier.set_physics_process(true)
		soldier.global_position = positions[index]
		soldier.set_collision_layer_value(2, true)

	unit_spawner.request_spawn("m4_infantry", TEAM.PLAYER_TEAM)
	unit_spawner.request_spawn("bazooka_infantry", TEAM.PLAYER_TEAM)
	for _index in range(3):
		_spawn_random_enemy_unit()

	pause_menu.visible = false
	result_menu.visible = false
	deploy_menu.visible = false
	_update_hud()


func _spawn_random_enemy_unit() -> void:
	var affordable: Array[String] = []
	for unit_id in UNIT_CATALOG.UNITS:
		var data: UnitData = UNIT_CATALOG.get_unit(unit_id)
		if data != null and economy.can_afford(TEAM.ENEMY_TEAM, data.cost):
			if unit_spawner.get_cooldown_remaining(unit_id, TEAM.ENEMY_TEAM) <= 0.0:
				if data.spawn_limit_per_mission == 0 or unit_spawner.get_mission_spawn_count(unit_id, TEAM.ENEMY_TEAM) < data.spawn_limit_per_mission:
					affordable.append(unit_id)
	if not affordable.is_empty():
		unit_spawner.request_spawn(affordable[randi_range(0, affordable.size() - 1)], TEAM.ENEMY_TEAM)


func _toggle_pause() -> void:
	if state == MissionState.PLAYING:
		state = MissionState.PAUSED
		get_tree().paused = true
		pause_menu.visible = true
		deploy_menu.visible = false
	elif state == MissionState.PAUSED:
		state = MissionState.PLAYING
		get_tree().paused = false
		pause_menu.visible = false


func _toggle_deploy_menu() -> void:
	if state == MissionState.PLAYING:
		deploy_menu.visible = not deploy_menu.visible


func _buy_unit(unit_id: String) -> void:
	if state != MissionState.PLAYING:
		return
	unit_spawner.request_spawn(unit_id, TEAM.PLAYER_TEAM)


func _on_spawn_rejected(_team_id: int, unit_id: String, reason: String) -> void:
	$Controls/StatusLabel.text = "%s: %s" % [unit_id.to_upper().replace("_", " "), reason.to_upper()]


func _on_unit_spawned(unit: Node2D, _team_id: int) -> void:
	unit.destroyed.connect(_on_unit_destroyed)


func _on_unit_destroyed(unit: Node2D, killer_is_friendly: bool) -> void:
	var killer_team: int = unit.team_id if killer_is_friendly else 1 - unit.team_id
	if unit.unit_data != null:
		economy.award_bounty(killer_team, unit.unit_data.unit_name, unit.unit_data.kill_reward)
	camera.add_shake(0.22)


func _on_bounty_paid(team_id: int, unit_name: String, amount: float) -> void:
	if team_id == TEAM.PLAYER_TEAM:
		$Controls/StatusLabel.text = "%s DESTROYED  +$%.1f" % [unit_name.to_upper(), amount]


func _on_funds_changed(team_id: int, funds: float) -> void:
	if team_id == TEAM.PLAYER_TEAM:
		$HUD/MoneyLabel.text = "FUNDS $%.1f" % funds
	_update_hud()


func _on_helicopter_projectile_requested(origin: Vector2, target: Node2D, damage: int, secondary: bool) -> void:
	_spawn_projectile(origin, target, damage, TEAM.PLAYER_TEAM, 560.0 if secondary else 730.0)


func spawn_unit_projectile(shooter: Node2D, target: Node2D, damage: int, friendly: bool, projectile_speed: float = 470.0) -> void:
	var team_id := TEAM.PLAYER_TEAM if friendly else TEAM.ENEMY_TEAM
	_spawn_projectile(shooter.global_position, target, damage, team_id, projectile_speed)


func _spawn_projectile(origin: Vector2, target: Node2D, damage: int, team_id: int, projectile_speed: float) -> void:
	if not is_instance_valid(target) or target.destroyed_state:
		return
	var projectile: Node2D = PROJECTILE_SCENE.instantiate()
	projectile.target = target
	projectile.damage = damage
	projectile.attacker_team = team_id
	projectile.projectile_color = Color(0.92, 0.83, 0.51, 1) if team_id == TEAM.PLAYER_TEAM else Color(0.91, 0.55, 0.40, 1)
	projectile.speed = projectile_speed
	projectiles.add_child(projectile)
	projectile.global_position = origin


func _fire_secondary_weapon() -> void:
	if helicopter.try_secondary_fire():
		$Controls/StatusLabel.text = "SECONDARY MISSILE FIRED"
	elif helicopter.secondary_ammo <= 0:
		$Controls/StatusLabel.text = "NO MISSILES: LAND AT PLAYER HQ TO REARM"
	else:
		$Controls/StatusLabel.text = "SECONDARY WEAPON RELOADING"


func _pickup() -> void:
	if state != MissionState.PLAYING:
		return
	if not helicopter.can_add_passenger():
		$Controls/StatusLabel.text = "PASSENGER LIMIT REACHED"
		return
	var nearest: Node2D
	var nearest_distance := 85.0
	for soldier in soldiers.get_children():
		if soldier.mode == 0 or soldier.mode == 2:
			var distance: float = helicopter.global_position.distance_to(soldier.global_position)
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
	if state != MissionState.PLAYING:
		return
	if helicopter.flight_state != helicopter.FlightState.LANDED or not landing_zone.is_helicopter_inside(helicopter):
		$Controls/StatusLabel.text = "LAND AT THE MARKED DROP ZONE"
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
		_update_hud()


func _deploy_parachute() -> void:
	if state != MissionState.PLAYING or helicopter.passengers.is_empty():
		$Controls/StatusLabel.text = "NO SOLDIERS ON BOARD"
		return
	if helicopter.global_position.y > 470.0:
		$Controls/StatusLabel.text = "CLIMB BEFORE PARACHUTE DEPLOY"
		return
	var soldier: Node = helicopter.unload_one()
	soldier.deploy_from(helicopter.global_position + Vector2(0, 20))
	score += 150


func _on_health_changed(value: int) -> void:
	$HUD/HealthLabel.text = "HEALTH %d" % value
	if value <= 0:
		$Controls/StatusLabel.text = "HELICOPTER DOWN — RETURNING IN %.0f" % helicopter.respawn_delay


func _on_passengers_changed(count: int) -> void:
	$HUD/PassengerLabel.text = "SOLDIERS %d / %d" % [count, helicopter.max_passengers]


func _on_ammo_changed(current: int, capacity: int) -> void:
	$HUD/AmmoLabel.text = "MISSILES %d / %d" % [current, capacity]


func _on_primary_locked_changed(locked: bool) -> void:
	if locked:
		$Controls/StatusLabel.text = "GUN OVERHEATED — RELEASE FIRE TO COOL"


func _on_flight_state_changed(flight_state: int) -> void:
	if flight_state == helicopter.FlightState.LANDED:
		$Controls/StatusLabel.text = "LANDED — UP TO TAKE OFF"
	elif flight_state == helicopter.FlightState.FLYING:
		$Controls/StatusLabel.text = "FLYING"


func _on_respawn_timer_changed(seconds_remaining: float) -> void:
	var respawn_label: Label = $Controls/RespawnLabel
	respawn_label.text = "HELICOPTER REDEPLOYING %.1f" % seconds_remaining if seconds_remaining > 0.0 else ""


func _on_hq_health_changed(team_id: int, health: int, max_hp: int) -> void:
	var label: String = "PLAYER HQ" if team_id == TEAM.PLAYER_TEAM else "ENEMY HQ"
	$HUD/ObjectiveLabel.text = "%s %d / %d" % [label, health, max_hp]


func _on_hq_damaged(_team_id: int, _amount: int) -> void:
	camera.add_shake(0.65)


func _on_hq_destroyed(team_id: int) -> void:
	enemy_director.stop()
	if team_id == TEAM.ENEMY_TEAM:
		_complete_mission()
	else:
		_show_game_over()


func _update_hud() -> void:
	if not is_node_ready():
		return
	$HUD/ScoreLabel.text = "SCORE %04d" % score
	$HUD/HealthLabel.text = "HEALTH %d" % helicopter.health
	$HUD/PassengerLabel.text = "SOLDIERS %d / %d" % [helicopter.passengers.size(), helicopter.max_passengers]
	$HUD/MoneyLabel.text = "FUNDS $%.1f" % economy.player_funds
	if state == MissionState.PLAYING:
		$HUD/ObjectiveLabel.text = "DESTROY ENEMY HQ  %d / %d" % [enemy_hq.max_hp - enemy_hq.hp, enemy_hq.max_hp]


func _complete_mission() -> void:
	state = MissionState.COMPLETE
	get_tree().paused = true
	enemy_director.stop()
	score += 1000
	if score > best_score:
		best_score = score
		_save()
	result_menu.visible = true
	controls.visible = false
	deploy_menu.visible = false
	$ResultMenu/ResultLabel.text = "ENEMY HQ DESTROYED\nSCORE %04d" % score


func _show_game_over() -> void:
	state = MissionState.GAME_OVER
	get_tree().paused = true
	enemy_director.stop()
	result_menu.visible = true
	controls.visible = false
	deploy_menu.visible = false
	$ResultMenu/ResultLabel.text = "PLAYER HQ LOST\nSCORE %04d" % score


func _load_save() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		best_score = int(config.get_value("progress", "best_score", 0))


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "best_score", best_score)
	config.save(SAVE_PATH)
