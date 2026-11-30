class_name Player
extends CharacterBody2D
## Playable character controlled via Input Map actions in isometric 2D space.

@export var move_speed: float = 185.0
@export var acceleration: float = 1350.0
@export var friction: float = 1650.0
@export var iso_y_scale: float = 0.75
@export var invuln_duration: float = 0.6
@export var camera_look_ahead: float = 24.0
@export var camera_look_smooth: float = 4.5

var _action_anim_left: float = 0.0
var _custom_grounded: bool = false
const GROUND_CONTACT_Y: float = 6.0
var _contact_shadow: Polygon2D
var _art_scale: float = 1.0
var _frame_bounds: Dictionary[int, Rect2] = {}
var _art_faces_left: bool = false
var _aim_visual: Vector2 = Vector2.RIGHT
var _muzzle_flash: float = 0.0
var _gun_visual: Node2D
const GUN_VISUAL = preload("res://scripts/combat/gun_visual.gd")
var _last_direction: Vector2 = Vector2.RIGHT
var _dash_cooldown: float = 0.0
var _dash_time: float = 0.0
var _dash_direction: Vector2 = Vector2.RIGHT
var _invuln_timer: float = 0.0
var _is_dead: bool = false
var _facing_back: bool = false
var _last_step_frame: int = -1
var _shake_strength: float = 0.0
var _look_offset: Vector2 = Vector2.ZERO

@onready var _anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _shadow: Sprite2D = get_node_or_null("Shadow") as Sprite2D
@onready var _camera: Camera2D = get_node_or_null("Camera2D") as Camera2D
@onready var _hurtbox: Area2D = $Hurtbox


func _ready() -> void:
	add_to_group("player")
	var state: Node = get_node_or_null("/root/RunState")
	if state != null and state.has_method("hero_speed"):
		var speed_value: Variant = state.call("hero_speed")
		if speed_value is float:
			move_speed *= speed_value
	_load_friches_hero(state)
	_anim_sprite.frame_changed.connect(_apply_ground_offset)
	_anim_sprite.animation_changed.connect(_apply_ground_offset)
	_gun_visual = GUN_VISUAL.new()
	_gun_visual.z_index = 2
	add_child(_gun_visual)
	if _hurtbox != null:
		_hurtbox.area_entered.connect(_on_hurtbox_area_entered)


func _physics_process(delta: float) -> void:
	if _muzzle_flash > 0.0:
		_muzzle_flash = maxf(0.0, _muzzle_flash - delta)
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)

	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	if not _is_dead:
		var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		_action_anim_left = maxf(0.0, _action_anim_left - delta)
		if input_dir != Vector2.ZERO:
			_last_direction = input_dir.normalized()
		if Input.is_action_just_pressed("dash") and _dash_cooldown <= 0.0:
			_dash_direction = _last_direction
			_dash_time = 0.16
			play_action_animation("dodge", _dash_direction)
			_dash_cooldown = 1.1
			_invuln_timer = maxf(_invuln_timer, 0.22)
		if _dash_time > 0.0:
			_dash_time -= delta
			velocity = Vector2(_dash_direction.x, _dash_direction.y * iso_y_scale) * move_speed * 2.6
			move_and_slide()
		else:
			apply_move(input_dir, delta)
		_update_visual(input_dir, delta)
		_update_camera(delta)
		_check_overlapping_hitboxes()


## Applies isometric-scaled acceleration/friction and calls move_and_slide().
func apply_move(direction: Vector2, delta: float) -> void:
	if direction == Vector2.ZERO:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
		_last_step_frame = -1
	else:
		var dir: Vector2 = direction.normalized()
		var target_vel: Vector2 = Vector2(dir.x, dir.y * iso_y_scale) * move_speed
		velocity = velocity.move_toward(target_vel, acceleration * delta)
	move_and_slide()


## Helper for headless CI tests to move the player without real input events.
func apply_move_for_test(direction: Vector2, delta: float) -> void:
	apply_move(direction, delta)


