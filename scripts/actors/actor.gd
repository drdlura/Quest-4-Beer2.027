class_name Actor
extends CharacterBody2D
## Base for everything that walks and can be punched: the player, NPCs, mobs.
## The node's origin is at the actor's feet, so y-sorting works.
## Placeholder art is drawn in _draw() from `look` until real sprites exist.

signal died(actor: Actor)

var max_hp := 40.0
var hp := 40.0
var facing := Vector2.DOWN
var dead := false
## Placeholder look: "human", "rat", "imp", or livestock ("cow", "sheep", "mule"), plus colors.
var look := "human"
var body_color := Color("6b4f3a")
var head_color := Color("d9b38c")
var body_size := Vector2(10, 16)
## Painted animation (texture paths), drawn instead of the placeholder while
## _use_sprite() says so. `sprite_offset` moves the art's bottom centre from the feet
## (a barkeep behind a counter is drawn up on the counter).
var frames: Array = []
var frame_fps := 5.0
var sprite_offset := Vector2.ZERO
var art_px := Level.ART_PX  # pixels of art per world unit (8 in interiors)
var _anim: AnimatedSprite2D

var _knock := Vector2.ZERO
var _flash := 0.0
var _swing := 0.0


func _ready() -> void:
	hp = minf(hp, max_hp)
	# Top-down: no floors. In the default grounded mode, an actor that walks into
	# another one from above "lands" on it and then rides along with it like a
	# moving platform, which is what glued mobs and townsfolk to the player.
	motion_mode = MOTION_MODE_FLOATING
	platform_floor_layers = 0
	platform_wall_layers = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(body_size.x, 6)
	shape.shape = rect
	shape.position = Vector2(0, -3)
	add_child(shape)
	if not frames.is_empty():
		var sf := SpriteFrames.new()
		sf.set_animation_speed("default", frame_fps)
		for f in frames:
			sf.add_frame("default", load(f))
		_anim = AnimatedSprite2D.new()
		_anim.sprite_frames = sf
		_anim.centered = false
		var tex: Texture2D = sf.get_frame_texture("default", 0)
		_anim.scale = Vector2.ONE / art_px
		_anim.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
		_anim.position = sprite_offset
		_anim.frame = randi() % frames.size()
		add_child(_anim)
		_anim.play()


## True while the painted animation should show (NPCs drop it when they leave their spot).
func _use_sprite() -> bool:
	return _anim != null


## Called by anything that hits this actor (punches, demon claws).
func take_hit(damage: float, from: Node2D) -> void:
	if dead:
		return
	hp -= damage
	_knock = (global_position - from.global_position).normalized() * 150.0
	_flash = 0.12
	queue_redraw()
	_on_hit(from)
	if hp <= 0.0:
		die()


func die() -> void:
	dead = true
	died.emit(self)
	_on_died()


## Hits whatever is in front of the actor. Returns true if anything was hit.
func strike(damage: float, reach := 11.0, box := Vector2(14, 16)) -> bool:
	_swing = 0.15
	queue_redraw()
	var shape := RectangleShape2D.new()
	shape.size = box
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, global_position + Vector2(0, -6) + facing * reach)
	query.exclude = [get_rid()]
	var hit_any := false
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 8):
		var target: Object = hit.collider
		if target != self and target.has_method("take_hit"):
			target.take_hit(damage, self)
			hit_any = true
	return hit_any


## Moves with knockback applied. Call from _physics_process after setting velocity.
func move(delta: float) -> void:
	velocity += _knock
	_knock = _knock.move_toward(Vector2.ZERO, 900.0 * delta)
	move_and_slide()
	_unstick()
	if _flash > 0.0 or _swing > 0.0:
		_flash -= delta
		_swing -= delta
		queue_redraw()


