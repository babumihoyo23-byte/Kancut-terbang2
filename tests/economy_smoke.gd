extends SceneTree

const UNIT_CATALOG := preload("res://scripts/systems/unit_catalog.gd")
const MAIN_SCENE := preload("res://scenes/main/main.tscn")
const PLAYER_TEAM := 0
const ENEMY_TEAM := 1

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	_test_unit_data()
	var main: Node = MAIN_SCENE.instantiate()
	root.add_child(main)
	await process_frame
	main._start_mission()
	await process_frame
	assert_equal(main.economy.player_funds, 4.0, "Opening player units spend one credit")
	assert_true(main.battle_units.get_child_count() >= 5, "Opening forces spawn for both teams")
	await _test_flight_state(main)
	_test_spawn_cooldown(main)
	_test_aircraft_limits(main)
	_test_bounty_and_respawn(main)
	_test_headquarters_service(main)
	_test_headquarters_win(main)

	paused = false
	main.enemy_director.stop()
	if failures.is_empty():
		print("Battlefield gameplay tests passed.")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _test_unit_data() -> void:
	assert_equal(UNIT_CATALOG.get_unit("m4_infantry").cost, 0.5, "M4 deployment cost")
	assert_equal(UNIT_CATALOG.get_unit("m4_infantry").kill_reward, 1.0, "M4 bounty")
	assert_equal(UNIT_CATALOG.get_unit("bazooka_infantry").cost, 0.5, "Bazooka deployment cost")
	assert_equal(UNIT_CATALOG.get_unit("bazooka_infantry").kill_reward, 1.0, "Bazooka bounty")
	assert_equal(UNIT_CATALOG.get_unit("light_tank").cost, 2.0, "Light tank deployment cost")
	assert_equal(UNIT_CATALOG.get_unit("light_tank").kill_reward, 3.0, "Light tank bounty")
	assert_equal(UNIT_CATALOG.get_unit("medium_tank").cost, 3.0, "Medium tank deployment cost")
	assert_equal(UNIT_CATALOG.get_unit("medium_tank").kill_reward, 4.0, "Medium tank bounty")
	assert_equal(UNIT_CATALOG.get_unit("heavy_tank").cost, 4.0, "Heavy tank deployment cost")
	assert_equal(UNIT_CATALOG.get_unit("heavy_tank").kill_reward, 5.0, "Heavy tank bounty")
	assert_equal(UNIT_CATALOG.get_unit("spaag").cost, 3.0, "SPAAG cost")
	assert_equal(UNIT_CATALOG.get_unit("spaag").kill_reward, 3.0, "SPAAG bounty")
	assert_equal(UNIT_CATALOG.get_unit("fighter").kill_reward, 5.0, "Fighter bounty")
	assert_equal(UNIT_CATALOG.get_unit("helicopter").kill_reward, 4.0, "Helicopter bounty")
	assert_equal(UNIT_CATALOG.get_unit("fighter").spawn_limit_per_mission, 2, "Fighter mission cap")
	assert_equal(UNIT_CATALOG.get_unit("helicopter").spawn_limit_per_mission, 3, "Helicopter mission cap")
	assert_true(UNIT_CATALOG.get_unit("spaag").can_target_air, "SPAAG targets air units")
	assert_true(not UNIT_CATALOG.get_unit("spaag").can_target_ground, "SPAAG does not target ground units")


func _test_flight_state(main: Node) -> void:
	var heli: CharacterBody2D = main.helicopter
	heli.global_position = Vector2(180.0, 640.0)
	heli.velocity = Vector2(0.0, 80.0)
	heli.set_joystick_input(Vector2.ZERO)
	await create_timer(0.25).timeout
	assert_equal(int(heli.flight_state), int(heli.FlightState.LANDED), "Ground contact lands helicopter")
	heli.set_joystick_input(Vector2.UP)
	await create_timer(0.1).timeout
	assert_equal(int(heli.flight_state), int(heli.FlightState.FLYING), "Up input takes off")
	heli.set_joystick_input(Vector2.ZERO)


func _test_spawn_cooldown(main: Node) -> void:
	var spawner: Node = main.unit_spawner
	assert_true(spawner.get_cooldown_remaining("m4_infantry", PLAYER_TEAM) > 0.0, "Spawn starts cooldown")
	assert_true(not spawner.request_spawn("m4_infantry", PLAYER_TEAM), "Cooldown rejects repeated spawn")


func _test_aircraft_limits(main: Node) -> void:
	var spawner: Node = main.unit_spawner
	main.economy.add_funds(PLAYER_TEAM, 30.0)
	for count in range(2):
		spawner._cooldowns["0:fighter"] = 0.0
		assert_true(spawner.request_spawn("fighter", PLAYER_TEAM), "Fighter %d spawns" % (count + 1))
	spawner._cooldowns["0:fighter"] = 0.0
	assert_true(not spawner.request_spawn("fighter", PLAYER_TEAM), "Third fighter exceeds mission cap")
	for count in range(3):
		spawner._cooldowns["0:helicopter"] = 0.0
		assert_true(spawner.request_spawn("helicopter", PLAYER_TEAM), "Support helicopter %d spawns" % (count + 1))
	spawner._cooldowns["0:helicopter"] = 0.0
	assert_true(not spawner.request_spawn("helicopter", PLAYER_TEAM), "Fourth helicopter exceeds mission cap")


func _test_bounty_and_respawn(main: Node) -> void:
	var heli: Node = main.helicopter
	var funds_before: float = main.economy.player_funds
	main.unit_spawner._cooldowns["1:heavy_tank"] = 0.0
	assert_true(main.unit_spawner.request_spawn("heavy_tank", ENEMY_TEAM), "Enemy heavy tank spawns")
	var enemy_tank: Node2D = main.battle_units.get_child(main.battle_units.get_child_count() - 1)
	await process_frame
	enemy_tank.take_damage(999, false)
	assert_equal(main.economy.player_funds, funds_before + 5.0, "Heavy tank destruction grants five credits")

	heli.respawn_delay = 0.05
	heli.take_damage(999, false)
	assert_equal(int(heli.flight_state), int(heli.FlightState.RESPAWNING), "Helicopter enters respawn state")
	await create_timer(0.15).timeout
	assert_equal(heli.health, heli.max_health, "Helicopter respawns with full health")
	assert_equal(int(heli.flight_state), int(heli.FlightState.FLYING), "Helicopter returns to flying state")


func _test_headquarters_service(main: Node) -> void:
	var heli: Node = main.helicopter
	heli.global_position = main.player_hq.global_position + Vector2(0.0, -10.0)
	heli._land()
	heli.health = 60
	heli.secondary_ammo = 0
	heli.secondary_reload_timer = 0.0
	heli._repair_and_reload(2.5)
	assert_true(heli.health > 60, "Landed helicopter repairs at friendly HQ")
	assert_equal(heli.secondary_ammo, 1, "Friendly HQ reloads secondary ammunition")


func _test_headquarters_win(main: Node) -> void:
	main.enemy_hq.take_damage(9999, true)
	assert_equal(int(main.state), int(main.MissionState.COMPLETE), "Enemy HQ defeat completes mission")


func assert_true(value: bool, test_name: String) -> void:
	if not value:
		failures.append("%s failed" % test_name)


func assert_equal(actual: float, expected: float, test_name: String) -> void:
	if not is_equal_approx(actual, expected):
		failures.append("%s: expected %s, got %s" % [test_name, expected, actual])
