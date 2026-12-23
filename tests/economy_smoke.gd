extends SceneTree

const ECONOMY := preload("res://scripts/systems/battle_economy.gd")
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

	var main: Node = MAIN_SCENE.instantiate()
	root.add_child(main)
	await process_frame
	main._start_mission()
	assert_equal(main.enemy_spawn_history.size(), 3, "Random enemy opening wave")
	assert_true(main.enemy_spawn_history[0] != main.enemy_spawn_history[1] or main.enemy_spawn_history[1] != main.enemy_spawn_history[2], "Opening wave has varied units")

	main._buy_unit("m4_infantry")
	assert_equal(main.player_cash, 4.5, "Buying infantry spends half a credit")
	assert_equal(int(main.player_spawn_counts["m4_infantry"]), 1, "Purchased infantry deploys")

	var fighter_stats: Dictionary = ECONOMY.UNITS["fighter"]
	main.player_spawn_counts["fighter"] = 2
	assert_true(not main._can_spawn("fighter", true), "Fighter mission limit")
	main.player_spawn_counts["helicopter"] = 3
	assert_true(not main._can_spawn("helicopter", true), "Helicopter mission limit")
	assert_equal(float(fighter_stats.cost), 5.0, "Air-unit cost follows its bounty")

	var target: Node2D = load("res://scenes/vehicles/battle_unit.tscn").instantiate()
	target.unit_type = "heavy_tank"
	target.friendly = false
	main.battle_units.add_child(target)
	target.global_position = main.helicopter.global_position + Vector2(25, 0)
	target.health = 1
	var cash_before: float = main.player_cash
	main.spawn_unit_projectile(main.helicopter, target, 1, true)
	for _frame in range(8):
		await process_frame
	assert_true(target.destroyed_state, "Projectile destroys its target")
	assert_equal(main.player_cash, cash_before + 5.0, "Heavy tank kill awards five credits")

	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("Economy smoke tests passed.")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func assert_true(value: bool, test_name: String) -> void:
	if not value:
		failures.append("%s failed" % test_name)


func assert_equal(actual: float, expected: float, test_name: String) -> void:
	if not is_equal_approx(actual, expected):
		failures.append("%s: expected %s, got %s" % [test_name, expected, actual])
