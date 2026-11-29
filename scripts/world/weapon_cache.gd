extends Node2D
var controller: Node2D
var age: float = 0.0
func _ready() -> void:
	z_index = 3
	var label := Label.new()
	label.text = "ARSENAL"
	label.position = Vector2(-29, -35)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	add_child(label)

func _physics_process(delta: float) -> void:
	age += delta
	if age >= 45.0 or not is_instance_valid(controller):
		queue_free()
		return
	var hero: Node2D = controller.get_parent() as Node2D
	if hero != null and global_position.distance_squared_to(hero.global_position) < 38.0 * 38.0:
		controller.call("claim_weapon_cache")
		queue_free()
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, 19.0 + sin(age * 5.0) * 2.0, Color(1.0, 0.7, 0.1, 0.22))
	draw_rect(Rect2(-13, -10, 26, 20), Color(0.15, 0.2, 0.23))
	draw_rect(Rect2(-13, -10, 26, 20), Color(1.0, 0.7, 0.1), false, 2.0)
	draw_line(Vector2(-9, 0), Vector2(9, 0), Color(1.0, 0.7, 0.1), 3.0)
	draw_line(Vector2(0, -6), Vector2(0, 6), Color(1.0, 0.7, 0.1), 3.0)
