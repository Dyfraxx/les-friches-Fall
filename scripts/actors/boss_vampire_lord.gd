class_name BossVampireLord
extends EnemyBase
## Vampire Lord boss spawned at boss_spawn_time_sec. Emits boss bar signals.

@export var boss_name: String = "Vampire Lord"
var phase: int = 1
var _initial_speed: float = 88.0
var _sector: int = 0
var _attack_clock: float = 0.0
var _warning_left: float = 0.0
var _strike_point: Vector2 = Vector2.ZERO
var _strike_radius: float = 96.0
var _strike_damage: int = 18
var _warning_active: bool = false
var _base_tint: Color = Color.WHITE
var _strike_points: Array[Vector2] = []
var _attack_serial: int = 0


func _ready() -> void:
	super._ready()
	_initial_speed = move_speed
	add_to_group("bosses")
	if data != null and not data.display_name.is_empty():
		boss_name = data.display_name
	var state: Node = get_node_or_null("/root/RunState")
	if state != null:
		var selected: Variant = state.get("selected_sector")
		var sector_id: int = selected if selected is int else 0
		_sector = clampi(sector_id, 0, 7)
	match _sector:
		0:
			boss_name = "Le Collecteur"
		1:
			boss_name = "Le Broyeur"
			max_hp = roundi(max_hp * 1.25)
			move_speed *= 0.85
			_strike_radius = 132.0
			_strike_damage = 24
			_base_tint = Color(1.0, 0.72, 0.44)
		2:
			boss_name = "Le Contremaître"
			max_hp = roundi(max_hp * 1.1)
			move_speed *= 1.2
			_strike_radius = 80.0
			_strike_damage = 16
			_base_tint = Color(0.55, 0.9, 1.0)
		3, 4, 5, 6, 7:
			var names: Array[String] = ["Le Dérailleur", "L'Avaleur", "Le Préfet", "Le Régulateur", "La Racine"]
			boss_name = names[_sector - 3]
			max_hp = roundi(max_hp * (1.15 + float(_sector - 3) * 0.12))
			move_speed *= 0.95 + float(_sector - 3) * 0.06
			_strike_radius = 90.0 + float(_sector - 3) * 9.0
			_strike_damage = 18 + (_sector - 3) * 2
			_base_tint = Color(0.85, 0.72, 0.9).lerp(Color(0.55, 1.0, 0.55), float(_sector - 3) / 4.0)
	hp = max_hp
	_initial_speed = move_speed
	if _sprite != null:
		_sprite.self_modulate = _base_tint
	var custom_path: String = "res://assets/friches/bosses/sector_%d.png" % _sector
	if _sprite != null and ResourceLoader.exists(custom_path):
		var texture_resource: Resource = load(custom_path)
		if texture_resource is Texture2D:
			_friches_frames = [texture_resource]
			_sprite.texture = texture_resource
			_sprite.scale = Vector2.ONE * (150.0 / maxf(1.0, float(_sprite.texture.get_height())))
			_sprite.offset = Vector2(0, -float(_sprite.texture.get_height()) * 0.45)
			_base_tint = Color.WHITE
			_sprite.self_modulate = Color.WHITE
			var unlit := CanvasItemMaterial.new()
			unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			_sprite.material = unlit
	var bus: Node = get_tree().root.get_node_or_null("EventBus")
	if bus != null:
		bus.emit_signal("boss_spawned", boss_name, max_hp)


