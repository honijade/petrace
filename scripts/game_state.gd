extends Node
## Autoload singleton "GameState": progress, best times and scene changes.

signal progress_changed

const SAVE_PATH: String = "user://petrace_save.cfg"
const LEVEL_COUNT: int = 5
const MENU_SCENE: String = "res://scenes/main_menu.tscn"
## !! Set this to the scene that runs the race (the scene whose root uses main.gd).
const GAME_SCENE: String = "res://main.tscn"
const LEVEL_NAMES: Array[String] = [
	"Sunny Yard", "Alleyway Dash", "Rooftop Leap", "Parkour Park", "Grand Championship",
]

## 1-based level the race scene should load.
var selected_level: int = 1
var unlocked_level: int = 1
var best_times: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_progress()


func level_name(level: int) -> String:
	return LEVEL_NAMES[clampi(level, 1, LEVEL_COUNT) - 1]


func is_unlocked(level: int) -> bool:
	return level <= unlocked_level


func get_best_time(level: int) -> float:
	return float(best_times.get(level, -1.0))


## Call when the dog crosses the finish first. Returns true on a new best time.
func record_finish(level: int, time_seconds: float) -> bool:
	var is_best: bool = false
	var previous: float = get_best_time(level)
	if previous < 0.0 or time_seconds < previous:
		best_times[level] = time_seconds
		is_best = true
	if level + 1 <= LEVEL_COUNT:
		unlocked_level = maxi(unlocked_level, level + 1)
	save_progress()
	progress_changed.emit()
	return is_best


func start_level(level: int) -> void:
	selected_level = clampi(level, 1, LEVEL_COUNT)
	if not ResourceLoader.exists(GAME_SCENE):
		push_error("GameState.GAME_SCENE points to a missing scene: " + GAME_SCENE)
		return
	get_tree().paused = false
	get_tree().change_scene_to_file(GAME_SCENE)


func go_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)


func reset_progress() -> void:
	unlocked_level = 1
	best_times.clear()
	save_progress()
	progress_changed.emit()


func format_time(seconds: float) -> String:
	if seconds < 0.0:
		return "--"
	var minutes: int = floori(seconds / 60.0)
	var rest: float = seconds - float(minutes) * 60.0
	if minutes > 0:
		return "%d:%05.2f" % [minutes, rest]
	return "%.2fs" % rest


func load_progress() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	unlocked_level = clampi(int(cfg.get_value("progress", "unlocked", 1)), 1, LEVEL_COUNT)
	best_times.clear()
	for level in range(1, LEVEL_COUNT + 1):
		var key: String = str(level)
		if cfg.has_section_key("times", key):
			best_times[level] = float(cfg.get_value("times", key))


func save_progress() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("progress", "unlocked", unlocked_level)
	for level in best_times:
		cfg.set_value("times", str(level), best_times[level])
	cfg.save(SAVE_PATH)