## Applies contact damage if not currently invulnerable or dead.
func take_damage(amount: int) -> void:
	if _is_dead or _invuln_timer > 0.0 or amount <= 0:
		return

	_invuln_timer = invuln_duration
	var run_state: Node = get_tree().root.get_node_or_null("RunState")
	var event_bus: Node = get_tree().root.get_node_or_null("EventBus")
	if run_state == null:
		return

	var hp_val: Variant = run_state.get("hp")
	var max_hp_val: Variant = run_state.get("max_hp")
	var current_hp: int = hp_val if hp_val is int else 0
	var max_hp: int = max_hp_val if max_hp_val is int else 100
	current_hp = maxi(0, current_hp - amount)
	run_state.set("hp", current_hp)

	if event_bus != null:
		event_bus.emit_signal("player_hurt", current_hp, max_hp)
	if _anim_sprite != null:
		HitFeedback.flash_node(_anim_sprite, 0.12)
	add_camera_shake(4.5)
	if is_inside_tree():
		HitFeedback.spawn_damage_number(get_tree(), global_position, amount, true)

	if current_hp <= 0:
		play_action_animation("death")
		_is_dead = true
		velocity = Vector2.ZERO
		if _anim_sprite != null:
			_anim_sprite.process_mode = Node.PROCESS_MODE_ALWAYS
		if _anim_sprite != null and not String(_anim_sprite.animation).begins_with("death_"):
			_anim_sprite.stop()
		if event_bus != null:
			event_bus.emit_signal("player_died")


func add_camera_shake(amount: float) -> void:
	_shake_strength = minf(12.0, _shake_strength + maxf(0.0, amount))


func _update_camera(delta: float) -> void:
	if _camera == null:
		return
	var target_offset: Vector2 = Vector2.ZERO
	if velocity.length_squared() > 100.0:
		target_offset = (velocity / move_speed) * camera_look_ahead
	_look_offset = _look_offset.lerp(target_offset, clampf(camera_look_smooth * delta, 0.0, 1.0))
	if _look_offset.distance_squared_to(target_offset) < 0.01:
		_look_offset = target_offset
	var base_offset: Vector2 = _look_offset
	if _shake_strength > 0.01:
		_shake_strength = maxf(0.0, _shake_strength - 22.0 * delta)
		var jitter: Vector2 = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
		_camera.offset = base_offset + jitter
	else:
		_shake_strength = 0.0
		_camera.offset = base_offset


func _update_visual(input_dir: Vector2, delta: float) -> void:
	if _anim_sprite == null:
		return

	if _action_anim_left > 0.0:
		return
	if input_dir.y < -0.1:
		_facing_back = true
	elif input_dir.y > 0.1:
		_facing_back = false

	if absf(input_dir.x) > 0.1:
		_anim_sprite.flip_h = (input_dir.x > 0.0) if _art_faces_left else (input_dir.x < 0.0)

	_apply_ground_offset()
	var speed_ratio: float = clampf(velocity.length() / move_speed, 0.0, 1.0)
	var is_moving: bool = input_dir != Vector2.ZERO or speed_ratio > 0.08
	var target_anim: StringName
	if not is_moving:
		target_anim = &"idle_ne" if _facing_back else &"idle_se"
		_anim_sprite.speed_scale = 1.0
		_anim_sprite.rotation = lerpf(_anim_sprite.rotation, 0.0, clampf(12.0 * delta, 0.0, 1.0))
		_anim_sprite.scale = _anim_sprite.scale.lerp(Vector2.ONE * _art_scale, clampf(12.0 * delta, 0.0, 1.0))
		if _shadow != null:
			_shadow.scale = _shadow.scale.lerp(Vector2(0.85, 0.75), clampf(12.0 * delta, 0.0, 1.0))
	else:
		target_anim = &"walk_ne" if _facing_back else &"walk_se"
		_anim_sprite.speed_scale = clampf(speed_ratio * 1.1, 0.45, 1.15)
		# Preserve artwork geometry: never fake limb movement by stretching the sprite.
		_anim_sprite.rotation = 0.0
		_anim_sprite.scale = Vector2.ONE * _art_scale
		var frame_idx: int = _anim_sprite.frame
		if _shadow != null:
			var stride_squash: float = 0.07 if (frame_idx == 1 or frame_idx == 3) else 0.0
			_shadow.scale = Vector2(0.85 - stride_squash, 0.75 - stride_squash * 0.5)
		if _anim_sprite.sprite_frames.has_animation(target_anim) and _anim_sprite.sprite_frames.get_frame_count(target_anim) > 1 and (frame_idx == 0 or frame_idx == 2) and frame_idx != _last_step_frame:
			_last_step_frame = frame_idx
			_spawn_footstep_dust()

	if _anim_sprite.sprite_frames.has_animation(target_anim) and _anim_sprite.animation != target_anim:
		_anim_sprite.play(target_anim)


