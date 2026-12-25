extends RefCounted

const UNITS := {
	"m4_infantry": preload("res://data/units/m4_infantry.tres"),
	"bazooka_infantry": preload("res://data/units/bazooka_infantry.tres"),
	"light_tank": preload("res://data/units/light_tank.tres"),
	"medium_tank": preload("res://data/units/medium_tank.tres"),
	"heavy_tank": preload("res://data/units/heavy_tank.tres"),
	"spaag": preload("res://data/units/spaag.tres"),
	"fighter": preload("res://data/units/fighter.tres"),
	"helicopter": preload("res://data/units/helicopter.tres"),
}


static func get_unit(unit_id: String) -> UnitData:
	return UNITS.get(unit_id) as UnitData
