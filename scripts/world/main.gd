extends Node2D
## Root coordinator for the main arena scene (spawns XP gems on enemy_died, tracks run time).

const XP_GEM_SCENE: PackedScene = preload("res://scenes/world/xp_gem.tscn")
const CHICKEN_DROP_CHANCE: float = 0.03
const COIN_DROP_CHANCE: float = 0.12

@export var world_seed: int = 0
@export var arena_half_extents: Vector2 = Vector2(1150.0, 560.0)

const PAUSE_MENU_SCRIPT = preload("res://scripts/ui/run_pause.gd")
const SUPPLY_CACHE_SCRIPT = preload("res://scripts/world/supply_cache.gd")
var _next_supply_time: float = 35.0
var _supply_index: int = 0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

@onready var _world: Node2D = $World
@onready var _floor_layer: TileMapLayer = $World/FloorLayer
@onready var _wall_layer: TileMapLayer = $World/WallLayer


func _ready() -> void:
	_rng.randomize()
	var state: Node = get_node_or_null("/root/RunState")
	var sector: int = 0
	if state != null:
		var value: Variant = state.get("selected_sector")
		sector = value if value is int else 0
	var tint: CanvasModulate = $NightTint
	var props: int = 30
	var spacing: float = 135.0
	var lights: int = 8
	match sector:
		1:
			props = 42
			spacing = 115.0
			lights = 5
			tint.color = Color(0.82, 0.65, 0.49, 1.0)
		2:
			props = 24
			spacing = 160.0
			lights = 10
			tint.color = Color(0.48, 0.70, 0.72, 1.0)
		3:
			props = 26
			spacing = 155.0
			lights = 6
			tint.color = Color(0.62, 0.67, 0.78)
		4:
			props = 48
			spacing = 110.0
			lights = 4
			tint.color = Color(0.72, 0.78, 0.42)
		5:
			props = 32
			spacing = 135.0
			lights = 9
			tint.color = Color(0.84, 0.53, 0.59)
		6:
			props = 28
			spacing = 145.0
			lights = 10
			tint.color = Color(0.62, 0.62, 0.72)
		7:
			props = 38
			spacing = 120.0
			lights = 5
			tint.color = Color(0.49, 0.72, 0.51)
		_:
			tint.color = Color(0.76, 0.72, 0.66, 1.0)
	WorldGenerator.generate(_world, _floor_layer, _wall_layer, arena_half_extents, props, lights, spacing, 175.0, world_seed, sector)
	var event_bus: Node = get_tree().root.get_node_or_null("EventBus")
	if event_bus != null:
		event_bus.connect("enemy_died", _on_enemy_died)
		event_bus.emit_signal("run_started")
	var pause_menu: Control = PAUSE_MENU_SCRIPT.new()
	$UILayer.add_child(pause_menu)
	get_tree().paused = false


func _process(delta: float) -> void:
	var run_state: Node = get_tree().root.get_node_or_null("RunState")
	if run_state != null:
		var t_val: Variant = run_state.get("time_sec")
		var cur_t: float = t_val if t_val is float else 0.0
		run_state.set("time_sec", cur_t + delta)
		if cur_t + delta >= _next_supply_time:
			_next_supply_time += 70.0
			if get_tree().get_nodes_in_group("supply_caches").size() < 3:
				call_deferred("_spawn_supply_cache")


func _on_enemy_died(death_position: Vector2, xp_value: int) -> void:
	if _world == null:
		return
	var state: Node = get_node_or_null("/root/RunState")
	if state != null:
		state.call("register_elimination")
	call_deferred("_spawn_xp_gem", death_position, xp_value)


func _spawn_xp_gem(death_position: Vector2, xp_value: int) -> void:
	if _world == null:
		return
	var gem: XpGem = null
	var pool: Node = get_tree().root.get_node_or_null("PoolManager")
	if pool != null and pool.has_method("acquire"):
		var gem_v: Variant = pool.call("acquire", "xp_gem", _world)
		gem = gem_v if gem_v is XpGem else null
	if gem == null:
		gem = XP_GEM_SCENE.instantiate() as XpGem
		_world.add_child(gem)
	gem.position = death_position
	gem.xp_value = xp_value

	var roll: float = _rng.randf()
	if roll < CHICKEN_DROP_CHANCE:
		_spawn_pooled_pickup("chicken", death_position + Vector2(14.0, 6.0))
	elif roll < CHICKEN_DROP_CHANCE + COIN_DROP_CHANCE:
		_spawn_pooled_pickup("coin", death_position + Vector2(14.0, 6.0))


func _spawn_pooled_pickup(key: String, pos: Vector2) -> void:
	if _world == null:
		return
	var pool: Node = get_tree().root.get_node_or_null("PoolManager")
	if pool != null and pool.has_method("acquire"):
		var node_v: Variant = pool.call("acquire", key, _world)
		if node_v is Node2D:
			var n2d: Node2D = node_v
			n2d.position = pos


func _spawn_supply_cache() -> void:
	if not is_inside_tree() or _world == null:
		return
	var cache: Area2D = SUPPLY_CACHE_SCRIPT.new()
	var points: Array[Vector2] = [Vector2(350, 0), Vector2(-350, 0), Vector2(0, 290), Vector2(0, -290)]
	cache.position = points[_supply_index % points.size()]
	_supply_index += 1
	_world.add_child(cache)
