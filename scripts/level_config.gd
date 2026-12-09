class_name LevelConfig
extends RefCounted
## Configuration data for a single race level, including ASCII map path and rival difficulty.

var level_number: int
var title: String
var file_path: String
var sky_color: Color
var ground_color: Color
var cat_speed: float
var cat_jump_velocity: float
var cat_jump_cooldown: float


func _init(
	p_number: int,
	p_title: String,
	p_file_path: String,
	p_sky_color: Color,
	p_ground_color: Color,
	p_cat_speed: float,
	p_cat_jump_velocity: float,
	p_cat_jump_cooldown: float
) -> void:
	level_number = p_number
	title = p_title
	file_path = p_file_path
	sky_color = p_sky_color
	ground_color = p_ground_color
	cat_speed = p_cat_speed
	cat_jump_velocity = p_cat_jump_velocity
	cat_jump_cooldown = p_cat_jump_cooldown


static func get_all_levels() -> Array[LevelConfig]:
	return [
		LevelConfig.new(
			1,
			"Sunny Yard",
			"res://levels/level_1.txt",
			Color(0.55, 0.82, 0.98),
			Color(0.32, 0.65, 0.32),
			245.0,
			-500.0,
			0.35
		),
		LevelConfig.new(
			2,
			"Alleyway Dash",
			"res://levels/level_2.txt",
			Color(0.45, 0.65, 0.86),
			Color(0.45, 0.45, 0.52),
			272.0,
			-515.0,
			0.28
		),
		LevelConfig.new(
			3,
			"Rooftop Leap",
			"res://levels/level_3.txt",
			Color(0.95, 0.72, 0.52),
			Color(0.58, 0.36, 0.30),
			296.0,
			-525.0,
			0.22
		),
		LevelConfig.new(
			4,
			"Parkour Park",
			"res://levels/level_4.txt",
			Color(0.34, 0.50, 0.74),
			Color(0.26, 0.54, 0.46),
			316.0,
			-535.0,
			0.16
		),
		LevelConfig.new(
			5,
			"Grand Championship",
			"res://levels/level_5.txt",
			Color(0.24, 0.22, 0.42),
			Color(0.42, 0.34, 0.54),
			336.0,
			-545.0,
			0.12
		),
	]
