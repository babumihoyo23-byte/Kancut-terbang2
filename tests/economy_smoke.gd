extends SceneTree

const ECONOMY := preload("res://scripts/systems/battle_economy.gd")
const UNIT_CATALOG := preload("res://scripts/systems/unit_catalog.gd")
const MAIN_SCENE := preload("res://scenes/main/main.tscn")

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	assert_equal(float(ECONOMY.UNITS["m4_infantry"].cost), 0.5, "M4 spawn cost")
	assert_equal(float(ECONOMY.UNITS["bazooka_infantry"].reward), 1.0, "Bazooka bounty")
	assert_equal(float(ECONOMY.UNITS["light_tank"].reward), 3.0, "Light tank bounty")
	assert_equal(float(ECONOMY.UNITS["medium_tank"].reward), 4.0, "Medium tank bounty")
	assert_equal(float(ECONOMY.UNITS["heavy_tank"].reward), 5.0, "Heavy tank bounty")
	assert_equal(float(ECONOMY.UNITS["spaag"].reward), 3.0, "SPAAG bounty")
	assert_equal(float(ECONOMY.UNITS["fighter"].reward), 5.0, "Fighter bounty")
	assert_equal(float(ECONOMY.UNITS["helicopter"].reward), 4.0, "Helicopter bounty")
	assert_equal(float(ECONOMY.UNITS["light_tank"].cost), 2.0, "Light tank spawn cost")
	assert_equal(float(ECONOMY.UNITS["medium_tank"].cost), 3.0, "Medium tank spawn cost")
	assert_equal(float(ECONOMY.UNITS["heavy_tank"].cost), 4.0, "Heavy tank spawn cost")
	assert_equal(float(ECONOMY.UNITS["spaag"].cost), 3.0, "SPAAG spawn cost")
	assert_equal(float(UNIT_CATALOG.get_unit("m4_infantry").get("cost")), 0.5, "UnitData owns infantry price")
	assert_equal(int(UNIT_CATALOG.get_unit("heavy_tank").get("armor_type")), UnitData.ArmorType.ARMORED_TANK, "Tank data declares armored type")
	assert_true(bool(UNIT_CATALOG.get_unit("spaag").get("can_target_air")), "SPAAG data allows air targeting")

	var main: Node = MAIN_SCENE.instantiate()
	root.add_child(main)
	await process_frame
	main._start_mission()
	assert_equal(main.enemy_spawn_history.size(), 3, "Random enemy opening wave")
	assert_true(main.enemy_spawn_history[0] != main.enemy_spawn_history[1] or main.enemy_spawn_history[1] != main.enemy_spawn_history[2], "Opening wave has varied units")
	var spaag_count: int = int(main.enemy_spawn_counts.get("spaag", 0))
	main.helicopter.global_position.x = main.ENEMY_HQ_X
	main.spawn_cooldowns.erase("1:spaag")
	main._on_enemy_wave_requested(1)
	assert_true(int(main.enemy_spawn_counts.get("spaag", 0)) == spaag_count + 1, "Enemy Director prioritizes SPAAG near enemy HQ")
	await _test_helicopter_controls(main)

	main._buy_unit("m4_infantry")
	assert_equal(main.player_cash, 4.5, "Buying infantry spends half a credit")
	assert_equal(int(main.player_spawn_counts["m4_infantry"]), 1, "Purchased infantry deploys")
	main.player_auto_spawn_timer = 0.01
	main._process(0.02)
	assert_true(not main.player_spawn_history.is_empty(), "Player HQ automatically deploys affordable units")

	var fighter_stats: Dictionary = ECONOMY.UNITS["fighter"]
	main.player_spawn_counts["fighter"] = 2
	assert_true(not main._can_spawn("fighter", true), "Fighter mission limit")
	main.player_spawn_counts["helicopter"] = 3
	assert_true(not main._can_spawn("helicopter", true), "Helicopter mission limit")
	assert_equal(float(fighter_stats.cost), 5.0, "Air-unit cost follows its bounty")

	var helicopter: CharacterBody2D = main.helicopter
	assert_true(helicopter.airborne, "Player helicopter is classified as an air target")
	helicopter.global_position = Vector2(420.0, 360.0)
	helicopter.facing = 1.0
	helicopter.visual.rotation = 0.0
	var firing_target: Node2D = load("res://scenes/vehicles/battle_unit.tscn").instantiate()
	firing_target.unit_type = "light_tank"
	firing_target.friendly = false
	main.battle_units.add_child(firing_target)
	firing_target.global_position = helicopter.global_position + Vector2(90.0, 0.0)
	await process_frame
	var tank_health: int = firing_target.health
	helicopter.weapon_fired.emit(helicopter.global_position, Vector2.RIGHT, "bullet", helicopter.primary_damage)
	await create_timer(0.2).timeout
	assert_true(tank_health - firing_target.health > 0 and tank_health - firing_target.health <= 4, "Machine gun damage is reduced against armor")
	assert_true(helicopter.fire_missile(), "Missiles fire without target acquisition")
	await create_timer(0.3).timeout
	assert_true(firing_target.destroyed_state, "Missile is effective against armored vehicles")

	var target: Node2D = load("res://scenes/vehicles/battle_unit.tscn").instantiate()
	target.unit_type = "heavy_tank"
	target.friendly = false
	main.battle_units.add_child(target)
	target.global_position = main.helicopter.global_position + Vector2(25, 0)
	target.health = 1
	var cash_before: float = main.player_cash
	main.spawn_unit_projectile(main.helicopter, target, 1, true)
	target.global_position = main.helicopter.global_position + Vector2(25.0, 0.0)
	for _frame in range(8):
		await process_frame
	assert_true(target.destroyed_state, "Projectile destroys its target")
	assert_equal(main.player_cash, cash_before + 5.0, "Heavy tank kill awards five credits")

	main._start_mission()
	await process_frame
	main._pickup()
	main._pickup()
	assert_equal(main.helicopter.passengers.size(), 0, "Cannot board away from the pad")
	main.helicopter.global_position = Vector2(main.PAD_X, 600)
	main.helicopter.flight_state = main.helicopter.FlightState.LANDED
	main._pickup()
	assert_equal(main.helicopter.passengers.size(), 1, "Board a soldier on the pad")
	var bunker: Node2D = main.get_node("World/Bunker1")
	main.helicopter.global_position = Vector2(bunker.global_position.x, 600)
	main._unload()
	assert_equal(main.helicopter.passengers.size(), 0, "Soldier leaves the helicopter")
	bunker._process(4.0)
	assert_equal(bunker.holder, 1, "Infantry captures the bunker")
	assert_equal(bunker.garrison, 1, "Capturing infantry is consumed into the bunker")
	main.spawn_cooldowns.erase("0:m4_infantry")
	main._spawn_unit("m4_infantry", true, bunker.global_position.x + 8.0)
	main._spawn_unit("bazooka_infantry", true, bunker.global_position.x + 12.0)
	bunker._process(0.1)
	bunker._process(0.1)
	assert_equal(bunker.garrison, 3, "Bunker stacks up to three infantry")
	var money: float = main.player_cash
	main._pay_income()
	assert_equal(main.player_cash, money + 2.0, "Bunker garrison increases passive income")

	main.helicopter.global_position = Vector2(main.PAD_X, 600)
	main.helicopter.flight_state = main.helicopter.FlightState.LANDED
	main.helicopter.ammo = 0
	for _step in range(30):
		main._service_helicopter(0.25)
	assert_equal(main.helicopter.ammo, main.helicopter.max_missiles, "Pad rearms the helicopter")

	main.enemy_hq.take_damage(9999, true)
	assert_true(main.state == "complete", "Tank at enemy command center wins")

	main._start_mission()
	await process_frame
	main.player_hq.take_damage(9999, false)
	assert_true(main.state == "gameover", "Enemy tank at our command center loses")

	main._start_mission()
	var respawning_heli: CharacterBody2D = main.helicopter
	respawning_heli.respawn_delay = 0.05
	respawning_heli.take_damage(999, false)
	assert_equal(int(respawning_heli.flight_state), int(respawning_heli.FlightState.RESPAWNING), "Destroyed helicopter enters respawn state")
	await create_timer(0.15).timeout
	assert_true(respawning_heli.health == respawning_heli.max_health and respawning_heli.flight_state == respawning_heli.FlightState.LANDED, "Helicopter returns to Player HQ after respawn")

	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("Economy smoke tests passed.")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _test_helicopter_controls(main: Node) -> void:
	var helicopter: CharacterBody2D = main.helicopter
	var fire_button: Control = main.get_node("Controls/FireButton")
	var tilt_button: Control = main.get_node("Controls/TiltButton")
	var fire_touch := InputEventScreenTouch.new()
	fire_touch.index = 10
	fire_touch.pressed = true
	fire_touch.position = fire_button.get_global_rect().get_center()
	main._input(fire_touch)
	var tilt_touch := InputEventScreenTouch.new()
	tilt_touch.index = 11
	tilt_touch.pressed = true
	tilt_touch.position = tilt_button.get_global_rect().get_center()
	main._input(tilt_touch)
	assert_true(helicopter.primary_held and helicopter.tilt_held, "Multi-touch can fire and tilt simultaneously")
	fire_touch.pressed = false
	main._input(fire_touch)
	tilt_touch.pressed = false
	main._input(tilt_touch)
	helicopter.global_position = Vector2(420.0, 360.0)
	helicopter.facing = -1.0
	helicopter.set_primary_held(true)
	helicopter.set_tilt_held(true)
	helicopter.set_joystick_input(Vector2.RIGHT)
	var previous_projectiles: int = main.projectiles.get_child_count()
	await create_timer(0.2).timeout
	assert_true(helicopter.velocity.x > 0.0, "Movement remains active while firing")
	assert_true(helicopter.visual.rotation > 0.0, "Tilt input pitches helicopter down")
	assert_true(main.projectiles.get_child_count() > previous_projectiles, "Primary weapon fires without selecting a target")
	helicopter.set_primary_held(false)
	helicopter.set_tilt_held(false)
	helicopter.set_joystick_input(Vector2.ZERO)
	helicopter.global_position.y = helicopter.landing_y
	helicopter.velocity = Vector2(0.0, 20.0)
	await create_timer(0.05).timeout
	assert_equal(int(helicopter.flight_state), int(helicopter.FlightState.LANDED), "Landing contact enters landed state")
	helicopter.set_joystick_input(Vector2.UP)
	await create_timer(0.05).timeout
	assert_equal(int(helicopter.flight_state), int(helicopter.FlightState.FLYING), "Up input takes off from landed state")
	helicopter.set_joystick_input(Vector2.ZERO)


func assert_true(value: bool, test_name: String) -> void:
	if not value:
		failures.append("%s failed" % test_name)


func assert_equal(actual: float, expected: float, test_name: String) -> void:
	if not is_equal_approx(actual, expected):
		failures.append("%s: expected %s, got %s" % [test_name, expected, actual])