## When two actors push straight into each other, nudge this one sideways so it
## slides around instead of standing there forever.
func _unstick() -> void:
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		if col.get_collider() is Actor and velocity.length() > 1.0:
			var side := col.get_normal().orthogonal()
			if side.dot(velocity) < 0.0:
				side = -side
			if absf(col.get_normal().dot(velocity.normalized())) > 0.7:
				move_and_collide(side * velocity.length() * get_physics_process_delta_time())
			return


func face_toward(point: Vector2) -> void:
	var dir := point - global_position
	if dir.length() > 0.5:
		facing = _snap_dir(dir)
		queue_redraw()


func _snap_dir(dir: Vector2) -> Vector2:
	return Vector2(signf(dir.x), 0) if absf(dir.x) > absf(dir.y) else Vector2(0, signf(dir.y))


func _on_hit(_from: Node2D) -> void:
	pass


func _on_died() -> void:
	queue_free()


func _draw() -> void:
	if _anim:
		_anim.visible = _use_sprite()
		_anim.modulate = Color(2.5, 2.5, 2.5) if _flash > 0.0 else Color.WHITE
		if _anim.visible:
			return
	var w := body_size.x
	var h := body_size.y
	draw_rect(Rect2(-w / 2 - 1, -2, w + 2, 3), Color(0, 0, 0, 0.35))  # shadow
	var body := Color.WHITE if _flash > 0.0 else body_color
	var head := Color.WHITE if _flash > 0.0 else head_color
	match look:
		"rat":
			draw_rect(Rect2(-w / 2, -h, w, h), body)
			draw_rect(Rect2(facing.x * w / 2 - 2, -h + 1, 4, 3), head)
			draw_line(Vector2(-facing.x * w / 2, -2), Vector2(-facing.x * (w / 2 + 5), -1), body, 1.0)
		"cow", "sheep", "mule":
			# Side-on: body, legs, head at the front (facing.x picks the side).
			var front := -1.0 if facing.x < 0.0 else 1.0
			draw_rect(Rect2(-w / 2, -h, w, h - 3), body)
			for x in [-w / 2 + 1, -w / 2 + 3, w / 2 - 4, w / 2 - 2]:
				draw_rect(Rect2(x, -3, 1, 3), body.darkened(0.35))
			draw_rect(Rect2(front * (w / 2 + 2) - 3, -h - 2, 5, 5), head)
			if look == "mule":  # long ears
				draw_rect(Rect2(front * (w / 2 + 2) - 2, -h - 5, 1, 3), head)
				draw_rect(Rect2(front * (w / 2 + 2), -h - 5, 1, 3), head)
			elif look == "cow":  # patches
				draw_rect(Rect2(-2, -h + 1, 4, 3), Color.WHITE if _flash > 0.0 else Color("e8e0d0"))
			return  # no eyes or punch flash for animals
		"imp":
			draw_rect(Rect2(-w / 2, -h + 4, w, h - 4), body)
			draw_rect(Rect2(-w / 2 + 1, -h + 1, w - 2, 5), head)
			draw_rect(Rect2(-w / 2, -h - 2, 2, 3), Color("e8d8a0"))  # horns
			draw_rect(Rect2(w / 2 - 2, -h - 2, 2, 3), Color("e8d8a0"))
		_:
			draw_rect(Rect2(-w / 2, -h + 6, w, h - 6), body)
			draw_rect(Rect2(-w / 2 + 1, -h, w - 2, 6), head)
	# Eyes show which way the actor faces (none when facing away).
	if facing.y >= 0.0:
		var eye_y := -h + 3 if look != "rat" else -h + 2
		var ex := facing.x * 2.0
		draw_rect(Rect2(ex - 2, eye_y, 1, 1), Color.BLACK)
		draw_rect(Rect2(ex + 1, eye_y, 1, 1), Color.BLACK)
	if _swing > 0.0:  # punch flash in front
		var center := Vector2(0, -6) + facing * 10.0
		draw_rect(Rect2(center - Vector2(3, 3), Vector2(6, 6)), Color(1, 0.95, 0.7, 0.9))
