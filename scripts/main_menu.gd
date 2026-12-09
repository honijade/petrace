extends Control
## Title screen: Play / Level Select / Controls / Reset / Quit.
## Built entirely in code, so main_menu.tscn is just one Control with this script.

const SKY_COLOR: Color = Color(0.44, 0.65, 0.86)
const GROUND_COLOR: Color = Color(0.20, 0.20, 0.27)
const GRASS_COLOR: Color = Color(0.36, 0.62, 0.30)
const CARD_COLOR: Color = Color(0.09, 0.11, 0.19, 0.88)
const BUTTON_SIZE: Vector2 = Vector2(440.0, 54.0)
const GROUND_HEIGHT: float = 110.0

var _panels: Dictionary = {}
var _select_list: VBoxContainer = null
var _play_button: Button = null
var _reset_button: Button = null
var _reset_armed: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_backdrop()

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = CARD_COLOR
	style.set_corner_radius_all(18)
	style.set_content_margin_all(30.0)
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)

	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	card.add_child(stack)

	stack.add_child(_make_label("PET RACE", 64, Color(1.0, 0.85, 0.35)))
	stack.add_child(_make_label("dog vs cat - first to the flag wins", 20, Color(0.85, 0.9, 1.0)))
	stack.add_child(_make_label("by: Daniel Jade Sanding", 18, Color(1.0, 0.85, 0.35)))

	if not ResourceLoader.exists(GameState.GAME_SCENE):
		stack.add_child(_make_label("Fix GameState.GAME_SCENE: scene not found", 16, Color(1.0, 0.4, 0.4)))

	_panels["main"] = _build_main_panel()
	_panels["select"] = _build_select_panel()
	_panels["controls"] = _build_controls_panel()
	for key in _panels:
		stack.add_child(_panels[key])
	_show_panel("main")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and not (_panels["main"] as Control).visible:
		_show_panel("main")
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ panels

func _build_main_panel() -> VBoxContainer:
	var box: VBoxContainer = _make_box()
	_play_button = _make_button("Play", _on_play)
	box.add_child(_play_button)
	box.add_child(_make_button("Level Select", func() -> void: _show_panel("select")))
	box.add_child(_make_button("Controls", func() -> void: _show_panel("controls")))
	_reset_button = _make_button("Reset Progress", _on_reset)
	box.add_child(_reset_button)
	if not OS.has_feature("web"):
		box.add_child(_make_button("Quit", func() -> void: get_tree().quit()))
	return box


func _build_select_panel() -> VBoxContainer:
	var box: VBoxContainer = _make_box()
	box.add_child(_make_label("Choose a race", 28, Color.WHITE))
	_select_list = VBoxContainer.new()
	_select_list.add_theme_constant_override("separation", 10)
	box.add_child(_select_list)
	box.add_child(_make_button("Back", func() -> void: _show_panel("main")))
	return box


func _build_controls_panel() -> VBoxContainer:
	var box: VBoxContainer = _make_box()
	var text: Label = _make_label(
		"Move:  A / D or Arrow keys\n"
		+ "Jump:  Space / W / Up  (hold for a higher jump)\n"
		+ "Wall jump:  jump while sliding down a wall\n"
		+ "Restart level:  R        Pause:  Esc\n\n"
		+ "Spikes and pits send you back to the last flag.\n"
		+ "Speed pads (>) boost you. Bounce pads (B) launch you.\n"
		+ "Cross the finish before the cat does!",
		20, Color.WHITE)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(text)
	box.add_child(_make_button("Back", func() -> void: _show_panel("main")))
	return box


func _show_panel(key: String) -> void:
	_reset_armed = false
	_reset_button.text = "Reset Progress"
	for panel_key in _panels:
		(_panels[panel_key] as Control).visible = (panel_key == key)
	if key == "select":
		_refresh_select()
	if key == "main":
		_refresh_play_button()
		_play_button.grab_focus()
	else:
		_focus_first_button(_panels[key] as Control)


func _refresh_play_button() -> void:
	if GameState.unlocked_level > 1 or not GameState.best_times.is_empty():
		var next_level: int = mini(GameState.unlocked_level, GameState.LEVEL_COUNT)
		_play_button.text = "Continue - Level %d" % next_level
	else:
		_play_button.text = "Play"


func _refresh_select() -> void:
	for child in _select_list.get_children():
		child.queue_free()
	for level in range(1, GameState.LEVEL_COUNT + 1):
		var unlocked: bool = GameState.is_unlocked(level)
		var best: String = GameState.format_time(GameState.get_best_time(level))
		var text: String = "%d   %s" % [level, GameState.level_name(level)]
		text += ("      best: " + best) if unlocked else "      LOCKED"
		var button: Button = _make_button(text, _on_level_chosen.bind(level))
		button.disabled = not unlocked
		_select_list.add_child(button)


func _focus_first_button(root: Control) -> void:
	await get_tree().process_frame
	for node in root.find_children("*", "Button", true, false):
		var button: Button = node as Button
		if not button.disabled:
			button.grab_focus()
			return


