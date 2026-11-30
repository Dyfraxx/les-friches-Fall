extends Control
var _resume: Button
var _menu: Button
var _owns_pause: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.035, 0.045, 0.06, 0.9)
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(320, 0)
	content.add_theme_constant_override("separation", 14)
	center.add_child(content)
	var heading := Label.new()
	heading.text = "PARTIE EN PAUSE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 28)
	content.add_child(heading)
	_resume = Button.new()
	_resume.text = "REPRENDRE"
	_resume.custom_minimum_size = Vector2(0, 48)
	content.add_child(_resume)
	_resume.pressed.connect(resume)
	_menu = Button.new()
	_menu.text = "QUITTER LA PARTIE"
	_menu.custom_minimum_size = Vector2(0, 48)
	content.add_child(_menu)
	_menu.pressed.connect(_leave)
	var hint := Label.new()
	hint.text = "Échap / Options : reprendre"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(hint)
	hide()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		if _owns_pause:
			resume()
		elif not get_tree().paused:
			open_pause()
		else:
			return
		get_viewport().set_input_as_handled()

func open_pause() -> void:
	if get_tree().paused:
		return
	_owns_pause = true
	show()
	get_tree().paused = true
	_resume.grab_focus()

func resume() -> void:
	if not _owns_pause:
		return
	_owns_pause = false
	hide()
	get_tree().paused = false

func _leave() -> void:
	if not _owns_pause:
		return
	_owns_pause = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/main_menu/main_menu.tscn")
