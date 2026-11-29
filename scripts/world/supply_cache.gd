class_name SupplyCache
extends Area2D
## Single-use supply crate. No physics body or external asset required.

@export var heal_amount: int = 25
@export var gold_amount: int = 4
var collected: bool = false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 26.0
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)
	add_to_group("supply_caches")

func _draw() -> void:
	draw_circle(Vector2.ZERO, 30.0, Color(0.2, 0.9, 0.68, 0.16))
	draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 32, Color(0.3, 0.95, 0.72), 2.0, true)
	draw_rect(Rect2(-18, -28, 36, 27), Color(0.22, 0.32, 0.29))
	draw_rect(Rect2(-18, -28, 36, 27), Color(0.83, 0.65, 0.31), false, 2.0)
	draw_rect(Rect2(-3, -23, 6, 17), Color(0.6, 0.95, 0.78))
	draw_rect(Rect2(-9, -17, 18, 5), Color(0.6, 0.95, 0.78))

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		collect()

func collect() -> void:
	if collected:
		return
	var state: Node = get_node_or_null("/root/RunState")
	if state == null:
		return
	var hp: int = state.get("hp")
	var max_hp: int = state.get("max_hp")
	if hp <= 0:
		return
	collected = true
	var gold: int = state.get("gold")
	hp = mini(max_hp, hp + heal_amount)
	gold += gold_amount
	state.set("hp", hp)
	state.set("gold", gold)
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null:
		bus.emit_signal("player_hurt", hp, max_hp)
		bus.emit_signal("gold_collected", gold_amount, gold)
	queue_free()