func take_damage(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	var prev_hp: int = hp
	super.take_damage(amount)
	if not is_dead:
		_update_phase()
	if hp != prev_hp:
		var bus: Node = get_tree().root.get_node_or_null("EventBus")
		if bus != null:
			bus.emit_signal("boss_hp_changed", hp, max_hp)


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	velocity = Vector2.ZERO
	var bus: Node = get_tree().root.get_node_or_null("EventBus")
	if bus != null:
		bus.emit_signal("enemy_died", global_position, xp_value)
		bus.emit_signal("boss_died")
	queue_free()


func _update_phase() -> void:
	var ratio: float = float(hp) / maxf(1.0, float(max_hp))
	var next_phase: int = 1
	if ratio <= 0.30:
		next_phase = 3
	elif ratio <= 0.65:
		next_phase = 2
	if next_phase == phase:
		return
	phase = next_phase
	move_speed = _initial_speed * (1.0 + 0.25 * float(phase - 1))
	var hitbox: Node = get_node_or_null("Hitbox")
	if hitbox != null and data != null:
		hitbox.set("damage", roundi(float(data.contact_damage) * (1.0 + 0.2 * float(phase - 1))))
	if _sprite != null:
		_sprite.self_modulate = _base_tint * (Color(1.0, 0.75, 0.55) if phase == 2 else Color(1.0, 0.45, 0.35))

func _update_visual(to_target: Vector2, delta: float) -> void:
	super._update_visual(to_target, delta)
	if _sprite != null and not _friches_frames.is_empty():
		_sprite.scale = Vector2.ONE * (150.0 / maxf(1.0, float(_sprite.texture.get_height())))

## Telegraph a ground attack; player can evade before the impact.
func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if _warning_active:
		velocity = Vector2.ZERO
		_warning_left -= delta
		if _warning_left <= 0.0:
			_warning_active = false
			if is_instance_valid(target) and target.has_method("take_damage"):
				for point: Vector2 in _strike_points:
					if target.global_position.distance_to(point) <= _strike_radius:
						target.call("take_damage", _strike_damage + 4 * (phase - 1))
						break
			_strike_points.clear()
			queue_redraw()
		return
	super._physics_process(delta)
	_attack_clock += delta
	var interval: float = maxf(2.4, (5.0 if _sector == 1 else 4.0 if _sector == 0 else 3.2) - 0.5 * (phase - 1))
	if _attack_clock >= interval and is_instance_valid(target):
		_attack_clock = 0.0
		_strike_point = global_position if _sector == 1 else target.global_position
		if _sector == 1 and target.global_position.distance_to(global_position) > _strike_radius * 1.7:
			return
		_strike_points = attack_pattern(target.global_position)
		_attack_serial += 1
		_warning_active = true
		_warning_left = 1.0 if _sector in [1, 4, 6] else 0.8
		queue_redraw()

func _draw() -> void:
	if _warning_active:
		for point: Vector2 in _strike_points:
			var center: Vector2 = to_local(point)
			draw_circle(center, _strike_radius, Color(1.0, 0.2, 0.12, 0.18))
			draw_arc(center, _strike_radius, 0.0, TAU, 48, Color(1.0, 0.38, 0.14, 0.9), 3.0, true)


func attack_pattern(aim: Vector2) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var axis: Vector2 = (aim - global_position).normalized()
	if axis == Vector2.ZERO:
		axis = Vector2.RIGHT
	match _sector:
		0:
			points.append(aim)
		1:
			points.append(global_position)
		2:
			for i: int in range(-1, 2):
				points.append(aim + axis.orthogonal() * float(i) * 145.0)
		3:
			for i: int in range(1, 4):
				points.append(global_position + axis * float(i) * 160.0)
		4:
			for i: int in range(3):
				points.append(aim + Vector2.from_angle(float(i) * TAU / 3.0) * 170.0)
		5:
			points.append(aim + axis.orthogonal() * 110.0)
			points.append(aim - axis.orthogonal() * 110.0)
		6:
			for i: int in range(4):
				points.append(aim + Vector2.from_angle(float(i) * TAU / 4.0) * 210.0)
		7:
			points.append(aim)
			for i: int in range(phase + 1):
				points.append(aim + Vector2.from_angle(float(i) * TAU / float(phase + 1) + float(_attack_serial) * 0.6) * 220.0)
	return points
