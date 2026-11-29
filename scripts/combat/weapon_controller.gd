class_name WeaponController
extends Node2D
## Manages equipped weapons on the player, equipping new WeaponData and upgrading existing ones.

@export var starting_weapons: Array[WeaponData] = []

var manual_combat: bool = true
var ranged_mode: int = 0
var unlocked_modes: int = 2
var _cache_kills: int = 0
var _cache_count: int = 0
const RANGED_NAMES: Array[String] = ["Impulsion", "Rafale", "Dispersion", "Canon lourd"]
const CACHE_SCRIPT = preload("res://scripts/world/weapon_cache.gd")

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("cycle_weapon"):
		ranged_mode = (ranged_mode + 1) % unlocked_modes
		_show_arsenal_notice("ARME : " + RANGED_NAMES[ranged_mode])

func arsenal_status() -> String:
	return "ARME : %s (%d/%d) | CAISSE DANS %d ÉLIM." % [RANGED_NAMES[ranged_mode], unlocked_modes, RANGED_NAMES.size(), 1 + (4 - _cache_kills % 10 + 10) % 10]

func ranged_cadence() -> float:
	var values: Array[float] = [1.0, 0.48, 1.12, 1.55]
	return values[ranged_mode]

func ranged_power() -> float:
	var values: Array[float] = [1.0, 0.70, 0.78, 2.5]
	return values[ranged_mode]

func ranged_pellets() -> int:
	return 5 if ranged_mode == 2 else 1

func _on_cache_enemy_died(pos: Vector2, _xp: int) -> void:
	_cache_kills += 1
	if _cache_kills % 10 != 5:
		return
	var world: Node = get_parent().get_parent()
	if world == null:
		return
	var cache := CACHE_SCRIPT.new()
	cache.controller = self
	world.call_deferred("add_child", cache)
	cache.set_deferred("global_position", pos)

func claim_weapon_cache() -> void:
	_cache_count += 1
	if unlocked_modes < RANGED_NAMES.size():
		unlocked_modes += 1
		ranged_mode = unlocked_modes - 1
		_show_arsenal_notice("NOUVELLE ARME : " + RANGED_NAMES[ranged_mode])
	elif not has_weapon("scrap_bomb"):
		equip_weapon(load("res://resources/weapons/scrap_bomb.tres") as WeaponData)
		_show_arsenal_notice("BOMBE DE FERRAILLE DÉBLOQUÉE")
	else:
		var ids: Array[String] = ["holy_bolt", "scrap_bomb", "whip", "spirit_aura"]
		for i: int in range(ids.size()):
			if upgrade_weapon(ids[(_cache_count + i) % ids.size()]):
				_show_arsenal_notice("ARME AMÉLIORÉE")
				return
		damage_multiplier += 0.08
		_show_arsenal_notice("DÉGÂTS +8%")

func _show_arsenal_notice(message: String) -> void:
	var notice := Label.new()
	notice.text = message
	notice.position = Vector2(-110, -120)
	notice.z_index = 20
	notice.add_theme_color_override("font_color", Color(1.0, 0.83, 0.25))
	add_child(notice)
	var tween: Tween = notice.create_tween()
	tween.tween_interval(1.6)
	tween.tween_property(notice, "modulate:a", 0.0, 0.35)
	tween.tween_callback(notice.queue_free)


func wants_attack(action: StringName) -> bool:
	# Keep standalone weapon tests and unattended headless simulations automatic.
	if DisplayServer.get_name() == "headless":
		return true
	return not manual_combat or Input.is_action_pressed(action)

var damage_multiplier: float = 1.0
var cooldown_multiplier: float = 1.0

var _weapons: Dictionary = {} # String id -> Node2D
var _levels: Dictionary = {}  # String id -> int
var _datas: Dictionary = {}   # String id -> WeaponData


func _ready() -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null:
		bus.connect("enemy_died", _on_cache_enemy_died)
	# Register any pre-placed sibling WhipWeapon on Player for backwards compatibility.
	var parent_node: Node = get_parent()
	if parent_node != null:
		var whip: Node2D = parent_node.get_node_or_null("WhipWeapon") as Node2D
		if whip != null:
			var w_data_v: Variant = whip.get("data")
			var w_data: WeaponData = w_data_v if w_data_v is WeaponData else null
			var w_id: String = w_data.id if w_data != null and not w_data.id.is_empty() else "whip"
			_weapons[w_id] = whip
			_levels[w_id] = 1
			if w_data != null:
				_datas[w_id] = w_data
			if whip.has_method("set_controller"):
				whip.call("set_controller", self)

	var state: Node = get_node_or_null("/root/RunState")
	if state != null:
		var hero_value: Variant = state.get("selected_hero")
		var hero: String = hero_value if hero_value is String else ""
		match hero:
			"bulbzy":
				damage_multiplier = 1.15
				equip_weapon(load("res://resources/weapons/spirit_aura.tres") as WeaponData)
			"bzzz":
				cooldown_multiplier = 0.8
				equip_weapon(load("res://resources/weapons/holy_bolt.tres") as WeaponData)
			"skratch":
				damage_multiplier = 1.25

	if not has_weapon("holy_bolt"):
		equip_weapon(load("res://resources/weapons/holy_bolt.tres") as WeaponData)
	if not has_weapon("spirit_aura"):
		equip_weapon(load("res://resources/weapons/spirit_aura.tres") as WeaponData)

	for data: WeaponData in starting_weapons:
		if data != null and not has_weapon(data.id):
			equip_weapon(data)


func has_weapon(weapon_id: String) -> bool:
	return _weapons.has(weapon_id)


func get_weapon(weapon_id: String) -> Node2D:
	var w_v: Variant = _weapons.get(weapon_id, null)
	return w_v if w_v is Node2D else null


func get_weapon_level(weapon_id: String) -> int:
	var lvl_v: Variant = _levels.get(weapon_id, 0)
	return lvl_v if lvl_v is int else 0


func can_upgrade_weapon(weapon_id: String) -> bool:
	if not has_weapon(weapon_id):
		return false
	var data_v: Variant = _datas.get(weapon_id, null)
	var data: WeaponData = data_v if data_v is WeaponData else null
	var max_lvl: int = data.max_level if data != null else 5
	return get_weapon_level(weapon_id) < max_lvl


func equip_weapon(data: WeaponData) -> Node2D:
	if data == null or data.id.is_empty():
		return null
	if has_weapon(data.id):
		upgrade_weapon(data.id)
		return get_weapon(data.id)
	if data.weapon_scene == null:
		return null
	var weapon_node: Node2D = data.weapon_scene.instantiate() as Node2D
	if weapon_node == null:
		return null
	weapon_node.name = data.id.to_pascal_case() + "Weapon"
	if weapon_node.get("data") != null or "data" in weapon_node:
		weapon_node.set("data", data)
	if weapon_node.has_method("set_controller"):
		weapon_node.call("set_controller", self)
	add_child(weapon_node)
	_weapons[data.id] = weapon_node
	_levels[data.id] = 1
	_datas[data.id] = data
	return weapon_node


func upgrade_weapon(weapon_id: String) -> bool:
	if not can_upgrade_weapon(weapon_id):
		return false
	var weapon_node: Node2D = get_weapon(weapon_id)
	var new_lvl: int = get_weapon_level(weapon_id) + 1
	_levels[weapon_id] = new_lvl
	if weapon_node != null and weapon_node.has_method("upgrade"):
		weapon_node.call("upgrade")
	return true
