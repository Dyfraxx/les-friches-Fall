class_name DeathScreen
extends Control
## Run summary overlay shown on death or victory, with Retry and Menu buttons.

const MAIN_MENU_SCENE_PATH: String = "res://ui/main_menu/main_menu.tscn"

@onready var _title_label: Label = $CenterContainer/Panel/Margin/VBox/TitleLabel
@onready var _summary_label: Label = $CenterContainer/Panel/Margin/VBox/SummaryLabel
@onready var _retry_button: Button = $CenterContainer/Panel/Margin/VBox/RetryButton
@onready var _menu_button: Button = $CenterContainer/Panel/Margin/VBox/MenuButton

var last_cause: String = ""
var _transitioning: bool = false
var _next_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	visible = false
	if _retry_button != null:
		_retry_button.pressed.connect(retry)
	if _menu_button != null:
		_menu_button.pressed.connect(go_to_menu)
	_next_button = Button.new()
	_next_button.text = "SECTEUR SUIVANT"
	_next_button.custom_minimum_size = Vector2(220, 42)
	_next_button.hide()
	_retry_button.get_parent().add_child(_next_button)
	_next_button.pressed.connect(next_sector)
	var bus: Node = get_tree().root.get_node_or_null("EventBus")
	if bus != null:
		bus.connect("player_died", _on_player_died)
		bus.connect("boss_died", _on_boss_died)


func _on_player_died() -> void:
	_show_summary("MISSION ÉCHOUÉE", Color(0.92, 0.28, 0.3, 1.0), "death")


func _on_boss_died() -> void:
	_show_summary("SECTEUR LIBÉRÉ !", Color(0.96, 0.84, 0.48, 1.0), "victory")


func _show_summary(title_text: String, title_color: Color, cause: String) -> void:
	if not last_cause.is_empty():
		return
	last_cause = cause
	if _title_label != null:
		_title_label.text = title_text
		_title_label.add_theme_color_override("font_color", title_color)
	var time_sec: float = 0.0
	var level: int = 1
	var gold: int = 0
	var kills: int = 0
	var sector: String = ""
	var run_state: Node = get_tree().root.get_node_or_null("RunState")
	if run_state != null:
		var t_v: Variant = run_state.get("time_sec")
		var l_v: Variant = run_state.get("level")
		var g_v: Variant = run_state.get("gold")
		time_sec = t_v if t_v is float else 0.0
		level = l_v if l_v is int else 1
		gold = g_v if g_v is int else 0
		var k_v: Variant = run_state.get("kills")
		kills = k_v if k_v is int else 0
		if run_state.has_method("sector_name"):
			var s_v: Variant = run_state.call("sector_name")
			sector = s_v if s_v is String else ""
	var total_sec: int = maxi(0, floori(time_sec))
	var mins: int = total_sec / 60
	var secs: int = total_sec % 60
	if _summary_label != null:
		_summary_label.text = "%s\nSurvie %02d:%02d  ·  Niveau %d\nFerraille +%d  ·  Éliminations %d\n%s" % [sector, mins, secs, level, gold, kills, "Victoire" if cause == "victory" else "Défaite"]
	var sector_id: Variant = run_state.get("selected_sector") if run_state != null else 0
	_next_button.visible = cause == "victory" and sector_id is int and sector_id < 7
	if cause == "victory":
		var save: Node = get_node_or_null("/root/SaveManager")
		if save != null:
			var completed: Variant = save.get("cleared_sectors")
			if completed is Array:
				var sectors: Array = completed
				_summary_label.text += "\nCampagne : %d/8 secteurs libérés" % sectors.size()
				if sectors.size() == 8:
					_title_label.text = "LES FRICHES SONT LIBÉRÉES !"
	visible = true
	get_tree().paused = true
	if _next_button.visible:
		_next_button.grab_focus()
	elif _retry_button != null:
		_retry_button.grab_focus()


func retry() -> void:
	if _transitioning:
		return
	_transitioning = true
	_retry_button.disabled = true
	_menu_button.disabled = true
	_next_button.disabled = true
	call_deferred("_restart_run")


func _restart_run() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var run_state: Node = get_tree().root.get_node_or_null("RunState")
	if run_state != null and run_state.has_method("reset"):
		run_state.call("reset")
	var err: Error = tree.change_scene_to_file("res://scenes/world/main.tscn")
	if err != OK:
		_transitioning = false
		_retry_button.disabled = false
		_menu_button.disabled = false
		_next_button.disabled = false
		push_error("Retry failed: %s" % error_string(err))


func go_to_menu() -> void:
	if _transitioning:
		return
	_transitioning = true
	visible = false
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)


func next_sector() -> void:
	if _transitioning or last_cause != "victory":
		return
	var state: Node = get_node_or_null("/root/RunState")
	if state == null:
		return
	var sector_id: Variant = state.get("selected_sector")
	if sector_id is int and sector_id < 7:
		state.set("selected_sector", sector_id + 1)
		retry()