# ----------------------------------------------------------------- actions

func _on_play() -> void:
	GameState.start_level(mini(GameState.unlocked_level, GameState.LEVEL_COUNT))


func _on_level_chosen(level: int) -> void:
	GameState.start_level(level)


func _on_reset() -> void:
	if not _reset_armed:
		_reset_armed = true
		_reset_button.text = "Click again to erase all progress"
		return
	GameState.reset_progress()
	_show_panel("main")


# --------------------------------------------------------------- scenery

func _build_backdrop() -> void:
	var view: Vector2 = get_viewport_rect().size
	var sky: ColorRect = ColorRect.new()
	sky.color = SKY_COLOR
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sky)

	var ground_y: float = view.y - GROUND_HEIGHT
	_add_rect(self, GROUND_COLOR, Vector2(0.0, ground_y), Vector2(view.x, GROUND_HEIGHT))
	_add_rect(self, GRASS_COLOR, Vector2(0.0, ground_y), Vector2(view.x, 10.0))

	var cat: Control = _make_cat()
	var dog: Control = _make_dog()
	add_child(cat)
	add_child(dog)
	_start_chase(cat, view.x, ground_y, 5.0)
	_start_chase(dog, view.x, ground_y, 5.4)


func _start_chase(runner: Control, width: float, ground_y: float, duration: float) -> void:
	runner.scale = Vector2(2.0, 2.0)
	var base_y: float = ground_y - 17.0 * 2.0
	runner.position = Vector2(-120.0, base_y)

	var run: Tween = create_tween().set_loops()
	run.tween_property(runner, "position:x", width + 120.0, duration).from(-120.0)

	var bob: Tween = create_tween().set_loops()
	bob.tween_property(runner, "position:y", base_y - 8.0, 0.14).set_trans(Tween.TRANS_SINE)
	bob.tween_property(runner, "position:y", base_y, 0.14).set_trans(Tween.TRANS_SINE)


func _make_dog() -> Control:
	var root: Control = Control.new()
	_add_rect(root, Color(0.76, 0.50, 0.24), Vector2(-14.0, -5.0), Vector2(28.0, 22.0))   # body
	_add_rect(root, Color(0.82, 0.56, 0.28), Vector2(0.0, -17.0), Vector2(16.0, 14.0))    # head
	_add_rect(root, Color(0.92, 0.78, 0.60), Vector2(12.0, -11.0), Vector2(8.0, 7.0))     # snout
	_add_rect(root, Color(0.12, 0.10, 0.10), Vector2(17.0, -12.0), Vector2(4.0, 4.0))     # nose
	_add_rect(root, Color(0.45, 0.25, 0.12), Vector2(1.0, -15.0), Vector2(6.0, 11.0))     # ear
	_add_rect(root, Color(0.10, 0.10, 0.12), Vector2(10.0, -14.0), Vector2(3.0, 3.0))     # eye
	_add_rect(root, Color(0.88, 0.18, 0.18), Vector2(1.0, -5.0), Vector2(10.0, 4.0))      # collar
	_add_rect(root, Color(0.68, 0.42, 0.18), Vector2(-21.0, -4.0), Vector2(10.0, 4.0))    # tail
	return root


func _make_cat() -> Control:
	var root: Control = Control.new()
	var fur: Color = Color(0.22, 0.22, 0.30)
	_add_rect(root, fur, Vector2(-13.0, -3.0), Vector2(26.0, 20.0))                       # body
	_add_rect(root, Color(0.94, 0.94, 0.96), Vector2(4.0, -1.0), Vector2(8.0, 12.0))      # chest
	_add_rect(root, Color(0.25, 0.25, 0.34), Vector2(0.0, -16.0), Vector2(15.0, 14.0))    # head
	_add_rect(root, Color(0.45, 0.95, 0.35), Vector2(9.0, -12.0), Vector2(4.0, 3.0))      # eye
	var ears: Polygon2D = Polygon2D.new()
	ears.color = Color(0.25, 0.25, 0.34)
	ears.polygon = PackedVector2Array([
		Vector2(1.0, -15.0), Vector2(4.0, -24.0), Vector2(7.0, -15.0),
	])
	root.add_child(ears)
	var ear_right: Polygon2D = Polygon2D.new()
	ear_right.color = Color(0.25, 0.25, 0.34)
	ear_right.polygon = PackedVector2Array([
		Vector2(8.0, -15.0), Vector2(11.0, -24.0), Vector2(14.0, -15.0),
	])
	root.add_child(ear_right)
	_add_rect(root, fur, Vector2(-17.0, -14.0), Vector2(4.0, 14.0))                       # tail
	return root


# ----------------------------------------------------------------- helpers

func _add_rect(parent: Node, color: Color, pos: Vector2, rect_size: Vector2) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.color = color
	rect.position = pos
	rect.size = rect_size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect


func _make_box() -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	return box


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _make_button(text: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = BUTTON_SIZE
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(callback)
	return button
