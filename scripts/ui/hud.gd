class_name Hud
extends Control
## Gameplay HUD displaying run timer, player HP, and XP/level progress.

@onready var _timer_label: Label = $TopBar/TimerLabel
@onready var _hp_bar: ProgressBar = $TopBar/HpBox/HpBar
@onready var _hp_label: Label = $TopBar/HpBox/HpLabel
@onready var _level_label: Label = $TopBar/XpBox/LevelLabel
@onready var _xp_bar: ProgressBar = $TopBar/XpBox/XpBar
@onready var _gold_label: Label = $TopBar/GoldChip/GoldLabel
@onready var _boss_box: Control = $BossBox
@onready var _boss_label: Label = $BossBox/BossLabel
@onready var _boss_bar: ProgressBar = $BossBox/BossBar


var _sector_stats: Label
var _mission_status: Label
var _status_tick: float = 0.0
var _combat_hint: Label
var _dash_bar: ProgressBar
var _contract_label: Label
var _arsenal_label: Label

func _ready() -> void:
	_sector_stats = Label.new()
	_sector_stats.position = Vector2(18, 88)
	_sector_stats.add_theme_font_size_override("font_size", 18)
	_sector_stats.add_theme_color_override("font_color", Color(1.0, 0.84, 0.52))
	_sector_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sector_stats)
	_mission_status = Label.new()
	_mission_status.position = Vector2(18, 114)
	_mission_status.add_theme_font_size_override("font_size", 16)
	_mission_status.add_theme_color_override("font_color", Color(0.55, 0.9, 0.82))
	_mission_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mission_status)
	_combat_hint = Label.new()
	_combat_hint.position = Vector2(18, 140)
	_combat_hint.add_theme_font_size_override("font_size", 14)
	_combat_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_combat_hint)
	_dash_bar = ProgressBar.new()
	_dash_bar.position = Vector2(18, 164)
	_dash_bar.size = Vector2(180, 8)
	_dash_bar.max_value = 1.0
	_dash_bar.show_percentage = false
	_dash_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dash_bar)
	_contract_label = Label.new()
	_contract_label.position = Vector2(18, 182)
	_contract_label.add_theme_font_size_override("font_size", 16)
	_contract_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.52))
	_contract_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_contract_label)
	_arsenal_label = Label.new()
	_arsenal_label.position = Vector2(18, 207)
	_arsenal_label.add_theme_font_size_override("font_size", 16)
	_arsenal_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.28))
	_arsenal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_arsenal_label)
	var bus: Node = get_tree().root.get_node_or_null("EventBus")
	if bus != null:
		bus.connect("player_hurt", _on_player_hurt)
		bus.connect("xp_collected", _on_xp_collected)
		bus.connect("level_up", _on_level_up)
		bus.connect("gold_collected", _on_gold_collected)
		bus.connect("run_started", _refresh_all)
		bus.connect("boss_spawned", _on_boss_spawned)
		bus.connect("boss_hp_changed", _on_boss_hp_changed)
		bus.connect("boss_died", _on_boss_died)
	if _boss_box != null:
		_boss_box.visible = false
	_refresh_all()


func _process(delta: float) -> void:
	_refresh_timer()
	_status_tick += delta
	if _status_tick < 0.1:
		return
	_status_tick = 0.0
	_refresh_mission_status()
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null:
		var ctrl: WeaponController = player.get_node_or_null("WeaponController") as WeaponController
		if ctrl != null:
			_arsenal_label.text = ctrl.arsenal_status() + " | R / R1"
		var cd: Variant = player.get("_dash_cooldown")
		var remaining: float = cd if cd is float else 0.0
		_dash_bar.value = clampf(1.0 - remaining / 1.1, 0.0, 1.0)
		_combat_hint.text = "ESQUIVE : " + ("PRÊTE" if remaining <= 0.0 else "RECHARGE") + ("  |  CROIX : ATTAQUE  CARRÉ : TIR  TRIANGLE : AURA  ROND : ESQUIVE" if not Input.get_connected_joypads().is_empty() else "  |  ESPACE : ATTAQUE  E : TIR  Q : AURA  MAJ : ESQUIVE")
	if _sector_stats != null:
		var state: Node = get_node_or_null("/root/RunState")
		if state != null and state.has_method("sector_name"):
			if state.has_method("contract_status"):
				_contract_label.text = str(state.call("contract_status"))
			_sector_stats.text = "%s  |  ÉLIMINATIONS : %s" % [state.call("sector_name"), state.get("kills")]