func _spawn_footstep_dust() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var puff := Polygon2D.new()
	puff.polygon = PackedVector2Array([
		Vector2(-4, -2),
		Vector2(0, -4),
		Vector2(4, -2),
		Vector2(0, 1),
	])
	puff.color = Color(0.72, 0.68, 0.62, 0.35)
	puff.global_position = global_position + Vector2(randf_range(-5.0, 5.0), randf_range(-2.0, 2.0))
	puff.z_index = -1
	parent_node.add_child(puff)
	var tween: Tween = puff.create_tween()
	tween.set_parallel(true)
	tween.tween_property(puff, "scale", Vector2(1.8, 1.5), 0.28)
	tween.tween_property(puff, "modulate:a", 0.0, 0.28)
	tween.chain().tween_callback(puff.queue_free)


func _on_hurtbox_area_entered(area: Area2D) -> void:
	if area is Hitbox:
		var hitbox: Hitbox = area as Hitbox
		take_damage(hitbox.damage)


func _check_overlapping_hitboxes() -> void:
	if _invuln_timer > 0.0 or _hurtbox == null:
		return
	for area: Area2D in _hurtbox.get_overlapping_areas():
		if area is Hitbox:
			var hitbox: Hitbox = area as Hitbox
			take_damage(hitbox.damage)
			return


func _load_friches_hero(state: Node) -> void:
	if state == null or _anim_sprite == null:
		return
	var value: Variant = state.get("selected_hero")
	var hero: String = value if value is String else ""
	if hero.is_empty():
		return
	var path: String = "res://assets/friches/heroes/%s_approved.tres" % hero
	if not ResourceLoader.exists(path):
		path = "res://assets/friches/heroes/%s.tres" % hero
	if ResourceLoader.exists(path):
		var frames: Resource = load(path)
		if frames is SpriteFrames:
			var unlit := CanvasItemMaterial.new()
			unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			_anim_sprite.material = unlit
			_anim_sprite.sprite_frames = frames
			_anim_sprite.play(&"idle_se")
			_custom_grounded = true
			_art_faces_left = path.ends_with("_approved.tres")
			var tex: Texture2D = _anim_sprite.sprite_frames.get_frame_texture(&"idle_se", 0)
			var bounds: Rect2 = _texture_bounds(tex)
			_art_scale = 90.0 / maxf(1.0, bounds.size.y)
			_anim_sprite.scale = Vector2.ONE * _art_scale
			_anim_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			_setup_contact_shadow()
			_apply_ground_offset()
			print("FRICHES RC1 HERO ", hero, " ", path, " scale=", _art_scale, " bounds=", bounds)


