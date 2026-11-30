class_name MainMenu
extends Control
## Gothic main menu with Play, Options (stub until Phase 5), and Quit.

const ARENA_SCENE_PATH: String = "res://scenes/world/main.tscn"

@onready var _play_button: Button = $CenterContainer/Panel/Margin/VBox/PlayButton
@onready var _unlocks_button: Button = $CenterContainer/Panel/Margin/VBox/UnlocksButton
@onready var _options_button: Button = $CenterContainer/Panel/Margin/VBox/OptionsButton
@onready var _quit_button: Button = $CenterContainer/Panel/Margin/VBox/QuitButton
@onready var _gold_label: Label = $TopRight/GoldChip/GoldLabel
@onready var _unlocks_screen: Control = get_node_or_null("UnlocksScreen") as Control
@onready var _options_menu: Control = get_node_or_null("OptionsMenu") as Control


var _hero_selector: OptionButton
var _sector_selector: OptionButton

func _ready() -> void:
	get_tree().paused = false
	_hero_selector = OptionButton.new()
	_hero_selector.add_item("BULBZY — 150 PV / Tank")
	_hero_selector.add_item("BZZZ — 80 PV / Rapide")
	_hero_selector.add_item("SKRATCH — 100 PV / Agile")
	_hero_selector.custom_minimum_size = Vector2(280, 44)
	var menu: VBoxContainer = $CenterContainer/Panel/Margin/VBox
	menu.add_child(_hero_selector)
	menu.move_child(_hero_selector, 2)
	_sector_selector = OptionButton.new()
	_sector_selector.add_item("01 — Quartier de Bulbzy")
	_sector_selector.add_item("02 — Cimetière automobile")
	_sector_selector.add_item("03 — Zone industrielle")
	_sector_selector.add_item("04 — Friches ferroviaires")
	_sector_selector.add_item("05 — Grande décharge")
	_sector_selector.add_item("06 — Quartier rebelle")
	_sector_selector.add_item("07 — Citadelle")
	_sector_selector.add_item("08 — Friches sauvages")
	_sector_selector.custom_minimum_size = Vector2(280, 44)
	menu.add_child(_sector_selector)
	menu.move_child(_sector_selector, 3)
	var save: Node = get_node_or_null("/root/SaveManager")
	if save != null:
		var raw: Variant = save.get("cleared_sectors")
		if raw is Array:
			var completed: Array = raw
			var next_sector_id: int = -1
			for i: int in range(8):
				if completed.has(i):
					_sector_selector.set_item_text(i, _sector_selector.get_item_text(i) + " [LIBÉRÉ]")
				elif next_sector_id < 0:
					next_sector_id = i
			if next_sector_id >= 0:
				_sector_selector.select(next_sector_id)
	var controls := Label.new()
	controls.text = "VERSION RC1 — CANDIDAT PUBLICATION\nManette : croix / carré / triangle / rond\nClavier : Espace / E / Q / Maj / R (arme)\nManette : R1 change le tir · Options : pause"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 14)
	menu.add_child(controls)
	if _play_button != null:
		_play_button.pressed.connect(play)
		_play_button.grab_focus()
	if _unlocks_button != null:
		_unlocks_button.pressed.connect(open_unlocks)
	if _options_button != null:
		_options_button.disabled = false
		_options_button.pressed.connect(open_options)
	if _quit_button != null:
		_quit_button.pressed.connect(quit_game)
	if _unlocks_screen != null and _unlocks_screen.has_signal("closed"):
		_unlocks_screen.connect("closed", _on_overlay_closed)
	if _options_menu != null and _options_menu.has_signal("closed"):
		_options_menu.connect("closed", _on_overlay_closed)
	_refresh_gold()
	var audio: Node = get_tree().root.get_node_or_null("AudioManager")
	if audio != null and audio.has_method("play_music"):
		audio.call("play_music", "menu")


func _refresh_gold() -> void:
	if _gold_label != null:
		var save_mgr: Node = get_tree().root.get_node_or_null("SaveManager")
		var g: int = 0
		if save_mgr != null:
			var g_v: Variant = save_mgr.get("meta_gold")
			g = g_v if g_v is int else 0
		_gold_label.text = str(g)


func open_unlocks() -> void:
	if _unlocks_screen != null and _unlocks_screen.has_method("open"):
		_unlocks_screen.call("open")


func open_options() -> void:
	if _options_menu != null and _options_menu.has_method("open_menu"):
		_options_menu.call("open_menu")


func _on_overlay_closed() -> void:
	_refresh_gold()
	var audio: Node = get_tree().root.get_node_or_null("AudioManager")
	if audio != null and audio.has_method("play_music"):
		audio.call("play_music", "menu")
	if _play_button != null:
		_play_button.grab_focus()


func play() -> void:
	var audio: Node = get_tree().root.get_node_or_null("AudioManager")
	if audio != null and audio.has_method("play_sfx"):
		audio.call("play_sfx", "click", 0.0)
	var run_state: Node = get_tree().root.get_node_or_null("RunState")
	if run_state != null and run_state.has_method("reset"):
		if _hero_selector != null and run_state.has_method("select_hero"):
			var heroes: Array[String] = ["bulbzy", "bzzz", "skratch"]
			run_state.call("select_hero", heroes[clampi(_hero_selector.selected, 0, 2)])
		if _sector_selector != null:
			run_state.set("selected_sector", _sector_selector.selected)
		run_state.call("reset")
	get_tree().change_scene_to_file(ARENA_SCENE_PATH)


func quit_game() -> void:
	get_tree().quit()
