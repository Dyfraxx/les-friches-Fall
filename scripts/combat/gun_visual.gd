extends Node2D
var remaining: float = 0.0
var heading: Vector2 = Vector2.RIGHT
var anchor: Vector2 = Vector2.ZERO

func _ready() -> void:
	hide()

func fire(center: Vector2, direction: Vector2) -> void:
	anchor = center
	heading = direction.normalized() if direction.length_squared() > 0.01 else Vector2.RIGHT
	remaining = 0.28
	position = anchor
	rotation = heading.angle()
	show()
	queue_redraw()

func _process(delta: float) -> void:
	if remaining <= 0.0:
		return
	remaining = maxf(0.0, remaining - delta)
	if remaining <= 0.0:
		hide()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(10, -5, 23, 10), Color(0.08, 0.12, 0.16))
	draw_rect(Rect2(11, -4, 20, 3), Color(0.63, 0.69, 0.71))
	draw_rect(Rect2(29, -3, 11, 6), Color(0.25, 0.32, 0.35))
	draw_rect(Rect2(13, 4, 6, 8), Color(0.19, 0.12, 0.08))
	draw_line(Vector2(15, 0), Vector2(25, 0), Color(0.2, 0.9, 0.95), 2.0)
	if remaining > 0.19:
		draw_circle(Vector2(40, 0), 5.0, Color(1.0, 0.82, 0.35))
		draw_line(Vector2(40, 0), Vector2(51, 0), Color(1.0, 0.95, 0.65), 3.0, true)