func play_action_animation(kind: String, direction: Vector2 = Vector2.ZERO) -> void:
	if _anim_sprite == null or _anim_sprite.sprite_frames == null or _is_dead:
		return
	if _dash_time > 0.0 and kind != "dodge" and kind != "death":
		return
	if absf(direction.y) > 0.1:
		_facing_back = direction.y < 0.0
	if absf(direction.x) > 0.1:
		_anim_sprite.flip_h = (direction.x > 0.0) if _art_faces_left else (direction.x < 0.0)
	if kind == "shoot" and direction != Vector2.ZERO:
		_facing_back = direction.y < -0.35
	_apply_ground_offset()
	var clip: StringName = StringName(kind + ("_ne" if _facing_back else "_se"))
	if not _anim_sprite.sprite_frames.has_animation(clip):
		return
	_anim_sprite.speed_scale = 1.0
	_anim_sprite.play(clip)
	_anim_sprite.set_frame_and_progress(0, 0.0)
	_apply_ground_offset()
	_action_anim_left = float(_anim_sprite.sprite_frames.get_frame_count(clip)) / maxf(1.0, _anim_sprite.sprite_frames.get_animation_speed(clip))


func _texture_bounds(tex: Texture2D) -> Rect2:
	if tex == null:
		return Rect2(0, 0, 1, 1)
	var key: int = tex.get_instance_id()
	if _frame_bounds.has(key):
		return _frame_bounds[key]
	var img: Image = tex.get_image()
	var bounds: Rect2 = Rect2(Vector2.ZERO, tex.get_size())
	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		if not img.is_compressed():
			var used: Rect2i = img.get_used_rect()
			if used.size.y > 0:
				bounds = Rect2(used)
				# Ignore faint antialiasing and isolated pixels beneath the actual feet.
				for y: int in range(used.end.y - 1, used.position.y - 1, -1):
					var opaque: int = 0
					for x: int in range(used.position.x, used.end.x):
						if img.get_pixel(x, y).a >= 0.4:
							opaque += 1
					if opaque >= 3:
						bounds.size.y = float(y + 1 - used.position.y)
						break
	_frame_bounds[key] = bounds
	return bounds

func _apply_ground_offset() -> void:
	if not _custom_grounded:
		return
	var tex: Texture2D = _anim_sprite.sprite_frames.get_frame_texture(_anim_sprite.animation, _anim_sprite.frame)
	if tex == null:
		return
	var bounds: Rect2 = _texture_bounds(tex)
	# Offset in node position, never in the mirrored texture coordinates.
	_anim_sprite.offset = Vector2.ZERO
	_anim_sprite.position.y = GROUND_CONTACT_Y - (bounds.end.y - tex.get_size().y * 0.5) * _anim_sprite.scale.y
	if is_instance_valid(_contact_shadow):
		_contact_shadow.position.x = (bounds.get_center().x - tex.get_size().x * 0.5) * _anim_sprite.scale.x * (-1.0 if _anim_sprite.flip_h else 1.0)

func _setup_contact_shadow() -> void:
	if _shadow != null:
		_shadow.position.y = GROUND_CONTACT_Y
		var material_unlit := CanvasItemMaterial.new()
		material_unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_shadow.material = material_unlit
	_contact_shadow = Polygon2D.new()
	var points := PackedVector2Array()
	for i: int in range(32):
		var angle: float = TAU * float(i) / 32.0
		points.append(Vector2(cos(angle) * 17.0, sin(angle) * 5.0))
	_contact_shadow.polygon = points
	_contact_shadow.color = Color(0.035, 0.025, 0.04, 0.72)
	_contact_shadow.position.y = GROUND_CONTACT_Y
	_contact_shadow.z_index = -1
	var shadow_material := CanvasItemMaterial.new()
	shadow_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_contact_shadow.material = shadow_material
	add_child(_contact_shadow)

func projectile_origin(aim: Vector2) -> Vector2:
	var d: Vector2 = aim.normalized() if aim.length_squared() > 0.01 else Vector2.RIGHT
	return global_position + Vector2(0.0, -43.0 if _custom_grounded else -24.0) + d * 40.0

func aim_forward() -> Vector2:
	return _last_direction

func gun_anchor() -> Vector2:
	return Vector2(0.0, -43.0 if _custom_grounded else -24.0)

func show_muzzle(aim: Vector2) -> void:
	_aim_visual = aim.normalized()
	_muzzle_flash = 0.12
	if is_instance_valid(_gun_visual):
		_gun_visual.call("fire", gun_anchor(), _aim_visual)
