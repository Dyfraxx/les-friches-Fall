extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene: PackedScene = preload("res://scenes/actors/player.tscn")
	var player: Player = scene.instantiate() as Player
	root.add_child(player)
	player.set_physics_process(false)
	var sprite: AnimatedSprite2D = player.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var frames := SpriteFrames.new()
	frames.add_animation(&"walk_se")
	for y: int in [100, 145]:
		var img: Image = Image.create(256, 256, false, Image.FORMAT_RGBA8)
		img.fill(Color.TRANSPARENT)
		img.fill_rect(Rect2i(70, y - 70, 60, 70), Color.WHITE)
		img.set_pixel(100, 230, Color(1.0, 1.0, 1.0, 0.02))
		img.set_pixel(110, 231, Color.WHITE)
		frames.add_frame(&"walk_se", ImageTexture.create_from_image(img))
	sprite.sprite_frames = frames
	player.set("_custom_grounded", true)
	player.set("_art_scale", 1.0)
	sprite.play(&"walk_se")
	sprite.pause()
	for i: int in range(2):
		sprite.frame = i
		player.call("_apply_ground_offset")
		var bottom: float = 100.0 if i == 0 else 145.0
		assert(absf(sprite.position.y + bottom - 128.0 - 6.0) < 0.1)
	assert(player.projectile_origin(Vector2.RIGHT).x > player.global_position.x)
	assert(player.projectile_origin(Vector2.LEFT).x < player.global_position.x)
	var ctrl: WeaponController = player.get_node("WeaponController") as WeaponController
	assert(ctrl.unlocked_modes == 2)
	ctrl.claim_weapon_cache()
	assert(ctrl.ranged_pellets() == 5)
	ctrl.claim_weapon_cache()
	assert(ctrl.ranged_power() > 2.0)
	print("TEST HERO GROUNDING AND ARSENAL PASSED")
	quit(0)
