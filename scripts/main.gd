extends Node2D
## Root race controller: loads levels, spawns dog & cat, manages countdown, camera, and results.

enum RaceState {
	COUNTDOWN,
	RACING,
	FINISHED,
}

var _levels: Array[LevelConfig] = []
var _current_index: int = 0
var _state: RaceState = RaceState.COUNTDOWN
var _countdown_timer: float = 0.0
var _go_banner_timer: float = 0.0
var _race_elapsed: float = 0.0

var _level_result: LevelLoader.BuildResult = null
var _dog: PlayerDog = null
var _cat: RacerCat = null
var _camera: Camera2D = null
var _hud: RaceHUD = null


func _ready() -> void:
	_levels = LevelConfig.get_all_levels()

	_camera = Camera2D.new()
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 8.0
	add_child(_camera)
	_camera.make_current()

	_hud = RaceHUD.new()
	_hud.next_level_requested.connect(_on_next_level_requested)
	_hud.retry_requested.connect(_on_retry_requested)
	_hud.restart_campaign_requested.connect(_on_restart_campaign_requested)
	_hud.menu_requested.connect(_on_menu_requested)
	add_child(_hud)

	_current_index = clampi(GameState.selected_level - 1, 0, _levels.size() - 1)
	_load_level(_current_index)


func _process(delta: float) -> void:
	if InputMap.has_action(&"restart") and Input.is_action_just_pressed(&"restart"):
		_load_level(_current_index)
		return

	if _dog != null:
		_camera.position = _dog.global_position

	match _state:
		RaceState.COUNTDOWN:
			_countdown_timer -= delta
			if _countdown_timer > 1.6:
				_hud.show_countdown("3")
			elif _countdown_timer > 0.8:
				_hud.show_countdown("2")
			elif _countdown_timer > 0.0:
				_hud.show_countdown("1")
			else:
				_state = RaceState.RACING
				_go_banner_timer = 0.6
				_hud.show_countdown("GO!")
				_dog.set_racing_enabled(true)
				_cat.set_racing_enabled(true)
		RaceState.RACING:
			_race_elapsed += delta
			_hud.update_time(_race_elapsed)
			if _go_banner_timer > 0.0:
				_go_banner_timer -= delta
				if _go_banner_timer <= 0.0:
					_hud.show_countdown("")
			_update_hud_progress()
		RaceState.FINISHED:
			pass


func _load_level(index: int) -> void:
	if _level_result != null and is_instance_valid(_level_result.level_root):
		_level_result.level_root.queue_free()

	_current_index = index
	GameState.selected_level = _current_index + 1
	var config: LevelConfig = _levels[_current_index]
	_level_result = LevelLoader.build_level(config)
	add_child(_level_result.level_root)

	_dog = PlayerDog.new()
	_cat = RacerCat.new()

	_level_result.level_root.add_child(_cat)
	_level_result.level_root.add_child(_dog)
	_cat.configure_from_level(config)

	_dog.initialize_spawn(_level_result.dog_spawn, _level_result.fall_limit_y)
	_cat.initialize_spawn(_level_result.cat_spawn, _level_result.fall_limit_y)

	if _level_result.finish_trigger != null:
		_level_result.finish_trigger.finish_crossed.connect(_on_finish_crossed)

	_camera.limit_left = 0
	_camera.limit_top = -120
	_camera.limit_right = int(_level_result.level_width)
	_camera.limit_bottom = int(_level_result.fall_limit_y)
	_camera.position = _dog.global_position
	_camera.reset_smoothing()

	_race_elapsed = 0.0
	_countdown_timer = 2.4
	_go_banner_timer = 0.0
	_state = RaceState.COUNTDOWN

	_hud.set_level_info(config.level_number, _levels.size(), config.title)
	_hud.show_countdown("3")


func _update_hud_progress() -> void:
	if _level_result == null or _dog == null or _cat == null:
		return
	var start_x: float = _level_result.dog_spawn.x
	var span: float = maxf(1.0, _level_result.finish_x - start_x)
	var dog_ratio: float = (_dog.global_position.x - start_x) / span
	var cat_ratio: float = (_cat.global_position.x - start_x) / span
	_hud.update_progress(dog_ratio, cat_ratio)


func _on_finish_crossed(racer: RacerBase) -> void:
	if _state != RaceState.RACING:
		return

	_state = RaceState.FINISHED
	_dog.mark_finished()
	_cat.mark_finished()
	_update_hud_progress()

	var dog_won: bool = racer is PlayerDog
	var new_best: bool = false
	if dog_won:
		new_best = GameState.record_finish(_current_index + 1, _race_elapsed)
	var is_final: bool = _current_index >= _levels.size() - 1
	_hud.show_result(dog_won, _race_elapsed, is_final, new_best)


func _on_next_level_requested() -> void:
	if _current_index + 1 < _levels.size():
		_load_level(_current_index + 1)


func _on_retry_requested() -> void:
	_load_level(_current_index)


func _on_restart_campaign_requested() -> void:
	_load_level(0)


func _on_menu_requested() -> void:
	GameState.go_to_menu()
