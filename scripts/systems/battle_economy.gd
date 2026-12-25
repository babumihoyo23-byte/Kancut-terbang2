extends RefCounted
class_name BattleEconomy

const UNITS := {
	"m4_infantry": {"cost": 0.5, "reward": 1.0, "health": 45, "damage": 9, "range": 150.0, "cooldown": 0.9, "speed": 48.0, "air": false},
	"bazooka_infantry": {"cost": 0.5, "reward": 1.0, "health": 42, "damage": 30, "range": 245.0, "cooldown": 2.2, "speed": 38.0, "air": false},
	"light_tank": {"cost": 2.0, "reward": 3.0, "health": 105, "damage": 24, "range": 250.0, "cooldown": 1.25, "speed": 36.0, "air": false},
	"medium_tank": {"cost": 3.0, "reward": 4.0, "health": 155, "damage": 36, "range": 300.0, "cooldown": 1.55, "speed": 30.0, "air": false},
	"heavy_tank": {"cost": 4.0, "reward": 5.0, "health": 225, "damage": 52, "range": 340.0, "cooldown": 1.9, "speed": 23.0, "air": false},
	"spaag": {"cost": 3.0, "reward": 3.0, "health": 125, "damage": 19, "range": 280.0, "cooldown": 0.7, "speed": 31.0, "air": false},
	"fighter": {"cost": 5.0, "reward": 5.0, "health": 95, "damage": 26, "range": 360.0, "cooldown": 0.8, "speed": 58.0, "air": true},
	"helicopter": {"cost": 4.0, "reward": 4.0, "health": 135, "damage": 18, "range": 275.0, "cooldown": 0.95, "speed": 36.0, "air": true},
}

const DISPLAY_NAMES := {
	"m4_infantry": "M4A1 INFANTRY",
	"bazooka_infantry": "BAZOOKA",
	"light_tank": "LIGHT TANK",
	"medium_tank": "MEDIUM TANK",
	"heavy_tank": "HEAVY TANK",
	"spaag": "SPAAG",
	"fighter": "FIGHTER",
	"helicopter": "HELICOPTER",
}


static func display_name(unit_type: String) -> String:
	return DISPLAY_NAMES.get(unit_type, unit_type.to_upper())


static func formatted_money(amount: float) -> String:
	return "$%.1f" % amount