func _refresh_all() -> void:
	var run_state: Node = get_tree().root.get_node_or_null("RunState")
	if run_state == null:
		return
	var hp_v: Variant = run_state.get("hp")
	var max_v: Variant = run_state.get("max_hp")
	var cur_hp: int = hp_v if hp_v is int else 100
	var max_hp: int = max_v if max_v is int else 100
	_update_hp(cur_hp, max_hp)
	_refresh_xp()
	_refresh_gold()
	_refresh_timer()
	_refresh_mission_status()


func _refresh_gold() -> void:
	if _gold_label == null:
		return
	var run_state: Node = get_tree().root.get_node_or_null("RunState")
	var g: int = 0
	if run_state != null:
		var g_v: Variant = run_state.get("gold")
		g = g_v if g_v is int else 0
	_gold_label.text = str(g)


func _on_gold_collected(_amount: int, total_gold: int) -> void:
	if _gold_label != null:
		_gold_label.text = str(total_gold)


func _refresh_timer() -> void:
	if _timer_label == null:
		return
	var run_state: Node = get_tree().root.get_node_or_null("RunState")
	var t: float = 0.0
	if run_state != null:
		var t_v: Variant = run_state.get("time_sec")
		t = t_v if t_v is float else 0.0
	var total_sec: int = maxi(0, floori(t))
	var mins: int = total_sec / 60
	var secs: int = total_sec % 60
	_timer_label.text = "%02d:%02d" % [mins, secs]


func _update_hp(current_hp: int, max_hp: int) -> void:
	if _hp_bar != null:
		_hp_bar.max_value = float(maxi(1, max_hp))
		_hp_bar.value = float(maxi(0, current_hp))
	if _hp_label != null:
		_hp_label.text = "PV %d / %d" % [maxi(0, current_hp), maxi(1, max_hp)]


func _refresh_xp() -> void:
	var run_state: Node = get_tree().root.get_node_or_null("RunState")
	if run_state == null:
		return
	var lvl_v: Variant = run_state.get("level")
	var xp_v: Variant = run_state.get("xp")
	var lvl: int = lvl_v if lvl_v is int else 1
	var cur_xp: int = xp_v if xp_v is int else 0
	var need: int = 10 * lvl
	if run_state.has_method("xp_needed_for"):
		var need_v: Variant = run_state.call("xp_needed_for", lvl)
		need = need_v if need_v is int else need
	if _level_label != null:
		_level_label.text = "NIV %d" % lvl
	if _xp_bar != null:
		_xp_bar.max_value = float(maxi(1, need))
		_xp_bar.value = float(clampi(cur_xp, 0, need))


func _on_player_hurt(current_hp: int, max_hp: int) -> void:
	_update_hp(current_hp, max_hp)


func _on_xp_collected(_amount: int, _total_xp: int) -> void:
	_refresh_xp()


func _on_level_up(_new_level: int) -> void:
	_refresh_xp()


func _on_boss_spawned(boss_name: String, max_hp: int) -> void:
	if _boss_box != null:
		_boss_box.visible = true
	if _boss_label != null:
		_boss_label.text = boss_name
	if _boss_bar != null:
		_boss_bar.max_value = float(maxi(1, max_hp))
		_boss_bar.value = float(maxi(1, max_hp))


func _on_boss_hp_changed(current_hp: int, max_hp: int) -> void:
	if _boss_bar != null:
		_boss_bar.max_value = float(maxi(1, max_hp))
		_boss_bar.value = float(maxi(0, current_hp))


func _on_boss_died() -> void:
	if _boss_box != null:
		_boss_box.visible = false


func _refresh_mission_status() -> void:
	if _mission_status == null:
		return
	if _boss_box != null and _boss_box.visible:
		_mission_status.text = "OBJECTIF : NEUTRALISER LE BOSS"
		return
	var state: Node = get_node_or_null("/root/RunState")
	if state == null:
		return
	var elapsed_value: Variant = state.get("time_sec")
	var elapsed: float = elapsed_value if elapsed_value is float else 0.0
	var spawner: Node = get_node_or_null("../../World/Spawner")
	var deadline: float = 600.0
	if spawner != null:
		var deadline_value: Variant = spawner.get("boss_spawn_time_sec")
		deadline = deadline_value if deadline_value is float else deadline
	var remaining: int = maxi(0, ceili(deadline - elapsed))
	var event_name: String = ""
	if spawner != null and spawner.has_method("wave_event_name"):
		event_name = "  |  " + str(spawner.call("wave_event_name", elapsed))
	_mission_status.text = ("OBJECTIF : SURVIVRE  |  BOSS DANS %02d:%02d" % [remaining / 60, remaining % 60]) + event_name
