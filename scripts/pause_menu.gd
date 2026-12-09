extends CanvasLayer
## Autoload "PauseMenu" (add AFTER GameState). Esc pauses during a race:
## Resume / Restart level / Quit to menu. Works without touching main.gd.

var _panel: Control = null
var _resume_button: Button = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_build()
	_panel.visible = false


func _process(_delta: float) -> void:
	if _panel.visible and not get_tree().paused:
		_panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel") or not _in_race():
		return
	get_viewport().set_input_as_handled()
	if _panel.visible:
		_resume()
	else:
		_pause()


func _in_race() -> bool:
	var scene: Node = get_tree().current_scene
	return scene != null and scene.scene_file_path == GameState.GAME_SCENE


func _pause() -> void:
	get_tree().paused = true
	_panel.visible = true
	_resume_button.grab_focus()


func _resume() -> void:
	_panel.visible = false
	get_tree().paused = false


func _restart() -> void:
	_resume()
	get_tree().reload_current_scene()


func _quit_to_menu() -> void:
	_panel.visible = false
	GameState.go_to_menu()


func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var title: Label = Label.new()
	title.text = "PAUSED"
	title.add_theme_font_size_override("font_size", 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	_resume_button = _make_button("Resume", _resume)
	box.add_child(_resume_button)
	box.add_child(_make_button("Restart Level", _restart))
	box.add_child(_make_button("Quit to Menu", _quit_to_menu))


func _make_button(text: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(300.0, 52.0)
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(callback)
	return button
