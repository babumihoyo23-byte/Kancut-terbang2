extends Resource
class_name UnitData

enum UnitLayer { GROUND, AIR }
enum ArmorType { LIGHT_INFANTRY, ARMORED_TANK }

@export var unit_name: String = "Rifleman"
@export var cost: float = 1.0
@export var spawn_cooldown: float = 2.0
@export var max_hp: int = 40
@export var move_speed: float = 28.0
@export var attack_damage: int = 8
@export var attack_range: float = 140.0
@export var attack_cooldown: float = 1.0
@export var unit_layer: UnitLayer = UnitLayer.GROUND
@export var armor_type: ArmorType = ArmorType.LIGHT_INFANTRY
@export var can_target_ground: bool = true
@export var can_target_air: bool = false
@export var projectile_speed: float = 420.0
@export var kill_reward: float = 1.0
@export var spawn_limit_per_mission: int = 0
@export var is_anti_air: bool = false
