class_name RaceHUD
extends CanvasLayer
## In-game race HUD: level banner, live dog-vs-cat progress bar, countdown, and result menu.

signal next_level_requested
signal retry_requested
signal restart_campaign_requested
signal menu_requested

const TRACK_WIDTH: float = 320.0
const MARKER_SIZE: float = 14.0

var _level_label: Label = null
var _time_label: Label = null
var _countdown_label: Label = null
var _dog_marker: ColorRect = null
var _cat_marker: ColorRect = null

var _result_overlay: CenterContainer = null
var _result_title: Label = null
var _result_subtitle: Label = null
var _next_button: Button = null
var _retry_button: Button = null
var _campaign_button: Button = null
var _menu_button: Button = null


func _ready() -> void:
	_build_ui()


func set_level_info(level_num: int, total_levels: int, title: String) -> void:
	_level_label.text = "Level %d/%d: %s" % [level_num, total_levels, title]
	_time_label.text = "0.0s"
	_result_overlay.visible = false
	_countdown_label.visible = false
	update_progress(0.0, 0.0)


func update_time(elapsed: float) -> void:
	_time_label.text = "%.1fs" % elapsed


func update_progress(dog_ratio: float, cat_ratio: float) -> void:
	var travel: float = TRACK_WIDTH - MARKER_SIZE
	_cat_marker.position.x = clampf(cat_ratio, 0.0, 1.0) * travel
	_dog_marker.position.x = clampf(dog_ratio, 0.0, 1.0) * travel


func show_countdown(text: String) -> void:
	_countdown_label.text = text
	_countdown_label.visible = not text.is_empty()


func show_result(dog_won: bool, elapsed: float, is_final_level: bool, new_best: bool = false) -> void:
	_countdown_label.visible = false
	_result_overlay.visible = true

	if dog_won and is_final_level:
		_result_title.text = "CHAMPION DOG!"
		_result_title.modulate = Color(1.0, 0.88, 0.30)
		_result_subtitle.text = "You beat the cat across all 5 levels!\nFinal Race Time: %.2fs" % elapsed
		_next_button.visible = false
		_retry_button.visible = true
		_retry_button.text = "Replay Level 5"
		_campaign_button.visible = true
	elif dog_won:
		_result_title.text = "DOG WINS!"
		_result_title.modulate = Color(0.45, 0.95, 0.45)
		_result_subtitle.text = "Time: %.2fs — Ready for a harder track?" % elapsed
		_next_button.visible = true
		_retry_button.visible = true
		_retry_button.text = "Retry Level"
		_campaign_button.visible = false
	else:
		_result_title.text = "CAT WINS!"
		_result_title.modulate = Color(0.98, 0.42, 0.42)
		_result_subtitle.text = "The cat crossed first (%.2fs). Try again!" % elapsed
		_next_button.visible = false
		_retry_button.visible = true
		_retry_button.text = "Retry Level (R)"
		_campaign_button.visible = false

	if dog_won:
		var best_text: String = GameState.format_time(GameState.get_best_time(GameState.selected_level))
		if new_best:
			_result_subtitle.text += "\nNEW BEST TIME!"
		else:
			_result_subtitle.text += "\nBest: " + best_text

	var focus_target: Button = _next_button if _next_button.visible else _retry_button
	focus_target.grab_focus()


