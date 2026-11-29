class_name ScrapBombWeapon
extends Node2D
var data: WeaponData
var controller: WeaponController
var remaining: float = 0.0
var rank: int = 1

func set_controller(value: WeaponController) -> void:
	controller = value

func upgrade() -> void:
	rank = mini(5, rank + 1)

func _physics_process(delta: float) -> void:
	remaining = maxf(0.0, remaining - delta)
	if remaining > 0.0 or controller == null or not controller.wants_attack(&"attack_special"):
		return
	var targets: Array[Node] = get_tree().get_nodes_in_group("enemies")
	var nearest: Node2D = null
	var distance: float = 240.0 * 240.0
	for candidate: Node in targets:
		if candidate is EnemyBase:
			var actor: EnemyBase = candidate as EnemyBase
			if actor.is_dead:
				continue
			var d: float = global_position.distance_squared_to(actor.global_position)
			if d < distance:
				distance = d
				nearest = actor
	if nearest == null:
		return
	remaining = maxf(1.0, (3.8 - float(rank - 1) * 0.35) * controller.cooldown_multiplier)
	var blast: Vector2 = nearest.global_position
	var radius: float = 85.0 + float(rank - 1) * 12.0
	var damage: int = roundi((22.0 + float(rank - 1) * 7.0) * controller.damage_multiplier)
	for candidate: Node in targets:
		if is_instance_valid(candidate) and candidate is EnemyBase:
			var actor: EnemyBase = candidate as EnemyBase
			if actor.global_position.distance_squared_to(blast) <= radius * radius:
				actor.take_damage(damage)
	var effect := Node2D.new()
	var ring := Polygon2D.new()
	var points := PackedVector2Array()
	for i: int in range(32):
		points.append(Vector2.from_angle(TAU * float(i) / 32.0) * radius)
	ring.polygon = points
	ring.color = Color(1.0, 0.48, 0.12, 0.48)
	effect.add_child(ring)
	add_child(effect)
	effect.global_position = blast
	var tween: Tween = effect.create_tween()
	tween.tween_property(effect, "modulate:a", 0.0, 0.3)
	tween.tween_callback(effect.queue_free)
