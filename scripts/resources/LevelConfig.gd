class_name LevelConfig
extends Resource

## Data-only Resource for level parameters (no logic).

@export var level_id: int = 1
@export var mode: String = "CLASSIC"
@export var biome_id: String = "sky_islands"
@export var is_hard: bool = false
@export var is_super_hard: bool = false
@export var wave_role: String = "NORMAL" # FTUE | RELIEF | FLOW | MEDIUM | TENSION | HARD | SUPER_HARD
@export var shape_name: String = "HEXAGON"
@export var spin_mode: String = "STEADY"
@export var shots_limit: int = 50
@export var star_shot_limits: PackedInt32Array = PackedInt32Array([25, 35, 50])
@export var time_limit: float = 90.0
@export var skyfall_interval: float = 14.0
@export var spin_speed: float = 0.16
@export var boss_shift_interval: float = 10.0
@export var boss_max_hp: int = 10
@export var star_thresholds: PackedInt32Array = PackedInt32Array([1000, 2200, 3600])
@export var available_colors: PackedStringArray = PackedStringArray(["RED", "BLUE", "GREEN", "YELLOW"])
@export var grid_rows: Array = []
@export var chest_reward: String = ""
