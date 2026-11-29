class_name BossVampireLord
extends EnemyBase
## Vampire Lord boss spawned at boss_spawn_time_sec. Emits boss bar signals.

@export var boss_name: String = "Vampire Lord"
var phase: int = 1
var _initial_speed: float = 88.0


func _ready() -> void:
	super._ready()
	_initial_speed = move_speed
	add_to_group("bosses")
	if data != null and not data.display_name.is_empty():
		boss_name = data.display_name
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
		_sprite.self_modulate = Color(1.0, 0.75, 0.55) if phase == 2 else Color(1.0, 0.45, 0.35)