func _build_ui() -> void:
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Top bar background
	var top_bar_bg: ColorRect = ColorRect.new()
	top_bar_bg.color = Color(0.08, 0.09, 0.14, 0.78)
	top_bar_bg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar_bg.custom_minimum_size = Vector2(0.0, 56.0)
	top_bar_bg.offset_bottom = 56.0
	top_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_bar_bg)

	var top_margin: MarginContainer = MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.offset_bottom = 56.0
	top_margin.add_theme_constant_override("margin_left", 18)
	top_margin.add_theme_constant_override("margin_right", 18)
	top_margin.add_theme_constant_override("margin_top", 8)
	top_margin.add_theme_constant_override("margin_bottom", 8)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_margin)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_theme_constant_override("separation", 24)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_row)

	_level_label = Label.new()
	_level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_label.add_theme_font_size_override("font_size", 20)
	top_row.add_child(_level_label)

	var track_holder: Control = _build_progress_track()
	top_row.add_child(track_holder)

	_time_label = Label.new()
	_time_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_time_label.add_theme_font_size_override("font_size", 20)
	top_row.add_child(_time_label)

	# Bottom controls hint
	var hint_label: Label = Label.new()
	hint_label.text = "Move: A / D or Left / Right  |  Jump: Space / W  |  Retry: R  |  Pause: Esc"
	hint_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint_label.offset_top = -30.0
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 14)
	hint_label.modulate = Color(1.0, 1.0, 1.0, 0.78)
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hint_label)

	# Countdown label
	var countdown_center: CenterContainer = CenterContainer.new()
	countdown_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	countdown_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(countdown_center)

	_countdown_label = Label.new()
	_countdown_label.add_theme_font_size_override("font_size", 72)
	_countdown_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_countdown_label.add_theme_constant_override("outline_size", 8)
	_countdown_label.visible = false
	countdown_center.add_child(_countdown_label)

	# Result overlay
	_result_overlay = CenterContainer.new()
	_result_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result_overlay.visible = false
	root.add_child(_result_overlay)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(400.0, 220.0)
	_result_overlay.add_child(panel)

	var panel_margin: MarginContainer = MarginContainer.new()
	panel_margin.add_theme_constant_override("margin_left", 24)
	panel_margin.add_theme_constant_override("margin_right", 24)
	panel_margin.add_theme_constant_override("margin_top", 20)
	panel_margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(panel_margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	panel_margin.add_child(vbox)

	_result_title = Label.new()
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.add_theme_font_size_override("font_size", 34)
	vbox.add_child(_result_title)

	_result_subtitle = Label.new()
	_result_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_subtitle.add_theme_font_size_override("font_size", 16)
	vbox.add_child(_result_subtitle)

	var buttons_row: HBoxContainer = HBoxContainer.new()
	buttons_row.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons_row.add_theme_constant_override("separation", 12)
	vbox.add_child(buttons_row)

	_next_button = Button.new()
	_next_button.text = "Next Level"
	_next_button.custom_minimum_size = Vector2(130.0, 40.0)
	_next_button.pressed.connect(func() -> void: next_level_requested.emit())
	buttons_row.add_child(_next_button)

	_retry_button = Button.new()
	_retry_button.text = "Retry Level"
	_retry_button.custom_minimum_size = Vector2(130.0, 40.0)
	_retry_button.pressed.connect(func() -> void: retry_requested.emit())
	buttons_row.add_child(_retry_button)

	_campaign_button = Button.new()
	_campaign_button.text = "Play Again (Lv 1)"
	_campaign_button.custom_minimum_size = Vector2(150.0, 40.0)
	_campaign_button.pressed.connect(func() -> void: restart_campaign_requested.emit())
	buttons_row.add_child(_campaign_button)

	_menu_button = Button.new()
	_menu_button.text = "Main Menu"
	_menu_button.custom_minimum_size = Vector2(200.0, 40.0)
	_menu_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_menu_button.pressed.connect(func() -> void: menu_requested.emit())
	vbox.add_child(_menu_button)


func _build_progress_track() -> Control:
	var holder: Control = Control.new()
	holder.custom_minimum_size = Vector2(TRACK_WIDTH, 28.0)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var line: ColorRect = ColorRect.new()
	line.color = Color(0.30, 0.32, 0.40)
	line.size = Vector2(TRACK_WIDTH, 6.0)
	line.position = Vector2(0.0, 11.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(line)

	var finish_cap: ColorRect = ColorRect.new()
	finish_cap.color = Color.WHITE
	finish_cap.size = Vector2(6.0, 18.0)
	finish_cap.position = Vector2(TRACK_WIDTH - 6.0, 5.0)
	finish_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(finish_cap)

	_cat_marker = ColorRect.new()
	_cat_marker.color = Color(0.55, 0.45, 0.85)
	_cat_marker.size = Vector2(MARKER_SIZE, MARKER_SIZE)
	_cat_marker.position = Vector2(0.0, 13.0)
	_cat_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_cat_marker)

	_dog_marker = ColorRect.new()
	_dog_marker.color = Color(0.86, 0.58, 0.25)
	_dog_marker.size = Vector2(MARKER_SIZE, MARKER_SIZE)
	_dog_marker.position = Vector2(0.0, 2.0)
	_dog_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_dog_marker)

	return holder
